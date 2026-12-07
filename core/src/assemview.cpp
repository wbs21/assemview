#include "assemview.h"

#include <STEPCAFControl_Reader.hxx>
#include <TDocStd_Document.hxx>
#include <TDocStd_Application.hxx>
#include <BinXCAFDrivers.hxx>
#include <PCDM_ReaderStatus.hxx>
#include <PCDM_StoreStatus.hxx>
#include <XCAFDoc_DocumentTool.hxx>
#include <XCAFDoc_ShapeTool.hxx>
#include <XCAFDoc_ColorTool.hxx>
#include <XCAFDoc_ColorType.hxx>
#include <XCAFDoc.hxx>
#include <TDataStd_TreeNode.hxx>
#include <Quantity_Color.hxx>
#include <TDF_Label.hxx>
#include <TDataStd_Name.hxx>
#include <TCollection_ExtendedString.hxx>
#include <TCollection_AsciiString.hxx>
#include <TopoDS_Shape.hxx>
#include <TopoDS_Face.hxx>
#include <TopoDS.hxx>
#include <TopoDS_Compound.hxx>
#include <TopExp_Explorer.hxx>
#include <TopAbs_ShapeEnum.hxx>
#include <TopAbs_Orientation.hxx>
#include <TopLoc_Location.hxx>
#include <BRepMesh_IncrementalMesh.hxx>
#include <BRep_Builder.hxx>
#include <BRep_Tool.hxx>
#include <Poly_Triangulation.hxx>
#include <BRepExtrema_DistShapeShape.hxx>
#include <BRepGProp.hxx>
#include <GProp_GProps.hxx>
#include <BRepAdaptor_Surface.hxx>
#include <BRepLProp_SLProps.hxx>
#include <BRepTools.hxx>
#include <GeomAPI_ProjectPointOnSurf.hxx>
#include <BRepAdaptor_Curve.hxx>
#include <BRepTools_WireExplorer.hxx>
#include <GCPnts_QuasiUniformDeflection.hxx>
#include <GCPnts_UniformAbscissa.hxx>
#include <BRepAlgoAPI_Section.hxx>
#include <ShapeAnalysis_FreeBounds.hxx>
#include <BRepBuilderAPI_MakeFace.hxx>
#include <NCollection_HSequence.hxx>
#include <TopoDS_Wire.hxx>
#include <gp_Circ.hxx>
#include <gp_Pln.hxx>
#include <gp_Vec.hxx>
#include <GeomAbs_SurfaceType.hxx>
#include <GeomAbs_CurveType.hxx>
#include <Bnd_Box.hxx>
#include <BRepBndLib.hxx>
#include <Standard_VersionInfo.hxx>
#include <gp_Pnt.hxx>
#include <gp_Trsf.hxx>
#include <gp_Dir.hxx>
#include <gp_Elips.hxx>
#include <Geom_BSplineCurve.hxx>
#include <NCollection_Array1.hxx>
#include <cmath>
#include <IFSelect_ReturnStatus.hxx>

#include <algorithm>
#include <exception>
#include <stdexcept>
#include <utility>
#include <atomic>
#include <cstdio>
#include <cctype>
#include <cstdint>
#include <cstdlib>
#include <cstring>
#include <fstream>
#include <iomanip>
#include <mutex>
#include <sstream>
#include <string>
#include <unordered_map>
#include <vector>

struct av_document {
    Handle(TDocStd_Document) document;
    Handle(XCAFDoc_ShapeTool) shapeTool;
    Handle(XCAFDoc_ColorTool) colorTool;
    std::unordered_map<std::string, TDF_Label> labels;
    std::unordered_map<std::string, TopoDS_Shape> shapes;
    std::mutex mutex;
    std::atomic<bool> cancelled{false};
    av_tessellation_options options{0.1, 0.5, 1};
    double effectiveLinearDeflection{0.1};
    bool preMeshed{false};
    bool xbfManaged{false};
    std::string name;
};

namespace {

Handle(TDocStd_Application) xbf_application()
{
    static std::mutex applicationMutex;
    static Handle(TDocStd_Application) application;
    std::lock_guard<std::mutex> lock(applicationMutex);
    if (application.IsNull()) {
        application = new TDocStd_Application();
        BinXCAFDrivers::DefineFormat(application);
    }
    return application;
}

av_document* make_document(const Handle(TDocStd_Document)& document,
                           const av_tessellation_options* options,
                           const char* name)
{
    auto* result = new av_document();
    result->document = document;
    result->shapeTool = XCAFDoc_DocumentTool::ShapeTool(document->Main());
    result->colorTool = XCAFDoc_DocumentTool::ColorTool(document->Main());
    result->cancelled.store(false);
    result->name = name;
    if (options) {
        result->options = *options;
        result->effectiveLinearDeflection = options->linear_deflection;
    }
    return result;
}

void set_error(av_error* error, av_status status, const std::string& message)
{
    if (!error) return;
    error->status = status;
    std::snprintf(error->message, sizeof(error->message), "%s", message.c_str());
}

std::string json_escape(const std::string& input)
{
    std::string out;
    out.reserve(input.size() + 8);
    for (const unsigned char c : input) {
        switch (c) {
            case '"': out += "\\\""; break;
            case '\\': out += "\\\\"; break;
            case '\b': out += "\\b"; break;
            case '\f': out += "\\f"; break;
            case '\n': out += "\\n"; break;
            case '\r': out += "\\r"; break;
            case '\t': out += "\\t"; break;
            default:
                if (c < 0x20) {
                    char buf[7];
                    std::snprintf(buf, sizeof(buf), "\\u%04x", c);
                    out += buf;
                } else {
                    out += static_cast<char>(c);
                }
        }
    }
    return out;
}

std::string label_name(const TDF_Label& label)
{
    Handle(TDataStd_Name) nameAttribute;
    if (!label.FindAttribute(TDataStd_Name::GetID(), nameAttribute) || nameAttribute.IsNull()) {
        return {};
    }
    const TCollection_ExtendedString& extended = nameAttribute->Get();
    const int length = extended.LengthOfCString();
    if (length <= 0) return {};
    std::string value(static_cast<size_t>(length), '\0');
    Standard_PCharacter pointer = value.data();
    extended.ToUTF8CString(pointer);
    return value;
}

std::string fallback_name(const std::string& id, bool assembly)
{
    return std::string(assembly ? "Assembly " : "Part ") + id;
}

std::string numbered_part_family(const std::string& name)
{
    size_t end = name.size();
    while (end > 0 && std::isdigit(static_cast<unsigned char>(name[end - 1]))) {
        --end;
    }
    if (end == name.size() || end == 0) return {};
    return name.substr(0, end);
}

bool is_white_color(const double rgb[3])
{
    return rgb[0] >= 0.98 && rgb[1] >= 0.98 && rgb[2] >= 0.98;
}

bool label_color(const TDF_Label& label, double rgb[3])
{
    Quantity_Color color;
    const XCAFDoc_ColorType types[] = {
        XCAFDoc_ColorSurf, XCAFDoc_ColorGen, XCAFDoc_ColorCurv
    };
    for (const XCAFDoc_ColorType type : types) {
        if (XCAFDoc_ColorTool::GetColor(label, type, color)) {
            rgb[0] = color.Red();
            rgb[1] = color.Green();
            rgb[2] = color.Blue();
            return true;
        }
    }
    return false;
}

bool face_color(av_document* document,
                const TopoDS_Face& face,
                const TopoDS_Shape& shape,
                Quantity_Color& color)
{
    if (!document || !document->colorTool) return false;
    const XCAFDoc_ColorType types[] = {
        XCAFDoc_ColorSurf, XCAFDoc_ColorGen, XCAFDoc_ColorCurv
    };
    const TopoDS_Face candidates[] = {
        face,
        TopoDS::Face(face.Located(TopLoc_Location())),
        TopoDS::Face(face.Moved(shape.Location().Inverted())),
    };
    for (const TopoDS_Face& candidate : candidates) {
        for (const XCAFDoc_ColorType type : types) {
            if (document->colorTool->GetColor(candidate, type, color)) {
                return true;
            }
        }
    }
    return false;
}

std::string geometry_key(const TopoDS_Shape& shape)
{
    if (shape.IsNull() || shape.TShape().IsNull()) return {};
    std::ostringstream key;
    key << std::hex << reinterpret_cast<std::uintptr_t>(shape.TShape().get())
        << ":" << static_cast<int>(shape.Orientation());
    return key.str();
}

std::string transform_json(const TopoDS_Shape& shape)
{
    const gp_Trsf transform = shape.IsNull()
                                  ? gp_Trsf()
                                  : shape.Location().Transformation();
    std::ostringstream json;
    json << std::setprecision(12) << "[";
    bool first = true;
    for (int column = 1; column <= 4; ++column) {
        for (int row = 1; row <= 4; ++row) {
            if (!first) json << ",";
            first = false;
            double value = (row == 4)
                               ? (column == 4 ? 1.0 : 0.0)
                               : (column == 4 ? transform.Value(row, 4) : 0.0);
            if (row <= 3 && column <= 3) {
                value = transform.Value(row, column);
            } else if (row <= 3 && column == 4) {
                value = transform.Value(row, 4);
            }
            json << value;
        }
    }
    json << "]";
    return json.str();
}

std::string build_node_json(av_document* document,
                            const TDF_Label& displayLabel,
                            const TDF_Label& colorLabel,
                            const double* colorOverride,
                            const TopoDS_Shape& nodeShape,
                            const TopLoc_Location& childParentLoc,
                            const std::string& id,
                            int depth,
                            int& partCount)
{
    if (!nodeShape.IsNull()) {
        document->shapes[id] = nodeShape;
        document->labels[id] = displayLabel;
    }

    NCollection_Sequence<TDF_Label> components;
    if (depth < 64 && XCAFDoc_ShapeTool::IsAssembly(displayLabel) &&
        !XCAFDoc_ShapeTool::IsSimpleShape(displayLabel)) {
        NCollection_Sequence<TDF_Label> candidates;
        XCAFDoc_ShapeTool::GetComponents(displayLabel, candidates, false);
        bool hasNamedChild = false;
        for (int i = 1; i <= candidates.Length(); ++i) {
            const TDF_Label candidate = candidates.Value(i);
            if (!XCAFDoc_ShapeTool::IsComponent(candidate)) continue;

            std::string childName = label_name(candidate);
            if (childName.empty() && XCAFDoc_ShapeTool::IsReference(candidate)) {
                TDF_Label referred;
                if (XCAFDoc_ShapeTool::GetReferredShape(candidate, referred)) {
                    childName = label_name(referred);
                }
            }
            const bool productName = !childName.empty() &&
                                     childName != "SOLID" &&
                                     childName != "COMPOUND" &&
                                     childName.rfind("=>", 0) != 0;
            if (productName) hasNamedChild = true;
            components.Append(candidate);
        }
        // A STEP product can be modeled as a shape with unnamed SOLID/COMPOUND
        // children. Treat that as one part; only expand assemblies with named
        // product occurrences.
        if (!hasNamedChild) {
            components.Clear();
        }
    }

    const bool hasChildren = components.Length() > 0;
    std::string name = label_name(displayLabel);
    if (name.empty()) name = fallback_name(id, hasChildren);

    std::ostringstream json;
    json << "{\"id\":\"" << json_escape(id) << "\",\"name\":\"" << json_escape(name)
         << "\",\"kind\":\"" << (hasChildren ? "assembly" : "part") << "\"";

    double color[3];
    bool hasColor = false;
    if (colorOverride) {
        std::copy(colorOverride, colorOverride + 3, color);
        hasColor = true;
    } else {
        hasColor = label_color(colorLabel, color)
                || (!colorLabel.IsEqual(displayLabel) && label_color(displayLabel, color));
    }
    if (hasColor) {
        json << ",\"color\":[" << color[0] << "," << color[1] << "," << color[2] << "]";
    }

    if (!hasChildren) {
        ++partCount;
        const std::string key = geometry_key(nodeShape);
        if (!key.empty()) {
            json << ",\"geometryKey\":\"" << key << "\"";
        }
        json << ",\"transform\":" << transform_json(nodeShape);
        json << "}";
        return json.str();
    }

    json << ",\"children\":[";
    struct ChildVisual {
        TDF_Label component;
        TDF_Label display;
        std::string family;
        bool hasColor = false;
        double color[3] = {1.0, 1.0, 1.0};
    };
    std::vector<ChildVisual> childVisuals;
    childVisuals.reserve(static_cast<size_t>(components.Length()));
    for (int i = 1; i <= components.Length(); ++i) {
        const TDF_Label component = components.Value(i);
        TDF_Label componentDisplay = component;
        if (XCAFDoc_ShapeTool::IsReference(component)) {
            TDF_Label referred;
            if (XCAFDoc_ShapeTool::GetReferredShape(component, referred)) {
                componentDisplay = referred;
            }
        }
        ChildVisual visual;
        visual.component = component;
        visual.display = componentDisplay;
        visual.family = numbered_part_family(label_name(componentDisplay));
        visual.hasColor = label_color(component, visual.color)
                       || label_color(componentDisplay, visual.color);
        childVisuals.push_back(visual);
    }

    for (int i = 1; i <= components.Length(); ++i) {
        if (i > 1) json << ",";
        const ChildVisual& visual = childVisuals[static_cast<size_t>(i - 1)];
        const TDF_Label component = visual.component;
        const std::string childId = id + "/" + std::to_string(i - 1);

        const TopLoc_Location componentLoc = XCAFDoc_ShapeTool::GetLocation(component);
        const TopoDS_Shape componentLocal = XCAFDoc_ShapeTool::GetShape(component);
        const TopoDS_Shape componentWorld = componentLocal.Moved(childParentLoc);
        const TopLoc_Location nextParentLoc = childParentLoc * componentLoc;

        document->shapes[childId] = componentWorld;
        document->labels[childId] = component;

        const double* colorOverride = nullptr;
        double familyColor[3];
        if (visual.hasColor && is_white_color(visual.color) && !visual.family.empty()) {
            for (const ChildVisual& sibling : childVisuals) {
                if (&sibling == &visual
                    || sibling.family != visual.family
                    || !sibling.hasColor
                    || is_white_color(sibling.color)) {
                    continue;
                }
                std::copy(sibling.color, sibling.color + 3, familyColor);
                colorOverride = familyColor;
                break;
            }
        }

        json << build_node_json(document,
                                visual.display,
                                component,
                                colorOverride,
                                componentWorld,
                                nextParentLoc,
                                childId,
                                depth + 1,
                                partCount);
    }
    json << "]}";
    return json.str();
}

TopoDS_Face face_for_index(const TopoDS_Shape& shape, int faceIndex)
{
    if (faceIndex < 0) return TopoDS_Face();
    int index = 0;
    for (TopExp_Explorer explorer(shape, TopAbs_FACE); explorer.More(); explorer.Next(), ++index) {
        if (index == faceIndex) return TopoDS::Face(explorer.Current());
    }
    return TopoDS_Face();
}

TopoDS_Shape shape_for_face(const TopoDS_Shape& shape, int faceIndex)
{
    if (faceIndex < 0) return shape;
    const TopoDS_Face face = face_for_index(shape, faceIndex);
    return face.IsNull() ? shape : face;
}

TopoDS_Edge edge_for_index(const TopoDS_Shape& shape, int edgeIndex)
{
    if (edgeIndex < 0) return TopoDS_Edge();
    int index = 0;
    for (TopExp_Explorer explorer(shape, TopAbs_EDGE); explorer.More(); explorer.Next(), ++index) {
        if (index == edgeIndex) return TopoDS::Edge(explorer.Current());
    }
    return TopoDS_Edge();
}

TopoDS_Shape shape_for_entity(const TopoDS_Shape& shape, int kind, int index)
{
    if (kind == 1) return shape_for_face(shape, index);
    if (kind == 2) {
        const TopoDS_Edge edge = edge_for_index(shape, index);
        if (edge.IsNull()) return TopoDS_Shape();
        return edge;
    }
    return shape;
}

struct FaceAnalytic {
    std::string type = "other";
    double area = 0.0;
    bool hasAxis = false;
    gp_Dir axis;
    bool hasRadius = false;
    double radius = 0.0;
    bool hasSecondaryRadius = false;
    double secondaryRadius = 0.0;
    gp_Pnt centroid;
};

FaceAnalytic analyse_face(const TopoDS_Face& face);

struct EntityAxis {
    bool hasAxis = false;
    bool linear = false;
    bool planar = false;
    gp_Dir direction;
};

EntityAxis axis_for_entity(const TopoDS_Shape& shape, int kind, int index)
{
    EntityAxis result;
    if (kind == 1) {
        const TopoDS_Face face = face_for_index(shape, index);
        if (face.IsNull()) return result;
        const FaceAnalytic info = analyse_face(face);
        result.hasAxis = info.hasAxis;
        result.direction = info.axis;
        result.planar = info.type == "plane";
        result.linear = false;
        return result;
    }
    if (kind == 2) {
        const TopoDS_Edge edge = edge_for_index(shape, index);
        if (edge.IsNull()) return result;
        BRepAdaptor_Curve curve(edge);
        const double first = curve.FirstParameter();
        const double last = curve.LastParameter();
        const double middle = first + (last - first) * 0.5;
        gp_Pnt point;
        gp_Vec tangent;
        curve.D1(middle, point, tangent);
        if (tangent.Magnitude() > 1e-9) {
            result.hasAxis = true;
            result.direction = gp_Dir(tangent);
        }
        result.linear = curve.GetType() == GeomAbs_Line;
        result.planar = false;
    }
    return result;
}

FaceAnalytic analyse_face(const TopoDS_Face& face)
{
    FaceAnalytic result;
    BRepAdaptor_Surface surface(face);
    switch (surface.GetType()) {
        case GeomAbs_Plane:
            result.type = "plane";
            result.hasAxis = true;
            result.axis = surface.Plane().Axis().Direction();
            break;
        case GeomAbs_Cylinder:
            result.type = "cylinder";
            result.hasAxis = true;
            result.axis = surface.Cylinder().Axis().Direction();
            result.hasRadius = true;
            result.radius = surface.Cylinder().Radius();
            break;
        case GeomAbs_Sphere:
            result.type = "sphere";
            result.hasRadius = true;
            result.radius = surface.Sphere().Radius();
            break;
        case GeomAbs_Cone:
            result.type = "cone";
            result.hasAxis = true;
            result.axis = surface.Cone().Axis().Direction();
            result.hasRadius = true;
            result.radius = surface.Cone().RefRadius();
            break;
        case GeomAbs_Torus:
            result.type = "torus";
            result.hasAxis = true;
            result.axis = surface.Torus().Axis().Direction();
            result.hasRadius = true;
            result.radius = surface.Torus().MajorRadius();
            result.hasSecondaryRadius = true;
            result.secondaryRadius = surface.Torus().MinorRadius();
            break;
        default:
            break;
    }

    GProp_GProps properties;
    BRepGProp::SurfaceProperties(face, properties);
    result.area = std::abs(properties.Mass());
    result.centroid = properties.CentreOfMass();
    return result;
}

} // namespace

extern "C" {

const char* av_version(void)
{
    static std::string version = std::string("OCCT ") + OCCT_Version_String_Complete() +
                                 " / assemview 0.1";
    return version.c_str();
}

av_document* av_document_open_step(const char* path,
                                   const av_tessellation_options* options,
                                   av_error* error)
{
    if (!path || !*path) {
        set_error(error, AV_ERR_INVALID_ARGUMENT, "empty STEP path");
        return nullptr;
    }

    try {
        STEPCAFControl_Reader reader;
        reader.SetNameMode(true);
        reader.SetColorMode(true);
        reader.SetLayerMode(false);
        reader.SetPropsMode(false);
        reader.SetMetaMode(false);
        reader.SetProductMetaMode(false);
        reader.SetSHUOMode(false);
        reader.SetGDTMode(false);
        reader.SetMatMode(false);
        reader.SetViewMode(false);

        const IFSelect_ReturnStatus status = reader.ReadFile(path);
        if (status != IFSelect_RetDone) {
            set_error(error, AV_ERR_OPEN_FAILED, "STEP reader could not read the file");
            return nullptr;
        }

        Handle(TDocStd_Document) document = new TDocStd_Document("XmlXCAF");
        if (!reader.Transfer(document)) {
            set_error(error, AV_ERR_PARSE_FAILED, "STEP transfer to XCAF failed");
            return nullptr;
        }

        av_document* result = make_document(document, options, path);
        set_error(error, AV_OK, "ok");
        return result;
    } catch (const std::exception& exception) {
        set_error(error, AV_ERR_PARSE_FAILED, exception.what());
        return nullptr;
    } catch (...) {
        set_error(error, AV_ERR_PARSE_FAILED, "unknown OCCT exception");
        return nullptr;
    }
}

av_document* av_document_open_xbf(const char* path,
                                  const av_tessellation_options* options,
                                  av_error* error)
{
    if (!path || !*path) {
        set_error(error, AV_ERR_INVALID_ARGUMENT, "empty XBF path");
        return nullptr;
    }

    try {
        Handle(TDocStd_Application) application = xbf_application();
        Handle(TDocStd_Document) document;
        const PCDM_ReaderStatus status = application->Open(
            TCollection_ExtendedString(path, true), document);
        if (status != PCDM_RS_OK || document.IsNull()) {
            set_error(error, AV_ERR_OPEN_FAILED, "XBF cache could not be opened");
            return nullptr;
        }

        av_document* result = make_document(document, options, path);
        result->xbfManaged = true;
        set_error(error, AV_OK, "ok");
        return result;
    } catch (const std::exception& exception) {
        set_error(error, AV_ERR_OPEN_FAILED, exception.what());
        return nullptr;
    } catch (...) {
        set_error(error, AV_ERR_OPEN_FAILED, "unknown OCCT exception while opening XBF");
        return nullptr;
    }
}

int av_document_save_xbf(av_document* document,
                         const char* path,
                         av_error* error)
{
    if (!document || !path || !*path) {
        set_error(error, AV_ERR_INVALID_ARGUMENT, "invalid XBF save arguments");
        return 0;
    }

    try {
        std::lock_guard<std::mutex> lock(document->mutex);
        Handle(TDocStd_Application) application = xbf_application();
        document->document->Open(application);
        document->document->ChangeStorageFormat("BinXCAF");
        const PCDM_StoreStatus status = application->SaveAs(
            document->document, TCollection_ExtendedString(path, true));
        if (status != PCDM_SS_OK) {
            set_error(error, AV_ERR_OPEN_FAILED, "XBF cache could not be saved");
            return 0;
        }
        document->xbfManaged = true;
        set_error(error, AV_OK, "ok");
        return 1;
    } catch (const std::exception& exception) {
        set_error(error, AV_ERR_OPEN_FAILED, exception.what());
        return 0;
    } catch (...) {
        set_error(error, AV_ERR_OPEN_FAILED, "unknown OCCT exception while saving XBF");
        return 0;
    }
}

void av_document_close(av_document* document)
{
    if (!document) return;
    if (document->xbfManaged) {
        try {
            xbf_application()->Close(document->document);
        } catch (...) {
            // Destructors must not propagate OCCT exceptions through the C ABI.
        }
    }
    delete document;
}

void av_document_cancel(av_document* document)
{
    if (document) document->cancelled.store(true);
}

void av_document_reset_cancel(av_document* document)
{
    if (document) document->cancelled.store(false);
}

int av_document_is_cancelled(const av_document* document)
{
    return document && document->cancelled.load() ? 1 : 0;
}

char* av_document_tree_json(av_document* document, av_error* error)
{
    if (!document) {
        set_error(error, AV_ERR_INVALID_ARGUMENT, "null document");
        return nullptr;
    }

    try {
        std::lock_guard<std::mutex> lock(document->mutex);
        NCollection_Sequence<TDF_Label> roots;
        document->shapeTool->GetFreeShapes(roots);
        if (roots.Length() == 0) {
            set_error(error, AV_ERR_PARSE_FAILED, "STEP file contains no free shapes");
            return nullptr;
        }

        document->shapes.clear();
        document->labels.clear();

        TopoDS_Compound compound;
        BRep_Builder builder;
        builder.MakeCompound(compound);
        for (int i = 1; i <= roots.Length(); ++i) {
            const TopoDS_Shape rootShape = XCAFDoc_ShapeTool::GetShape(roots.Value(i));
            if (!rootShape.IsNull()) builder.Add(compound, rootShape);
        }
        document->shapes["root"] = compound;

        Bnd_Box modelBounds;
        BRepBndLib::Add(compound, modelBounds);
        if (!modelBounds.IsVoid()) {
            double xmin, ymin, zmin, xmax, ymax, zmax;
            modelBounds.Get(xmin, ymin, zmin, xmax, ymax, zmax);
            const double dx = xmax - xmin;
            const double dy = ymax - ymin;
            const double dz = zmax - zmin;
            const double diagonal = std::sqrt(dx * dx + dy * dy + dz * dz);
            document->effectiveLinearDeflection = std::max(
                document->options.linear_deflection, diagonal * 0.00025);
        }

        int partCount = 0;
        std::ostringstream json;
        json << "{\"id\":\"root\",\"name\":\"Model\",\"kind\":\"assembly\",\"children\":[";
        for (int i = 1; i <= roots.Length(); ++i) {
            if (i > 1) json << ",";
            const std::string id = "root/" + std::to_string(i - 1);
            const TopoDS_Shape rootShape = XCAFDoc_ShapeTool::GetShape(roots.Value(i));
            json << build_node_json(document,
                                    roots.Value(i),
                                    roots.Value(i),
                                    nullptr,
                                    rootShape,
                                    rootShape.Location(),
                                    id,
                                    1,
                                    partCount);
        }
        json << "],\"partCount\":" << partCount << "}";

        const std::string value = json.str();
        char* result = static_cast<char*>(std::malloc(value.size() + 1));
        if (!result) {
            set_error(error, AV_ERR_OUT_OF_MEMORY, "cannot allocate tree JSON");
            return nullptr;
        }
        std::memcpy(result, value.c_str(), value.size() + 1);
        set_error(error, AV_OK, "ok");
        return result;
    } catch (const std::exception& exception) {
        set_error(error, AV_ERR_PARSE_FAILED, exception.what());
        return nullptr;
    } catch (...) {
        set_error(error, AV_ERR_PARSE_FAILED, "unknown OCCT exception");
        return nullptr;
    }
}

int av_document_mesh_all(av_document* document, av_error* error)
{
    if (!document) {
        set_error(error, AV_ERR_INVALID_ARGUMENT, "null document");
        return 0;
    }

    try {
        std::lock_guard<std::mutex> lock(document->mutex);
        const auto rootIt = document->shapes.find("root");
        if (rootIt == document->shapes.end() || rootIt->second.IsNull()) {
            set_error(error, AV_ERR_INVALID_ARGUMENT, "tree has not been initialized");
            return 0;
        }
        if (document->cancelled.load()) {
            set_error(error, AV_ERR_CANCELLED, "mesh preparation cancelled");
            return 0;
        }

        BRepMesh_IncrementalMesh mesher(rootIt->second,
                                        document->effectiveLinearDeflection,
                                        false,
                                        document->options.angular_deflection,
                                        document->options.parallel != 0);
        if (!mesher.IsDone()) {
            set_error(error, AV_ERR_PARSE_FAILED, "OCCT mesh preparation did not complete");
            return 0;
        }
        document->preMeshed = true;
        if (document->cancelled.load()) {
            document->preMeshed = false;
            set_error(error, AV_ERR_CANCELLED, "mesh preparation cancelled");
            return 0;
        }
        set_error(error, AV_OK, "ok");
        return 1;
    } catch (const std::exception& exception) {
        set_error(error, AV_ERR_PARSE_FAILED, exception.what());
        return 0;
    } catch (...) {
        set_error(error, AV_ERR_PARSE_FAILED, "unknown OCCT exception during mesh preparation");
        return 0;
    }
}

int av_document_tessellate(av_document* document,
                           const char* node_id,
                           const char* out_path,
                           av_error* error)
{
    if (!document || !node_id || !out_path) {
        set_error(error, AV_ERR_INVALID_ARGUMENT, "invalid tessellation arguments");
        return 0;
    }

    try {
        std::lock_guard<std::mutex> lock(document->mutex);
        const auto shapeIt = document->shapes.find(node_id);
        if (shapeIt == document->shapes.end() || shapeIt->second.IsNull()) {
            set_error(error, AV_ERR_INVALID_ARGUMENT, "node has no shape");
            return 0;
        }

        const TopoDS_Shape& shape = shapeIt->second;
        const TopLoc_Location inverseShapeLocation = shape.Location().Inverted();
        if (!document->preMeshed) {
            BRepMesh_IncrementalMesh mesher(shape,
                                            document->effectiveLinearDeflection,
                                            false,
                                            document->options.angular_deflection,
                                            document->options.parallel != 0);
        }

        struct FaceRange {
            uint32_t first;
            uint32_t count;
            uint32_t faceIndex;
            uint32_t color; // packed 0xRRGGBBAA, 0 = use part color
        };
        std::vector<float> positions;
        std::vector<uint32_t> indices;
        std::vector<FaceRange> faces;
        uint32_t vertexOffset = 0;
        uint32_t faceIndex = 0;

        for (TopExp_Explorer explorer(shape, TopAbs_FACE); explorer.More(); explorer.Next(), ++faceIndex) {
            if (document->cancelled.load()) {
                set_error(error, AV_ERR_CANCELLED, "tessellation cancelled");
                return 0;
            }

            const TopoDS_Face face = TopoDS::Face(explorer.Current());
            TopLoc_Location location;
            const Handle(Poly_Triangulation) triangulation = BRep_Tool::Triangulation(face, location);
            if (triangulation.IsNull() || triangulation->NbTriangles() == 0) {
                continue;
            }

            const TopLoc_Location localLocation = inverseShapeLocation * location;
            const gp_Trsf transform = localLocation.Transformation();
            const int nodeCount = triangulation->NbNodes();
            positions.reserve(positions.size() + static_cast<size_t>(nodeCount) * 3);
            for (int i = 1; i <= nodeCount; ++i) {
                const gp_Pnt point = triangulation->Node(i).Transformed(transform);
                positions.push_back(static_cast<float>(point.X()));
                positions.push_back(static_cast<float>(point.Y()));
                positions.push_back(static_cast<float>(point.Z()));
            }

            const uint32_t firstTriangle = static_cast<uint32_t>(indices.size() / 3);
            const bool reversed = (face.Orientation() == TopAbs_REVERSED);
            for (int i = 1; i <= triangulation->NbTriangles(); ++i) {
                int n1 = 0, n2 = 0, n3 = 0;
                triangulation->Triangle(i).Get(n1, n2, n3);
                if (reversed) std::swap(n2, n3);
                indices.push_back(vertexOffset + static_cast<uint32_t>(n1 - 1));
                indices.push_back(vertexOffset + static_cast<uint32_t>(n2 - 1));
                indices.push_back(vertexOffset + static_cast<uint32_t>(n3 - 1));
            }

            uint32_t packedColor = 0;
            Quantity_Color color;
            if (face_color(document, face, shape, color)) {
                const auto channel = [](double value) {
                    return static_cast<uint32_t>(std::lround(
                        std::max(0.0, std::min(1.0, value)) * 255.0));
                };
                packedColor = (channel(color.Red()) << 24) |
                              (channel(color.Green()) << 16) |
                              (channel(color.Blue()) << 8) | 0xFF;
            }
            faces.push_back({firstTriangle,
                             static_cast<uint32_t>(triangulation->NbTriangles()),
                             faceIndex,
                             packedColor});
            vertexOffset += static_cast<uint32_t>(nodeCount);
        }

        std::ofstream stream(out_path, std::ios::binary | std::ios::trunc);
        if (!stream) {
            set_error(error, AV_ERR_OPEN_FAILED, "cannot create mesh file");
            return 0;
        }

        const char magic[4] = {'A', 'V', 'M', '1'};
        const uint32_t version = 2;
        const uint32_t vertexCount = static_cast<uint32_t>(positions.size() / 3);
        const uint32_t indexCount = static_cast<uint32_t>(indices.size());
        const uint32_t faceCount = static_cast<uint32_t>(faces.size());
        const uint32_t reserved = 0;
        stream.write(magic, 4);
        stream.write(reinterpret_cast<const char*>(&version), sizeof(version));
        stream.write(reinterpret_cast<const char*>(&vertexCount), sizeof(vertexCount));
        stream.write(reinterpret_cast<const char*>(&indexCount), sizeof(indexCount));
        stream.write(reinterpret_cast<const char*>(&faceCount), sizeof(faceCount));
        stream.write(reinterpret_cast<const char*>(&reserved), sizeof(reserved));
        stream.write(reinterpret_cast<const char*>(positions.data()),
                     static_cast<std::streamsize>(positions.size() * sizeof(float)));
        stream.write(reinterpret_cast<const char*>(indices.data()),
                     static_cast<std::streamsize>(indices.size() * sizeof(uint32_t)));
        stream.write(reinterpret_cast<const char*>(faces.data()),
                     static_cast<std::streamsize>(faces.size() * sizeof(FaceRange)));
        stream.close();

        set_error(error, AV_OK, "ok");
        return 1;
    } catch (const std::exception& exception) {
        set_error(error, AV_ERR_PARSE_FAILED, exception.what());
        return 0;
    } catch (...) {
        set_error(error, AV_ERR_PARSE_FAILED, "unknown OCCT exception");
        return 0;
    }
}

char* av_document_edges_json(av_document* document,
                             const char* node_id,
                             av_error* error)
{
    if (!document || !node_id) {
        set_error(error, AV_ERR_INVALID_ARGUMENT, "invalid edge query");
        return nullptr;
    }

    try {
        std::lock_guard<std::mutex> lock(document->mutex);
        const auto shapeIt = document->shapes.find(node_id);
        if (shapeIt == document->shapes.end() || shapeIt->second.IsNull()) {
            set_error(error, AV_ERR_INVALID_ARGUMENT, "edge node not found");
            return nullptr;
        }
        const gp_Trsf inverseShapeTransform = shapeIt->second.Location().Inverted().Transformation();

        std::ostringstream json;
        json << std::setprecision(6);
        json << "{\"edges\":[";
        int edgeIndex = 0;
        bool firstEdge = true;
        for (TopExp_Explorer explorer(shapeIt->second, TopAbs_EDGE); explorer.More(); explorer.Next(), ++edgeIndex) {
            if (document->cancelled.load()) {
                set_error(error, AV_ERR_CANCELLED, "edge query cancelled");
                return nullptr;
            }
            const TopoDS_Edge edge = TopoDS::Edge(explorer.Current());
            GProp_GProps properties;
            BRepGProp::LinearProperties(edge, properties);
            BRepAdaptor_Curve curve(edge);
            // GCPnts_UniformAbscissa takes a point count, not a segment count.
            // Curved edges need enough samples for screen-space picking to stay
            // close to the projected curve, especially on circles and large arcs.
            const GeomAbs_CurveType curveType = curve.GetType();
            const int samplePoints =
                curveType == GeomAbs_Line ? 2
                : (curveType == GeomAbs_Circle || curveType == GeomAbs_Ellipse) ? 48
                : 24;
            GCPnts_UniformAbscissa sampler(curve, samplePoints);
            if (!firstEdge) json << ",";
            firstEdge = false;
            json << "{\"i\":" << edgeIndex << ",\"length\":" << std::abs(properties.Mass());
            if (curve.GetType() == GeomAbs_Circle) {
                const gp_Circ circle = curve.Circle();
                const gp_Pnt center = circle.Location().Transformed(inverseShapeTransform);
                const double radius = circle.Radius() * std::abs(inverseShapeTransform.ScaleFactor());
                json << ",\"center\":[" << center.X() << "," << center.Y() << ","
                     << center.Z() << "],\"radius\":" << radius;
            }
            json << ",\"points\":[";
            bool wrotePoint = false;
            if (sampler.IsDone() && sampler.NbPoints() >= 2) {
                for (int i = 1; i <= sampler.NbPoints(); ++i) {
                    if (i > 1) json << ",";
                    const gp_Pnt point = curve.Value(sampler.Parameter(i))
                                             .Transformed(inverseShapeTransform);
                    json << "[" << point.X() << "," << point.Y() << "," << point.Z() << "]";
                    wrotePoint = true;
                }
            }
            if (!wrotePoint) {
                const int fallbackPoints = curveType == GeomAbs_Line ? 2 : 24;
                const double firstParameter = curve.FirstParameter();
                const double lastParameter = curve.LastParameter();
                for (int i = 0; i < fallbackPoints; ++i) {
                    if (i > 0) json << ",";
                    const double fraction = fallbackPoints > 1
                        ? static_cast<double>(i) / static_cast<double>(fallbackPoints - 1)
                        : 0.0;
                    const gp_Pnt point = curve.Value(
                        firstParameter + (lastParameter - firstParameter) * fraction
                    ).Transformed(inverseShapeTransform);
                    json << "[" << point.X() << "," << point.Y() << "," << point.Z() << "]";
                }
            }
            json << "]}";
        }
        json << "]}";

        const std::string value = json.str();
        char* result = static_cast<char*>(std::malloc(value.size() + 1));
        if (!result) {
            set_error(error, AV_ERR_OUT_OF_MEMORY, "cannot allocate edge JSON");
            return nullptr;
        }
        std::memcpy(result, value.c_str(), value.size() + 1);
        set_error(error, AV_OK, "ok");
        return result;
    } catch (const std::exception& exception) {
        set_error(error, AV_ERR_MEASURE_FAILED, exception.what());
        return nullptr;
    } catch (...) {
        set_error(error, AV_ERR_MEASURE_FAILED, "unknown OCCT exception");
        return nullptr;
    }
}

char* av_document_edge_length_json(av_document* document,
                                   const char* node_id,
                                   int edge_index,
                                   av_error* error)
{
    if (!document || !node_id || edge_index < 0) {
        set_error(error, AV_ERR_INVALID_ARGUMENT, "invalid edge length query");
        return nullptr;
    }

    try {
        std::lock_guard<std::mutex> lock(document->mutex);
        const auto shapeIt = document->shapes.find(node_id);
        if (shapeIt == document->shapes.end() || shapeIt->second.IsNull()) {
            set_error(error, AV_ERR_INVALID_ARGUMENT, "edge node not found");
            return nullptr;
        }

        int index = 0;
        for (TopExp_Explorer explorer(shapeIt->second, TopAbs_EDGE); explorer.More(); explorer.Next(), ++index) {
            if (index != edge_index) continue;
            GProp_GProps properties;
            BRepGProp::LinearProperties(explorer.Current(), properties);
            std::ostringstream json;
            json << std::setprecision(12);
            json << "{\"length\":" << std::abs(properties.Mass()) << ",\"exact\":true}";
            const std::string value = json.str();
            char* result = static_cast<char*>(std::malloc(value.size() + 1));
            if (!result) {
                set_error(error, AV_ERR_OUT_OF_MEMORY, "cannot allocate edge length JSON");
                return nullptr;
            }
            std::memcpy(result, value.c_str(), value.size() + 1);
            set_error(error, AV_OK, "ok");
            return result;
        }
        set_error(error, AV_ERR_INVALID_ARGUMENT, "edge index out of range");
        return nullptr;
    } catch (const std::exception& exception) {
        set_error(error, AV_ERR_MEASURE_FAILED, exception.what());
        return nullptr;
    } catch (...) {
        set_error(error, AV_ERR_MEASURE_FAILED, "unknown OCCT exception");
        return nullptr;
    }
}

char* av_document_section_json(av_document* document,
                               double nx, double ny, double nz,
                               double px, double py, double pz,
                               av_error* error)
{
    if (!document) {
        set_error(error, AV_ERR_INVALID_ARGUMENT, "null document");
        return nullptr;
    }
    const double length = std::sqrt(nx * nx + ny * ny + nz * nz);
    if (length < 1e-12) {
        set_error(error, AV_ERR_INVALID_ARGUMENT, "zero section normal");
        return nullptr;
    }

    try {
        std::lock_guard<std::mutex> lock(document->mutex);
        const auto rootIt = document->shapes.find("root");
        if (rootIt == document->shapes.end() || rootIt->second.IsNull()) {
            set_error(error, AV_ERR_INVALID_ARGUMENT, "no model for section");
            return nullptr;
        }

        const gp_Pln plane(gp_Pnt(px, py, pz), gp_Dir(nx / length, ny / length, nz / length));
        double area = 0.0;
        double perimeter = 0.0;
        int loops = 0;
        struct SectionPrimitive {
            std::string type;
            std::array<double, 2> a{0.0, 0.0};
            std::array<double, 2> b{0.0, 0.0};
            std::array<double, 2> center{0.0, 0.0};
            double radius = 0.0;
            double start = 0.0;
            double end = 0.0;
            std::array<double, 2> major{1.0, 0.0};
            double majorRadius = 0.0;
            double ratio = 1.0;
            int degree = 0;
            bool rational = false;
            bool periodic = false;
            bool closed = false;
            std::vector<double> knots;
            std::vector<double> weights;
            std::vector<std::array<double, 2>> points;
        };
        std::vector<std::vector<std::array<double, 2>>> profiles;
        std::vector<std::vector<SectionPrimitive>> primitiveLoops;
        const gp_Pnt planeOrigin = plane.Location();
        const gp_Dir planeX = plane.Position().XDirection();
        const gp_Dir planeY = plane.Position().YDirection();

        auto toPlaneUV = [&](const gp_Pnt& point) {
            const gp_Vec offset(planeOrigin, point);
            return std::array<double, 2>{
                offset.Dot(gp_Vec(planeX)),
                offset.Dot(gp_Vec(planeY))
            };
        };

        auto processSolid = [&](const TopoDS_Shape& solid) {
            BRepAlgoAPI_Section section(solid, plane, false);
            section.Build();
            if (!section.IsDone()) return;

            occ::handle<NCollection_HSequence<TopoDS_Shape>> edges = new NCollection_HSequence<TopoDS_Shape>();
            for (TopExp_Explorer explorer(section.Shape(), TopAbs_EDGE); explorer.More(); explorer.Next()) {
                const TopoDS_Shape edge = explorer.Current();
                edges->Append(edge);
                GProp_GProps linear;
                BRepGProp::LinearProperties(edge, linear);
                perimeter += std::abs(linear.Mass());
            }
            if (edges->IsEmpty()) return;

            const occ::handle<NCollection_HSequence<TopoDS_Shape>> wires =
                ShapeAnalysis_FreeBounds::ConnectEdgesToWires(edges, 1e-3, false);
            if (wires.IsNull() || wires->IsEmpty()) return;

            struct SectionLoop {
                TopoDS_Wire wire;
                double area;
            };
            std::vector<SectionLoop> sectionLoops;

            for (int i = 1; i <= wires->Length(); ++i) {
                const TopoDS_Shape shape = wires->Value(i);
                if (shape.ShapeType() != TopAbs_WIRE) continue;
                const TopoDS_Wire wire = TopoDS::Wire(shape);
                BRepBuilderAPI_MakeFace faceBuilder(plane, wire);
                if (!faceBuilder.IsDone()) continue;
                GProp_GProps surface;
                BRepGProp::SurfaceProperties(faceBuilder.Face(), surface);
                sectionLoops.push_back({wire, std::abs(surface.Mass())});
            }

            loops += static_cast<int>(sectionLoops.size());
            if (sectionLoops.empty()) return;

            for (const SectionLoop& loop : sectionLoops) {
                std::vector<std::array<double, 2>> polyline;
                std::vector<SectionPrimitive> loopPrimitives;

                for (BRepTools_WireExplorer explorer(loop.wire); explorer.More(); explorer.Next()) {
                    BRepAdaptor_Curve curve(explorer.Current());
                    const bool reversed = explorer.Orientation() == TopAbs_REVERSED;
                    const double first = curve.FirstParameter();
                    const double last = curve.LastParameter();

                    bool exactPrimitive = false;
                    const GeomAbs_CurveType curveType = curve.GetType();

                    if (curveType == GeomAbs_Line) {
                        gp_Pnt start = curve.Value(first);
                        gp_Pnt end = curve.Value(last);
                        if (reversed) std::swap(start, end);
                        const auto uvStart = toPlaneUV(start);
                        const auto uvEnd = toPlaneUV(end);
                        const double du = uvStart[0] - uvEnd[0];
                        const double dv = uvStart[1] - uvEnd[1];
                        if (std::sqrt(du * du + dv * dv) > 1e-9) {
                            SectionPrimitive primitive;
                            primitive.type = "line";
                            primitive.a = uvStart;
                            primitive.b = uvEnd;
                            loopPrimitives.push_back(std::move(primitive));
                            exactPrimitive = true;
                        }
                    } else if (curveType == GeomAbs_Circle) {
                        const gp_Circ circle = curve.Circle();
                        const gp_Pnt centerPoint = circle.Location();
                        const auto center = toPlaneUV(centerPoint);
                        const bool closed = curve.IsClosed() ||
                            std::abs((last - first) - 2.0 * 3.14159265358979323846) < 1e-6;

                        if (closed) {
                            SectionPrimitive primitive;
                            primitive.type = "circle";
                            primitive.center = center;
                            primitive.radius = circle.Radius();
                            loopPrimitives.push_back(std::move(primitive));
                            exactPrimitive = true;
                        } else {
                            const double middle = first + (last - first) * 0.5;
                            gp_Pnt start = curve.Value(first);
                            gp_Pnt mid = curve.Value(middle);
                            gp_Pnt end = curve.Value(last);
                            if (reversed) std::swap(start, end);
                            const auto uvStart = toPlaneUV(start);
                            const auto uvMid = toPlaneUV(mid);
                            const auto uvEnd = toPlaneUV(end);

                            double startAngle = std::atan2(
                                uvStart[1] - center[1], uvStart[0] - center[0]
                            );
                            double endAngle = std::atan2(
                                uvEnd[1] - center[1], uvEnd[0] - center[0]
                            );
                            const double cross =
                                (uvStart[0] - center[0]) * (uvMid[1] - center[1]) -
                                (uvStart[1] - center[1]) * (uvMid[0] - center[0]);
                            if (cross < 0.0) {
                                std::swap(startAngle, endAngle);
                            }
                            const double twoPi = 2.0 * 3.14159265358979323846;
                            while (endAngle < startAngle) endAngle += twoPi;
                            const double radiansToDegrees = 180.0 / 3.14159265358979323846;

                            SectionPrimitive primitive;
                            primitive.type = "arc";
                            primitive.center = center;
                            primitive.radius = circle.Radius();
                            primitive.start = startAngle * radiansToDegrees;
                            primitive.end = endAngle * radiansToDegrees;
                            loopPrimitives.push_back(std::move(primitive));
                            exactPrimitive = true;
                        }
                    } else if (curveType == GeomAbs_Ellipse) {
                        try {
                            const gp_Elips ellipse = curve.Ellipse();
                            const auto center = toPlaneUV(ellipse.Location());
                            const gp_Dir majorDirection = ellipse.XAxis().Direction();
                            double majorU = majorDirection.Dot(planeX);
                            double majorV = majorDirection.Dot(planeY);
                            const double directionLength = std::sqrt(majorU * majorU + majorV * majorV);
                            const double majorRadius = ellipse.MajorRadius();
                            const double minorRadius = ellipse.MinorRadius();
                            if (directionLength > 1e-9 && majorRadius > 1e-9) {
                                majorU /= directionLength;
                                majorV /= directionLength;
                                const bool closed = curve.IsClosed() ||
                                    std::abs((last - first) - 2.0 * 3.14159265358979323846) < 1e-6;
                                const double twoPi = 2.0 * 3.14159265358979323846;
                                double startParameter = 0.0;
                                double endParameter = twoPi;

                                if (!closed) {
                                    const double middle = first + (last - first) * 0.5;
                                    gp_Pnt startPoint = curve.Value(first);
                                    gp_Pnt midPoint = curve.Value(middle);
                                    gp_Pnt endPoint = curve.Value(last);
                                    if (reversed) std::swap(startPoint, endPoint);
                                    const auto uvStart = toPlaneUV(startPoint);
                                    const auto uvMid = toPlaneUV(midPoint);
                                    const auto uvEnd = toPlaneUV(endPoint);
                                    startParameter = std::atan2(
                                        uvStart[1] - center[1], uvStart[0] - center[0]
                                    );
                                    endParameter = std::atan2(
                                        uvEnd[1] - center[1], uvEnd[0] - center[0]
                                    );
                                    const double cross =
                                        (uvStart[0] - center[0]) * (uvMid[1] - center[1]) -
                                        (uvStart[1] - center[1]) * (uvMid[0] - center[0]);
                                    if (cross < 0.0) {
                                        std::swap(startParameter, endParameter);
                                    }
                                    while (endParameter < startParameter) endParameter += twoPi;
                                }

                                SectionPrimitive primitive;
                                primitive.type = "ellipse";
                                primitive.center = center;
                                primitive.major = {majorU, majorV};
                                primitive.majorRadius = majorRadius;
                                primitive.ratio = minorRadius / majorRadius;
                                primitive.start = startParameter;
                                primitive.end = endParameter;
                                primitive.closed = closed;
                                loopPrimitives.push_back(std::move(primitive));
                                exactPrimitive = true;
                            }
                        } catch (...) {
                            exactPrimitive = false;
                        }
                    } else if (curveType == GeomAbs_BSplineCurve) {
                        try {
                            Handle(Geom_BSplineCurve) bspline = curve.BSpline();
                            if (!bspline.IsNull()) {
                                Handle(Geom_BSplineCurve) exact = bspline;
                                const double firstParameter = bspline->FirstParameter();
                                const double lastParameter = bspline->LastParameter();
                                const bool full =
                                    std::abs(first - firstParameter) < 1e-7 &&
                                    std::abs(last - lastParameter) < 1e-7;
                                if (!full) {
                                    if (bspline->IsPeriodic()) {
                                        throw std::runtime_error("trimmed periodic spline");
                                    }
                                    exact = Handle(Geom_BSplineCurve)::DownCast(bspline->Copy());
                                    exact->Segment(first, last);
                                }

                                const int poleCount = exact->NbPoles();
                                const int knotCount = exact->NbKnots();
                                if (poleCount > 1 && poleCount <= 512 && knotCount <= 1024 &&
                                    exact->Degree() >= 1) {
                                    const NCollection_Array1<gp_Pnt>& poles = exact->Poles();
                                    const NCollection_Array1<double>& knotValues = exact->Knots();
                                    const NCollection_Array1<int>& multiplicities = exact->Multiplicities();

                                    SectionPrimitive primitive;
                                    primitive.type = "spline";
                                    primitive.degree = exact->Degree();
                                    primitive.rational = exact->IsRational();
                                    primitive.periodic = exact->IsPeriodic();
                                    primitive.closed = exact->IsClosed();
                                    for (int i = 1; i <= knotCount; ++i) {
                                        for (int repeat = 0; repeat < multiplicities(i); ++repeat) {
                                            primitive.knots.push_back(knotValues(i));
                                        }
                                    }
                                    for (int i = 1; i <= poleCount; ++i) {
                                        const auto uv = toPlaneUV(poles(i));
                                        primitive.points.push_back(uv);
                                    }
                                    if (primitive.rational) {
                                        const NCollection_Array1<double>* weights = exact->Weights();
                                        if (weights != nullptr) {
                                            for (int i = 1; i <= poleCount; ++i) {
                                                primitive.weights.push_back((*weights)(i));
                                            }
                                        }
                                    }
                                    loopPrimitives.push_back(std::move(primitive));
                                    exactPrimitive = true;
                                }
                            }
                        } catch (...) {
                            exactPrimitive = false;
                        }
                    }
                    std::vector<std::array<double, 2>> edgePoints;
                    GCPnts_QuasiUniformDeflection sampler(curve, 0.25);
                    if (sampler.IsDone()) {
                        for (int step = 1; step <= sampler.NbPoints(); ++step) {
                            const int k = reversed ? sampler.NbPoints() - step + 1 : step;
                            const gp_Pnt point = sampler.Value(k);
                            const auto uv = toPlaneUV(point);
                            if (!edgePoints.empty()) {
                                const auto& previous = edgePoints.back();
                                const double du = previous[0] - uv[0];
                                const double dv = previous[1] - uv[1];
                                if (std::sqrt(du * du + dv * dv) < 1e-6) continue;
                            }
                            edgePoints.push_back(uv);
                        }
                    }

                    if (!exactPrimitive && edgePoints.size() >= 2) {
                        SectionPrimitive primitive;
                        primitive.type = "polyline";
                        primitive.points = edgePoints;
                        loopPrimitives.push_back(std::move(primitive));
                    }

                    for (const auto& uv : edgePoints) {
                        if (!polyline.empty()) {
                            const auto& lastPoint = polyline.back();
                            const double du = lastPoint[0] - uv[0];
                            const double dv = lastPoint[1] - uv[1];
                            if (std::sqrt(du * du + dv * dv) < 1e-6) continue;
                        }
                        polyline.push_back(uv);
                    }
                }
                if (polyline.size() >= 2) {
                    const auto& firstPoint = polyline.front();
                    const auto& lastPoint = polyline.back();
                    const double du = firstPoint[0] - lastPoint[0];
                    const double dv = firstPoint[1] - lastPoint[1];
                    if (std::sqrt(du * du + dv * dv) > 1e-6) {
                        polyline.push_back(firstPoint);
                    }
                    profiles.push_back(std::move(polyline));
                    primitiveLoops.push_back(std::move(loopPrimitives));
                }
            }

            size_t outer = 0;
            for (size_t i = 1; i < sectionLoops.size(); ++i) {
                if (sectionLoops[i].area > sectionLoops[outer].area) outer = i;
            }

            BRepBuilderAPI_MakeFace faceBuilder(plane, sectionLoops[outer].wire);
            for (size_t i = 0; i < sectionLoops.size(); ++i) {
                if (i != outer && faceBuilder.IsDone()) {
                    faceBuilder.Add(sectionLoops[i].wire);
                }
            }
            if (faceBuilder.IsDone()) {
                GProp_GProps surface;
                BRepGProp::SurfaceProperties(faceBuilder.Face(), surface);
                area += std::abs(surface.Mass());
            } else {
                area += sectionLoops[outer].area;
            }
        };

        int solidCount = 0;
        for (TopExp_Explorer explorer(rootIt->second, TopAbs_SOLID); explorer.More(); explorer.Next()) {
            processSolid(explorer.Current());
            ++solidCount;
        }
        if (solidCount == 0) {
            processSolid(rootIt->second);
        }

        std::ostringstream json;
        json << std::setprecision(12);
        json << "{\"area\":" << area << ",\"perimeter\":" << perimeter
             << ",\"loops\":" << loops << ",\"exact\":true,\"profiles\":[";
        for (size_t i = 0; i < profiles.size(); ++i) {
            if (i > 0) json << ",";
            json << "[";
            for (size_t j = 0; j < profiles[i].size(); ++j) {
                if (j > 0) json << ",";
                json << "[" << profiles[i][j][0] << "," << profiles[i][j][1] << "]";
            }
            json << "]";
        }
        json << "],\"primitives\":[";
        for (size_t i = 0; i < primitiveLoops.size(); ++i) {
            if (i > 0) json << ",";
            json << "[";
            for (size_t j = 0; j < primitiveLoops[i].size(); ++j) {
                if (j > 0) json << ",";
                const SectionPrimitive& primitive = primitiveLoops[i][j];
                json << "{\"type\":\"" << primitive.type << "\"";
                if (primitive.type == "line") {
                    json << ",\"a\":[" << primitive.a[0] << "," << primitive.a[1] << "]";
                    json << ",\"b\":[" << primitive.b[0] << "," << primitive.b[1] << "]";
                } else if (primitive.type == "arc" || primitive.type == "circle") {
                    json << ",\"center\":[" << primitive.center[0] << ","
                         << primitive.center[1] << "]";
                    json << ",\"radius\":" << primitive.radius;
                    if (primitive.type == "arc") {
                        json << ",\"start\":" << primitive.start
                             << ",\"end\":" << primitive.end;
                    }
                } else if (primitive.type == "ellipse") {
                    json << ",\"center\":[" << primitive.center[0] << ","
                         << primitive.center[1] << "]";
                    json << ",\"major\":[" << primitive.major[0] << ","
                         << primitive.major[1] << "]";
                    json << ",\"majorRadius\":" << primitive.majorRadius;
                    json << ",\"ratio\":" << primitive.ratio;
                    json << ",\"start\":" << primitive.start
                         << ",\"end\":" << primitive.end;
                    json << ",\"closed\":" << (primitive.closed ? "true" : "false");
                } else if (primitive.type == "spline") {
                    json << ",\"degree\":" << primitive.degree;
                    json << ",\"rational\":" << (primitive.rational ? "true" : "false");
                    json << ",\"periodic\":" << (primitive.periodic ? "true" : "false");
                    json << ",\"closed\":" << (primitive.closed ? "true" : "false");
                    json << ",\"knots\":[";
                    for (size_t k = 0; k < primitive.knots.size(); ++k) {
                        if (k > 0) json << ",";
                        json << primitive.knots[k];
                    }
                    json << "],\"weights\":[";
                    for (size_t k = 0; k < primitive.weights.size(); ++k) {
                        if (k > 0) json << ",";
                        json << primitive.weights[k];
                    }
                    json << "],\"poles\":[";
                    for (size_t k = 0; k < primitive.points.size(); ++k) {
                        if (k > 0) json << ",";
                        json << "[" << primitive.points[k][0] << ","
                             << primitive.points[k][1] << "]";
                    }
                    json << "]";
                } else if (primitive.type == "polyline") {
                    json << ",\"points\":[";
                    for (size_t k = 0; k < primitive.points.size(); ++k) {
                        if (k > 0) json << ",";
                        json << "[" << primitive.points[k][0] << "," << primitive.points[k][1] << "]";
                    }
                    json << "]";
                }
                json << "}";
            }
            json << "]";
        }
        json << "]}";
        const std::string value = json.str();
        char* result = static_cast<char*>(std::malloc(value.size() + 1));
        if (!result) {
            set_error(error, AV_ERR_OUT_OF_MEMORY, "cannot allocate section JSON");
            return nullptr;
        }
        std::memcpy(result, value.c_str(), value.size() + 1);
        set_error(error, AV_OK, "ok");
        return result;
    } catch (const std::exception& exception) {
        set_error(error, AV_ERR_MEASURE_FAILED, exception.what());
        return nullptr;
    } catch (...) {
        set_error(error, AV_ERR_MEASURE_FAILED, "unknown OCCT exception");
        return nullptr;
    }
}

char* av_document_face_info_json(av_document* document,
                                 const char* node_id,
                                 int face_index,
                                 av_error* error)
{
    if (!document || !node_id || face_index < 0) {
        set_error(error, AV_ERR_INVALID_ARGUMENT, "invalid face info arguments");
        return nullptr;
    }

    try {
        std::lock_guard<std::mutex> lock(document->mutex);
        const auto shapeIt = document->shapes.find(node_id);
        if (shapeIt == document->shapes.end()) {
            set_error(error, AV_ERR_INVALID_ARGUMENT, "face info node not found");
            return nullptr;
        }
        const TopoDS_Face face = face_for_index(shapeIt->second, face_index);
        if (face.IsNull()) {
            set_error(error, AV_ERR_INVALID_ARGUMENT, "face index out of range");
            return nullptr;
        }

        const FaceAnalytic info = analyse_face(face);
        std::ostringstream json;
        json << std::setprecision(12);
        json << "{\"type\":\"" << info.type << "\",\"area\":" << info.area;
        if (info.hasRadius) {
            json << ",\"radius\":" << info.radius << ",\"diameter\":" << info.radius * 2.0;
        }
        if (info.hasSecondaryRadius) {
            json << ",\"secondaryRadius\":" << info.secondaryRadius;
        }
        if (info.hasAxis) {
            json << ",\"axis\":[" << info.axis.X() << "," << info.axis.Y() << "," << info.axis.Z() << "]";
        }
        json << ",\"centroid\":[" << info.centroid.X() << "," << info.centroid.Y() << ","
             << info.centroid.Z() << "]}";

        const std::string value = json.str();
        char* result = static_cast<char*>(std::malloc(value.size() + 1));
        if (!result) {
            set_error(error, AV_ERR_OUT_OF_MEMORY, "cannot allocate face info JSON");
            return nullptr;
        }
        std::memcpy(result, value.c_str(), value.size() + 1);
        set_error(error, AV_OK, "ok");
        return result;
    } catch (const std::exception& exception) {
        set_error(error, AV_ERR_MEASURE_FAILED, exception.what());
        return nullptr;
    } catch (...) {
        set_error(error, AV_ERR_MEASURE_FAILED, "unknown OCCT exception");
        return nullptr;
    }
}

char* av_document_face_normal_json(av_document* document,
                                   const char* node_id,
                                   int face_index,
                                   double x, double y, double z,
                                   av_error* error)
{
    if (!document || !node_id || face_index < 0) {
        set_error(error, AV_ERR_INVALID_ARGUMENT, "invalid face normal query");
        return nullptr;
    }

    try {
        std::lock_guard<std::mutex> lock(document->mutex);
        const auto shapeIt = document->shapes.find(node_id);
        if (shapeIt == document->shapes.end()) {
            set_error(error, AV_ERR_INVALID_ARGUMENT, "face normal node not found");
            return nullptr;
        }
        const TopoDS_Face face = face_for_index(shapeIt->second, face_index);
        if (face.IsNull()) {
            set_error(error, AV_ERR_INVALID_ARGUMENT, "face normal index out of range");
            return nullptr;
        }

        BRepAdaptor_Surface surface(face);
        double u1 = 0.0, u2 = 0.0, v1 = 0.0, v2 = 0.0;
        BRepTools::UVBounds(face, u1, u2, v1, v2);

        TopLoc_Location location;
        const Handle(Geom_Surface) geomSurface = BRep_Tool::Surface(face, location);
        if (geomSurface.IsNull()) {
            set_error(error, AV_ERR_MEASURE_FAILED, "face has no geometry surface");
            return nullptr;
        }
        gp_Pnt localPoint(x, y, z);
        if (!location.IsIdentity()) {
            localPoint = localPoint.Transformed(location.Transformation().Inverted());
        }

        GeomAPI_ProjectPointOnSurf projector(
            localPoint, geomSurface, u1, u2, v1, v2, 1e-6
        );
        if (projector.NbPoints() == 0) {
            set_error(error, AV_ERR_MEASURE_FAILED, "cannot project point onto face");
            return nullptr;
        }

        double u = 0.0, v = 0.0;
        projector.LowerDistanceParameters(u, v);
        gp_Pnt point;
        gp_Vec du;
        gp_Vec dv;
        surface.D1(u, v, point, du, dv);
        gp_Vec normal = du.Crossed(dv);
        if (normal.Magnitude() < 1e-9) {
            BRepLProp_SLProps props(surface, u, v, 1, 1e-9);
            if (props.IsNormalDefined()) {
                normal = props.Normal();
            }
        }
        if (normal.Magnitude() < 1e-9) {
            set_error(error, AV_ERR_MEASURE_FAILED, "surface normal is undefined at this point");
            return nullptr;
        }
        normal.Normalize();
        if (face.Orientation() == TopAbs_REVERSED) {
            normal.Reverse();
        }

        const FaceAnalytic info = analyse_face(face);
        std::ostringstream json;
        json << std::setprecision(12);
        json << "{\"type\":\"" << info.type << "\",\"planar\":"
             << (surface.GetType() == GeomAbs_Plane ? "true" : "false");
        json << ",\"point\":[" << point.X() << "," << point.Y() << "," << point.Z() << "]";
        json << ",\"normal\":[" << normal.X() << "," << normal.Y() << "," << normal.Z() << "]}";

        const std::string value = json.str();
        char* result = static_cast<char*>(std::malloc(value.size() + 1));
        if (!result) {
            set_error(error, AV_ERR_OUT_OF_MEMORY, "cannot allocate face normal JSON");
            return nullptr;
        }
        std::memcpy(result, value.c_str(), value.size() + 1);
        set_error(error, AV_OK, "ok");
        return result;
    } catch (const std::exception& exception) {
        set_error(error, AV_ERR_MEASURE_FAILED, exception.what());
        return nullptr;
    } catch (...) {
        set_error(error, AV_ERR_MEASURE_FAILED, "unknown OCCT exception");
        return nullptr;
    }
}

char* av_document_entity_direction_json(av_document* document,
                                        const char* node_id,
                                        int kind,
                                        int index,
                                        av_error* error)
{
    if (!document || !node_id || (kind != 1 && kind != 2) || index < 0) {
        set_error(error, AV_ERR_INVALID_ARGUMENT, "invalid entity direction arguments");
        return nullptr;
    }

    try {
        std::lock_guard<std::mutex> lock(document->mutex);
        const auto shapeIt = document->shapes.find(node_id);
        if (shapeIt == document->shapes.end()) {
            set_error(error, AV_ERR_INVALID_ARGUMENT, "entity direction node not found");
            return nullptr;
        }
        const EntityAxis axis = axis_for_entity(shapeIt->second, kind, index);
        if (!axis.hasAxis) {
            set_error(error, AV_ERR_MEASURE_FAILED, "entity has no usable direction");
            return nullptr;
        }
        std::ostringstream json;
        json << std::setprecision(12);
        json << "{\"kind\":\"" << (kind == 2 ? "edge" : "face") << "\"";
        json << ",\"direction\":[" << axis.direction.X() << ","
             << axis.direction.Y() << "," << axis.direction.Z() << "]}";
        const std::string value = json.str();
        char* result = static_cast<char*>(std::malloc(value.size() + 1));
        if (!result) {
            set_error(error, AV_ERR_OUT_OF_MEMORY, "cannot allocate entity direction JSON");
            return nullptr;
        }
        std::memcpy(result, value.c_str(), value.size() + 1);
        set_error(error, AV_OK, "ok");
        return result;
    } catch (const std::exception& exception) {
        set_error(error, AV_ERR_MEASURE_FAILED, exception.what());
        return nullptr;
    } catch (...) {
        set_error(error, AV_ERR_MEASURE_FAILED, "unknown OCCT exception");
        return nullptr;
    }
}

char* av_document_entity_measure_json(av_document* document,
                                      const char* node_a,
                                      int kind_a,
                                      int index_a,
                                      const char* node_b,
                                      int kind_b,
                                      int index_b,
                                      double reference_x,
                                      double reference_y,
                                      double reference_z,
                                      av_error* error)
{
    if (!document || !node_a || !node_b || kind_a < 0 || kind_a > 2 || kind_b < 0 || kind_b > 2) {
        set_error(error, AV_ERR_INVALID_ARGUMENT, "invalid entity measurement arguments");
        return nullptr;
    }

    try {
        std::lock_guard<std::mutex> lock(document->mutex);
        const auto aIt = document->shapes.find(node_a);
        const auto bIt = document->shapes.find(node_b);
        if (aIt == document->shapes.end() || bIt == document->shapes.end()) {
            set_error(error, AV_ERR_INVALID_ARGUMENT, "entity measurement node not found");
            return nullptr;
        }

        const TopoDS_Shape a = shape_for_entity(aIt->second, kind_a, index_a);
        const TopoDS_Shape b = shape_for_entity(bIt->second, kind_b, index_b);
        if (a.IsNull() || b.IsNull()) {
            set_error(error, AV_ERR_INVALID_ARGUMENT, "entity index out of range");
            return nullptr;
        }

        BRepExtrema_DistShapeShape distance(a, b);
        distance.Perform();
        if (!distance.IsDone() || distance.NbSolution() == 0) {
            set_error(error, AV_ERR_MEASURE_FAILED, "OCCT could not measure the entities");
            return nullptr;
        }

        const gp_Pnt p1 = distance.PointOnShape1(1);
        const gp_Pnt p2 = distance.PointOnShape2(1);

        const EntityAxis axisA = axis_for_entity(aIt->second, kind_a, index_a);
        const EntityAxis axisB = axis_for_entity(bIt->second, kind_b, index_b);

        bool hasAngle = false;
        bool angleExact = true;
        std::string angleKind;
        double angleDegrees = 0.0;
        const double radiansToDegrees = 180.0 / 3.14159265358979323846;

        if (kind_a == 1 && kind_b == 1) {
            if (axisA.hasAxis && axisB.hasAxis) {
                double dot = std::abs(axisA.direction.Dot(axisB.direction));
                dot = std::max(0.0, std::min(1.0, dot));
                angleDegrees = std::acos(dot) * radiansToDegrees;
                hasAngle = true;
                angleKind = "face-face";
            }
        } else if (kind_a == 2 && kind_b == 2) {
            if (axisA.hasAxis && axisB.hasAxis) {
                double dot = std::abs(axisA.direction.Dot(axisB.direction));
                dot = std::max(0.0, std::min(1.0, dot));
                angleDegrees = std::acos(dot) * radiansToDegrees;
                hasAngle = true;
                angleKind = "edge-edge";
                angleExact = axisA.linear && axisB.linear;
            }
        } else if ((kind_a == 2 && kind_b == 1) || (kind_a == 1 && kind_b == 2)) {
            const EntityAxis& edgeAxis = kind_a == 2 ? axisA : axisB;
            const EntityAxis& faceAxis = kind_a == 1 ? axisA : axisB;
            if (edgeAxis.hasAxis && faceAxis.hasAxis && faceAxis.planar) {
                double dot = std::abs(edgeAxis.direction.Dot(faceAxis.direction));
                dot = std::max(0.0, std::min(1.0, dot));
                angleDegrees = std::asin(dot) * radiansToDegrees;
                hasAngle = true;
                angleKind = "edge-face";
                angleExact = edgeAxis.linear;
            }
        }

        bool hasDirected = false;
        double directedDegrees = 0.0;
        const double referenceLength =
            std::sqrt(reference_x * reference_x + reference_y * reference_y + reference_z * reference_z);
        if (hasAngle && angleKind != "edge-face" && referenceLength > 1e-9 &&
            axisA.hasAxis && axisB.hasAxis) {
            const gp_Dir reference(
                reference_x / referenceLength,
                reference_y / referenceLength,
                reference_z / referenceLength
            );
            const gp_Vec cross = gp_Vec(axisA.direction).Crossed(gp_Vec(axisB.direction));
            const double dot = axisA.direction.Dot(axisB.direction);
            const double determinant = cross.Dot(gp_Vec(reference));
            directedDegrees = std::atan2(determinant, dot) * radiansToDegrees;
            hasDirected = true;
        }

        std::ostringstream json;
        json << std::setprecision(12);
        json << "{\"value\":" << distance.Value() << ",\"unit\":\"mm\",\"exact\":true";
        json << ",\"points\":[[" << p1.X() << "," << p1.Y() << "," << p1.Z() << "],["
             << p2.X() << "," << p2.Y() << "," << p2.Z() << "]]";
        if (hasAngle) {
            json << ",\"angle\":" << angleDegrees;
            json << ",\"angleKind\":\"" << angleKind << "\"";
            json << ",\"angleExact\":" << (angleExact ? "true" : "false");
            if (angleKind != "edge-face") {
                json << ",\"supplement\":" << (180.0 - angleDegrees);
            }
        }
        if (hasDirected) {
            json << ",\"directedAngle\":" << directedDegrees;
        }
        json << "}";

        const std::string value = json.str();
        char* result = static_cast<char*>(std::malloc(value.size() + 1));
        if (!result) {
            set_error(error, AV_ERR_OUT_OF_MEMORY, "cannot allocate entity measurement JSON");
            return nullptr;
        }
        std::memcpy(result, value.c_str(), value.size() + 1);
        set_error(error, AV_OK, "ok");
        return result;
    } catch (const std::exception& exception) {
        set_error(error, AV_ERR_MEASURE_FAILED, exception.what());
        return nullptr;
    } catch (...) {
        set_error(error, AV_ERR_MEASURE_FAILED, "unknown OCCT exception");
        return nullptr;
    }
}

char* av_document_measure_json(av_document* document,
                               const char* node_a,
                               int face_a,
                               const char* node_b,
                               int face_b,
                               av_error* error)
{
    if (!document || !node_a || !node_b) {
        set_error(error, AV_ERR_INVALID_ARGUMENT, "invalid measurement arguments");
        return nullptr;
    }

    try {
        std::lock_guard<std::mutex> lock(document->mutex);
        const auto aIt = document->shapes.find(node_a);
        const auto bIt = document->shapes.find(node_b);
        if (aIt == document->shapes.end() || bIt == document->shapes.end()) {
            set_error(error, AV_ERR_INVALID_ARGUMENT, "measurement node not found");
            return nullptr;
        }

        const TopoDS_Shape a = shape_for_face(aIt->second, face_a);
        const TopoDS_Shape b = shape_for_face(bIt->second, face_b);

        BRepExtrema_DistShapeShape distance(a, b);
        distance.Perform();
        if (!distance.IsDone() || distance.NbSolution() == 0) {
            set_error(error, AV_ERR_MEASURE_FAILED, "OCCT could not measure the shapes");
            return nullptr;
        }

        const gp_Pnt p1 = distance.PointOnShape1(1);
        const gp_Pnt p2 = distance.PointOnShape2(1);

        bool hasAngle = false;
        double angleDegrees = 0.0;
        if (face_a >= 0 && face_b >= 0) {
            const TopoDS_Face fa = face_for_index(aIt->second, face_a);
            const TopoDS_Face fb = face_for_index(bIt->second, face_b);
            if (!fa.IsNull() && !fb.IsNull()) {
                const FaceAnalytic ia = analyse_face(fa);
                const FaceAnalytic ib = analyse_face(fb);
                if (ia.hasAxis && ib.hasAxis) {
                    double dot = std::abs(ia.axis.Dot(ib.axis));
                    dot = std::max(-1.0, std::min(1.0, dot));
                    angleDegrees = std::acos(dot) * 180.0 / 3.14159265358979323846;
                    hasAngle = true;
                }
            }
        }

        std::ostringstream json;
        json << std::setprecision(12);
        json << "{\"value\":" << distance.Value() << ",\"unit\":\"mm\",\"exact\":true";
        json << ",\"points\":[[" << p1.X() << "," << p1.Y() << "," << p1.Z() << "],["
             << p2.X() << "," << p2.Y() << "," << p2.Z() << "]]";
        if (hasAngle) {
            json << ",\"angle\":" << angleDegrees;
            json << ",\"supplement\":" << (180.0 - angleDegrees);
        }
        json << "}";
        const std::string value = json.str();
        char* result = static_cast<char*>(std::malloc(value.size() + 1));
        if (!result) {
            set_error(error, AV_ERR_OUT_OF_MEMORY, "cannot allocate measurement JSON");
            return nullptr;
        }
        std::memcpy(result, value.c_str(), value.size() + 1);
        set_error(error, AV_OK, "ok");
        return result;
    } catch (const std::exception& exception) {
        set_error(error, AV_ERR_MEASURE_FAILED, exception.what());
        return nullptr;
    } catch (...) {
        set_error(error, AV_ERR_MEASURE_FAILED, "unknown OCCT exception");
        return nullptr;
    }
}

void av_string_free(char* string)
{
    std::free(string);
}

} // extern "C"
