import SwiftUI

struct ContentView: View {
    @State private var model = AppModel()

    var body: some View {
        ViewportView(model: model)
            .onOpenURL { url in
                model.open(url: url)
            }
    }
}

#Preview {
    ContentView()
}
