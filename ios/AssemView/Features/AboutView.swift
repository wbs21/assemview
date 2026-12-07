import SwiftUI

struct AboutView: View {
    @Environment(\.dismiss) private var dismiss

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
    }

    private var build: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 14) {
                        Image(systemName: "cube.transparent")
                            .font(.system(size: 34, weight: .medium))
                            .foregroundStyle(Color.accentColor)
                            .frame(width: 54, height: 54)
                            .background(Color.accentColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))

                        VStack(alignment: .leading, spacing: 4) {
                            Text("AssemView")
                                .font(.system(size: 20, weight: .bold))
                            Text(L10n.format("Version %@ (%@)", version, build))
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 6)
                }

                Section("Privacy") {
                    NavigationLink("Privacy Policy") {
                        LicenseDocumentView(
                            title: L10n.text("Privacy Policy"),
                            resource: "PRIVACY"
                        )
                    }
                }

                Section("Open Source Licenses") {
                    NavigationLink("Third-Party Notices") {
                        LicenseDocumentView(
                            title: L10n.text("Third-Party Notices"),
                            resource: "OPEN-SOURCE-NOTICES"
                        )
                    }
                    NavigationLink("Application License (GPL-3.0-only)") {
                        LicenseDocumentView(
                            title: L10n.text("Application License (GPL-3.0-only)"),
                            resource: "ASSEMVIEW-LICENSE"
                        )
                    }
                    NavigationLink("OCCT License (LGPL-2.1)") {
                        LicenseDocumentView(
                            title: L10n.text("OCCT License (LGPL-2.1)"),
                            resource: "OCCT-LGPL-2.1"
                        )
                    }
                    NavigationLink("OCCT LGPL Exception") {
                        LicenseDocumentView(
                            title: L10n.text("OCCT LGPL Exception"),
                            resource: "OCCT-LGPL-EXCEPTION"
                        )
                    }
                    NavigationLink("Three.js License") {
                        LicenseDocumentView(
                            title: L10n.text("Three.js License"),
                            resource: "THREE-LICENSE"
                        )
                    }
                }

                Section("Source Projects") {
                    Link("AssemView Source Code", destination: URL(string: "https://github.com/wbs21/assemview")!)
                    Link("GPL Corresponding Source", destination: URL(string: "https://github.com/wbs21/assemview/blob/main/GPL-SOURCE-OFFER.md")!)
                    Link("Contributor License Agreement", destination: URL(string: "https://github.com/wbs21/assemview/blob/main/CLA.md")!)
                    Link("Open CASCADE Technology", destination: URL(string: "https://dev.opencascade.org/")!)
                    Link("Three.js", destination: URL(string: "https://threejs.org/")!)
                }
            }
            .navigationTitle("About")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

private struct LicenseDocumentView: View {
    let title: String
    let resource: String

    @State private var text = ""
    @State private var loadFailed = false

    var body: some View {
        Group {
            if loadFailed {
                ContentUnavailableView(
                    "License unavailable",
                    systemImage: "doc.badge.exclamationmark",
                    description: Text("The bundled license document could not be loaded.")
                )
            } else {
                ScrollView {
                    Text(text)
                        .font(.system(size: 12, design: .monospaced))
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16)
                }
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .task(id: resource) {
            loadDocument()
        }
    }

    private func loadDocument() {
        guard let url = Bundle.main.url(forResource: resource, withExtension: "txt"),
              let contents = try? String(contentsOf: url, encoding: .utf8),
              !contents.isEmpty else {
            loadFailed = true
            return
        }
        text = contents
        loadFailed = false
    }
}

#Preview {
    AboutView()
}
