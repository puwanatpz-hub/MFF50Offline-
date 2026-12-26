import SwiftUI

@main
struct MFF50App: App {
    @StateObject private var store = GameStore()
    
    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environmentObject(store)
                .preferredColorScheme(.dark)
        }
    }
}
