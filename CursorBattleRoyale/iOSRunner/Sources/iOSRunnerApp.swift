#if canImport(SwiftUI) && canImport(UIKit)
import SwiftUI

@main
struct TrashBattleRoyaleIOSRunnerApp: App {
    var body: some Scene {
        WindowGroup {
            CursorBattleRoyaleIOSRoot()
        }
    }
}
#endif
