import SwiftUI
import UIKit

struct ContentView: View {
    @State private var model = AppModel()
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private var isPad: Bool {
        UIDevice.current.userInterfaceIdiom == .pad && horizontalSizeClass == .regular
    }

    var body: some View {
        Group {
            if isPad {
                HStack(spacing: 0) {
                    TreePanel(model: model)
                        .frame(width: 300)
                    Divider()
                    ViewportView(model: model)
                }
            } else {
                ViewportView(model: model)
            }
        }
    }
}

#Preview {
    ContentView()
}
