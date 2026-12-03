import SwiftUI

@main
struct WKrukBrandsApp: App {
    @State private var store = BrandStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(store)
                .preferredColorScheme(.dark)
                .tint(Theme.gold)
        }
    }
}
