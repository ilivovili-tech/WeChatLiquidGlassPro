import SwiftUI

@main
struct WeChatLiquidGlassProApp: App {
    var body: some Scene {
        WindowGroup {
            DashboardView()
                .preferredColorScheme(.light)
        }
    }
}
