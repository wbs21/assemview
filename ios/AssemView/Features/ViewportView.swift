import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct ViewportView: View {
    @Bindable var model: AppModel
    @State private var showImporter = false
    @State private var isExplodeControlVisible = false
    @State private var measurementName = ""
    @State private var isNamingMeasurement = false
    @State private var isSaveButtonActive = false
    @State private var isMeasurementHistoryExpanded = false
    @State private var isAboutPresented = false

    private var isPhone: Bool {
        UIDevice.current.userInterfaceIdiom == .phone
    }

    private enum TopActionIcon {
        case system(String)
        case asset(String)
    }

    var body: some View {
        ZStack {
            ViewerWebView(bridge: model.bridge) { message in
                model.handle(message)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .ignoresSafeArea()

            if model.isTreePresented {
                treeDrawer
            }

            VStack(spacing: 0) {
                topBar
                Spacer(minLength: 0)
                bottomArea
            }
            .padding(.horizontal, 14)
            .padding(.top, isPhone ? 0 : 8)
            .padding(.bottom, isPhone ? 0 : 22)

            rightOverlayControls

            if !model.isTreePresented,
               model.isMeasuring || !model.measurementHistory.isEmpty {
                measurementHistorySidebar
            }

            if model.isLoading {
                loadingOverlay
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RadialGradient(
                colors: [
                    Color(red: 0.204, green: 0.275, blue: 0.361),
                    Color(red: 0.125, green: 0.173, blue: 0.231),
                    Color(red: 0.063, green: 0.090, blue: 0.133)
                ],
                center: .center,
                startRadius: 12,
                endRadius: 720
            )
            .ignoresSafeArea()
        )
        .sheet(isPresented: $model.isHistoryPresented) {
            MeasurementHistoryPanel(model: model)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $isAboutPresented) {
            AboutView()
        }
        .alert("Save Measurement", isPresented: $isNamingMeasurement) {
            TextField("Measurement name", text: $measurementName)
            Button("Cancel", role: .cancel) {
                isSaveButtonActive = false
            }
            Button("Save") {
                model.saveCurrentMeasurement(named: measurementName)
                isSaveButtonActive = false
            }
            .disabled(measurementName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        } message: {
            Text("Give this measurement a name before saving it to the history log.")
        }
        .sheet(isPresented: $model.isScreenshotPresented, onDismiss: {
            model.screenshotImage = nil
        }) {
            if let image = model.screenshotImage {
                ShareSheet(items: [image])
            }
        }
        .fileImporter(
            isPresented: $showImporter,
            allowedContentTypes: [.stepModel],
            allowsMultipleSelection: false
        ) { result in
            model.handlePickedFile(result)
        }
        .onAppear {
            #if DEBUG
            DebugAutomation.run(model: model)
            #endif
        }
    }

    private func toggleTree() {
        withAnimation(.easeOut(duration: 0.24)) {
            model.isTreePresented.toggle()
        }
    }

    private var treeDrawer: some View {
        GeometryReader { proxy in
            let width = proxy.size.width / 3

            ZStack(alignment: .leading) {
                Color.black.opacity(0.18)
                    .ignoresSafeArea()
                    .contentShape(Rectangle())
                    .onTapGesture {
                        toggleTree()
                    }
                    .transition(.opacity)

                TreePanel(model: model, compact: width < 220)
                    .frame(width: width)
                    .background(Color(red: 0.045, green: 0.060, blue: 0.085).opacity(0.58))
                    .clipShape(
                        UnevenRoundedRectangle(
                            topLeadingRadius: 0,
                            bottomLeadingRadius: 0,
                            bottomTrailingRadius: 22,
                            topTrailingRadius: 22,
                            style: .continuous
                        )
                    )
                    .overlay(alignment: .trailing) {
                        Rectangle()
                            .fill(.white.opacity(0.08))
                            .frame(width: 0.5)
                            .allowsHitTesting(false)
                    }
                    .shadow(color: .black.opacity(0.42), radius: 28, x: 10)
                    .padding(.top, 54)
                    .padding(.bottom, isPhone ? 126 : 74)
                    .transition(.move(edge: .leading))
            }
        }
    }

    private var loadingOverlay: some View {
        ZStack {
            Color(red: 0.035, green: 0.045, blue: 0.06).opacity(0.92)
                .ignoresSafeArea()

            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Loading")
                        .font(.system(size: 13, weight: .semibold))
                    Spacer()
                    Text("\(Int(model.loadProgress * 100))%")
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundStyle(.secondary)
                }

                ProgressView(value: model.loadProgress)
                    .tint(.accentColor)

                Text(model.loadStatus)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)

                HStack {
                    Spacer()
                    Button("Cancel") {
                        model.cancelLoading()
                    }
                    .font(.system(size: 12, weight: .semibold))
                    .buttonStyle(.bordered)
                    .tint(.accentColor)
                }
            }
            .padding(18)
            .frame(maxWidth: 300)
            .background(
                Color(red: 0.09, green: 0.11, blue: 0.14).opacity(0.97),
                in: RoundedRectangle(cornerRadius: 20, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(.white.opacity(0.1), lineWidth: 0.5)
            )
            .shadow(color: .black.opacity(0.45), radius: 24, y: 12)
        }
    }

    private var topBar: some View {
        HStack(spacing: 8) {
            if isPhone {
                topPrimaryActions
                    .frame(maxWidth: .infinity)
            } else {
                topSecondaryActions
                Spacer(minLength: 4)
                topPrimaryActions
            }
        }
    }

    private var topPrimaryActions: some View {
        topActionGroup {
            topActionButton(.system("square.3.layers.3d"), title: "Tree") {
                toggleTree()
            }
            topActionDivider
            topActionButton(
                .system("ruler"),
                title: model.isMeasuring ? "Cancel Measuring" : "Measure",
                accessibilityLabel: model.isMeasuring ? "Stop Measuring" : "Measure",
                active: model.isMeasuring
            ) {
                model.toggleMeasure()
            }
            topActionDivider
            topActionButton(.system("camera"), title: "Screenshot") {
                model.captureScreenshot()
            }
            topActionDivider
            topActionButton(
                .asset("SectionCutIcon"),
                title: "Section",
                active: model.isSectionEnabled
            ) {
                withAnimation(.easeInOut(duration: 0.22)) {
                    model.toggleSection()
                    if model.isSectionEnabled {
                        isExplodeControlVisible = false
                    }
                }
            }
        }
    }

    private var topSecondaryActions: some View {
        topActionGroup {
            topActionButton(.system("folder"), title: "Open") {
                showImporter = true
            }
            topActionDivider
            topActionButton(.system("square.and.arrow.up"), title: "Export") {
                model.isHistoryPresented = true
            }
            topActionDivider
            topActionButton(
                .system("arrow.up.and.down.and.arrow.left.and.right"),
                title: "Explode",
                active: isExplodeControlVisible
            ) {
                toggleExplodeControl()
            }
            topActionDivider
            topActionButton(.system("viewfinder"), title: "Fit") {
                model.frameAll()
            }
            topActionDivider
            topActionButton(.system("info.circle"), title: "About") {
                isAboutPresented = true
            }
        }
    }

    private func topActionGroup<Content: View>(
        @ViewBuilder content: () -> Content
    ) -> some View {
        HStack(spacing: 0) {
            content()
        }
        .padding(4)
        .background {
            ZStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .opacity(0.42)
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color.black.opacity(0.06))
            }
        }
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(.white.opacity(0.11), lineWidth: 0.5)
        )
        .shadow(color: .black.opacity(0.26), radius: 18, y: 7)
    }

    private var topActionDivider: some View {
        Rectangle()
            .fill(.white.opacity(0.1))
            .frame(width: 0.5, height: 27)
            .padding(.horizontal, 2)
            .accessibilityHidden(true)
    }

    private func topActionButton(
        _ icon: TopActionIcon,
        title: LocalizedStringKey,
        accessibilityLabel: LocalizedStringKey? = nil,
        active: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 3) {
                topActionIcon(icon)
                Text(title)
                    .font(.system(size: 9, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
            }
            .foregroundStyle(active ? Color.black.opacity(0.9) : Color.primary.opacity(0.94))
            .frame(minWidth: isPhone ? 0 : 58, maxWidth: isPhone ? .infinity : 58, minHeight: 46)
            .background(
                active ? Color.accentColor.opacity(0.86) : Color.clear,
                in: RoundedRectangle(cornerRadius: 13, style: .continuous)
            )
            .contentShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(accessibilityLabel ?? title))
    }

    private var bottomArea: some View {
        VStack(spacing: 10) {
            if model.isDemo && !model.isLoading {
                sampleIntro
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            if model.isMeasuring {
                measurementControls
            }

            if model.isSectionEnabled {
                sectionOffsetControl
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            if isExplodeControlVisible {
                explodeControl
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            if isPhone {
                compactToolbar
            }
        }
    }

    private var sampleIntro: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Sample assembly")
                    .font(.system(size: 13, weight: .semibold))
                Text("Open the bundled STEP model to try exact measurement.")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 8)

            Button("Open Sample") {
                model.openBundledSample()
            }
            .font(.system(size: 12, weight: .semibold))
            .buttonStyle(.borderedProminent)
            .tint(.accentColor)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(.ultraThinMaterial)
                .opacity(0.42)
        }
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(.white.opacity(0.11), lineWidth: 0.5)
        )
    }

    private var measureModePicker: some View {
        HStack(spacing: 4) {
            ForEach(MeasurementMode.allCases) { mode in
                let active = model.measurementMode == mode
                Button {
                    model.setMeasurementMode(mode)
                } label: {
                    Text(mode.title)
                        .font(.system(size: 11, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .foregroundStyle(active ? Color.black.opacity(0.9) : Color.primary.opacity(0.9))
                        .background(
                            active ? Color.accentColor.opacity(0.74) : Color.clear,
                            in: Capsule()
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(mode.title))
            }

            Rectangle()
                .fill(.white.opacity(0.12))
                .frame(width: 0.5, height: 24)
                .padding(.horizontal, 2)

            Button {
                isSaveButtonActive = true
                measurementName = model.suggestedMeasurementName
                isNamingMeasurement = true
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "square.and.arrow.down")
                        .font(.system(size: 10, weight: .bold))
                    Text("Save")
                        .font(.system(size: 11, weight: .bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                }
                .lineLimit(1)
                .foregroundStyle(
                    isSaveButtonActive
                        ? Color.black.opacity(0.9)
                        : Color.primary.opacity(model.measurement == nil ? 0.5 : 0.9)
                )
                .padding(.horizontal, 10)
                .frame(height: 30)
                .background(
                    isSaveButtonActive
                        ? Color.accentColor.opacity(0.84)
                        : Color.white.opacity(0.08),
                    in: Capsule()
                )
                .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .disabled(model.measurement == nil)
            .accessibilityLabel(Text("Save Measurement"))
            .layoutPriority(2)
        }
        .padding(3)
        .frame(maxWidth: isPhone ? 350 : 520)
        .background {
            ZStack {
                Capsule()
                    .fill(.ultraThinMaterial)
                    .opacity(0.52)
                Capsule()
                    .fill(Color.black.opacity(0.08))
            }
        }
        .overlay(Capsule().stroke(.white.opacity(0.09), lineWidth: 0.5))
    }

    private var measurementControls: some View {
        measureModePicker
            .offset(y: isPhone ? 7 : 10)
    }

    private var measurementHistorySidebar: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button {
                withAnimation(.easeInOut(duration: 0.18)) {
                    isMeasurementHistoryExpanded.toggle()
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "list.number")
                        .font(.system(size: 11, weight: .semibold))
                    Text("Measurement History")
                        .font(.system(size: 12, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                        .layoutPriority(1)
                    Image(systemName: isMeasurementHistoryExpanded ? "arrowtriangle.up.fill" : "arrowtriangle.down.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Color.primary.opacity(0.9))
                        .frame(width: 40, height: 40)
                        .background(Color.white.opacity(0.08), in: Circle())
                        .overlay(
                            Circle()
                                .stroke(Color.white.opacity(0.24), lineWidth: 1)
                        )
                        .contentShape(Circle())
                    Spacer(minLength: 0)
                    Text("\(model.measurementHistory.count)")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 2)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(isMeasurementHistoryExpanded ? "Collapse Measurement History" : "Expand Measurement History"))

            if isMeasurementHistoryExpanded {
                if model.measurementHistory.isEmpty {
                    Text("Saved measurements appear here")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.vertical, 4)
                } else {
                    ScrollView(.vertical, showsIndicators: false) {
                        LazyVStack(alignment: .leading, spacing: 8) {
                            ForEach(model.measurementHistory) { record in
                                measurementHistoryRow(record)
                            }
                        }
                    }
                    .frame(maxHeight: isPhone ? 270 : 360)
                }
            }
        }
        .padding(.vertical, 2)
        .frame(width: isPhone ? 214 : 230, alignment: .leading)
        .background(Color.clear)
        .shadow(color: .black.opacity(0.8), radius: 2, y: 1)
        .padding(.leading, isPhone ? 8 : 14)
        .padding(.top, isPhone ? 62 : 76)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .transition(.opacity.combined(with: .move(edge: .leading)))
    }

    private func measurementHistoryRow(_ record: MeasurementRecord) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(record.title)
                .font(.system(size: 10, weight: .semibold))
                .lineLimit(2)
            Text(record.primaryText)
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(Color.accentColor)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 2)
        .background(Color.clear)
    }

    private var snapModeControls: some View {
        VStack(spacing: 8) {
            Image(systemName: "scope")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.secondary)
                .accessibilityLabel(Text("Snap"))

            ForEach(SnapMode.allCases) { mode in
                let active = model.snapMode == mode
                Button {
                    model.setSnapMode(mode)
                } label: {
                    Text(mode.title)
                        .font(.system(size: 9, weight: .bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(width: 48, height: 36)
                        .foregroundStyle(active ? Color.black.opacity(0.9) : Color.primary.opacity(0.92))
                        .background(
                            active ? Color.accentColor.opacity(0.72) : Color.white.opacity(0.022),
                            in: Capsule()
                        )
                        .overlay(Capsule().stroke(.white.opacity(active ? 0.16 : 0.055), lineWidth: 0.5))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("Snap: \(mode.title)"))
            }
        }
    }

    private var rightOverlayControls: some View {
        VStack(spacing: 18) {
            if model.isSectionEnabled {
                sectionAxisControls
            }
            if let selected = model.selectedNode,
               !model.isMeasuring,
               model.measurement == nil,
               model.edgeInfo == nil,
               model.faceInfo == nil {
                selectedPartActions(selected)
            }
            if model.isMeasuring
                && (model.measurementMode == .distance || model.measurementMode == .angle) {
                snapModeControls
            }
        }
        .padding(
            .top,
            model.isMeasuring
                && (model.measurementMode == .distance || model.measurementMode == .angle)
                ? (isPhone ? 88 : 92)
                : 0
        )
        .padding(.trailing, isPhone ? 6 : 12)
        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity,
            alignment: model.isMeasuring
                && (model.measurementMode == .distance || model.measurementMode == .angle)
                ? .topTrailing
                : .trailing
        )
        .transition(.opacity.combined(with: .move(edge: .trailing)))
    }

    private var sectionAxisControls: some View {
        VStack(spacing: 14) {
            ForEach(SectionAxis.allCases) { axis in
                let active = model.sectionAxis == axis
                Button {
                    model.setSectionAxis(axis)
                } label: {
                    Text(axis.title)
                        .font(.system(size: 13, weight: .bold))
                        .frame(width: 40, height: 40)
                        .foregroundStyle(active ? Color.black.opacity(0.9) : Color.primary.opacity(0.92))
                        .background(
                            active ? Color.accentColor.opacity(0.86) : Color.white.opacity(0.07),
                            in: Circle()
                        )
                        .overlay(Circle().stroke(.white.opacity(active ? 0.2 : 0.12), lineWidth: 0.5))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(axis.title))
            }
        }
    }

    private var sectionOffsetControl: some View {
        HStack(spacing: 10) {
            Image("SectionCutIcon")
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .frame(width: 18, height: 18)
                .foregroundStyle(.primary.opacity(0.9))

            UniformTrackSlider(
                value: Binding(
                    get: { model.sectionOffset },
                    set: { model.setSectionOffset($0, rebuildCaps: false) }
                ),
                onCommit: { model.setSectionOffset($0) }
            )

            Text("\(Int(model.sectionOffset * 100))%")
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundStyle(.secondary)
                .frame(width: 36, alignment: .trailing)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background {
            Capsule()
                .fill(.ultraThinMaterial)
                .opacity(0.32)
        }
        .overlay(Capsule().stroke(.white.opacity(0.1), lineWidth: 0.5))
    }

    private func selectedPartActions(_ node: AssemblyNode) -> some View {
        let hidden = model.isHidden(node)
        let ghosted = model.isGhosted(node)
        let isolated = model.isIsolated(node)
        return VStack(spacing: 10) {
            partActionButton(
                icon: hidden ? "eye" : "eye.slash",
                title: hidden ? "Show" : "Hide"
            ) {
                model.toggleVisibility(node)
            }
            partActionButton(
                icon: ghosted ? "circle" : "circle.lefthalf.filled",
                title: ghosted ? "Restore" : "Ghost"
            ) {
                model.toggleGhost(node)
            }
            partActionButton(
                icon: "scope",
                title: isolated ? "Show All" : "Isolate",
                active: isolated
            ) {
                model.select(node)
                model.isolateSelection()
            }
        }
        .transition(.opacity.combined(with: .move(edge: .trailing)))
    }

    private func partActionButton(
        icon: String,
        title: LocalizedStringKey,
        active: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(active ? Color.accentColor : Color.primary.opacity(0.94))
                .frame(width: 40, height: 40)
                .contentShape(Rectangle())
                .shadow(color: .black.opacity(0.55), radius: 2, y: 1)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(title))
    }

    private var explodeControl: some View {
        HStack(spacing: 10) {
            Button {
                toggleExplodeControl()
            } label: {
                Image(systemName: "square.3.layers.3d")
                    .font(.system(size: 15, weight: .semibold))
                    .frame(width: 32, height: 32)
                    .background(.white.opacity(0.08), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Explode"))

            Slider(
                value: Binding(
                    get: { model.explode },
                    set: { model.setExplode($0) }
                ),
                in: 0...1
            )
            .tint(.accentColor)
            .accessibilityLabel(Text("Explode"))

            Text("\(Int(model.explode * 100))%")
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundStyle(.secondary)
                .frame(width: 36, alignment: .trailing)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background {
            Capsule()
                .fill(.ultraThinMaterial)
                .opacity(0.32)
        }
        .overlay(Capsule().stroke(.white.opacity(0.1), lineWidth: 0.5))
    }

    private var compactToolbar: some View {
        HStack(spacing: 0) {
            toolbarButton("folder", title: "Open") {
                showImporter = true
            }
            toolbarButton("square.and.arrow.up", title: "Export") {
                model.isHistoryPresented = true
            }
            toolbarButton(
                "arrow.up.and.down.and.arrow.left.and.right",
                title: "Explode",
                active: isExplodeControlVisible
            ) {
                toggleExplodeControl()
            }
            toolbarButton("viewfinder", title: "Fit") {
                model.frameAll()
            }
            toolbarButton("info.circle", title: "About") {
                isAboutPresented = true
            }
        }
        .padding(.vertical, 8)
        .background {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(.ultraThinMaterial)
                .opacity(0.2)
        }
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(.white.opacity(0.1), lineWidth: 0.5)
        )
        .offset(y: isPhone ? 18 : 0)
    }

    private func toolbarButton(
        _ systemName: String,
        title: LocalizedStringKey,
        active: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: systemName)
                    .font(.system(size: 17, weight: .medium))
                Text(title)
                    .font(.system(size: 10, weight: .medium))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 4)
            .foregroundStyle(active ? Color.black.opacity(0.9) : Color.primary)
            .background(
                active ? Color.accentColor.opacity(0.82) : Color.clear,
                in: RoundedRectangle(cornerRadius: 13, style: .continuous)
            )
        }
        .buttonStyle(.plain)
    }

    private func toggleExplodeControl() {
        let enabling = !isExplodeControlVisible
        if enabling && model.isSectionEnabled {
            model.setSectionEnabled(false)
        }
        withAnimation(.easeInOut(duration: 0.22)) {
            isExplodeControlVisible.toggle()
        }
        model.animateExplode(isExplodeControlVisible ? 1 : 0)
    }

    @ViewBuilder
    private func topActionIcon(_ icon: TopActionIcon) -> some View {
        switch icon {
        case let .system(systemName):
            Image(systemName: systemName)
                .font(.system(size: 15, weight: .semibold))
        case let .asset(assetName):
            Image(assetName)
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .frame(width: 18, height: 18)
        }
    }
}

private struct UniformTrackSlider: View {
    @Binding var value: Double
    let onCommit: (Double) -> Void

    var body: some View {
        GeometryReader { proxy in
            let thumbSize: CGFloat = 22
            let usableWidth = max(proxy.size.width - thumbSize, 1)
            let clamped = min(max(value, 0), 1)
            let thumbX = thumbSize / 2 + usableWidth * clamped

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(.white.opacity(0.17))
                    .frame(height: 4)
                    .padding(.horizontal, thumbSize / 2)

                Circle()
                    .fill(.white)
                    .frame(width: thumbSize, height: thumbSize)
                    .shadow(color: .black.opacity(0.35), radius: 3, y: 1)
                    .position(x: thumbX, y: proxy.size.height / 2)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { gesture in
                        let raw = (gesture.location.x - thumbSize / 2) / usableWidth
                        value = min(max(Double(raw), 0), 1)
                    }
                    .onEnded { gesture in
                        let raw = (gesture.location.x - thumbSize / 2) / usableWidth
                        let finalValue = min(max(Double(raw), 0), 1)
                        value = finalValue
                        onCommit(finalValue)
                    }
            )
        }
        .frame(height: 28)
        .accessibilityElement()
        .accessibilityLabel(Text("Offset"))
        .accessibilityValue("\(Int(value * 100))%")
        .accessibilityAdjustableAction { direction in
            let nextValue: Double
            switch direction {
            case .increment:
                nextValue = min(value + 0.01, 1)
            case .decrement:
                nextValue = max(value - 0.01, 0)
            @unknown default:
                return
            }
            value = nextValue
            onCommit(nextValue)
        }
    }
}

#Preview {
    ViewportView(model: AppModel())
        .preferredColorScheme(.dark)
}
