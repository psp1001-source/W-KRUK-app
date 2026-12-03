import SwiftUI

@main
struct WKrukBrandsApp: App {
    @State private var store = BrandStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(store)
                .preferredColorScheme(.light)
                .tint(Theme.accent)
        }
    }
}
