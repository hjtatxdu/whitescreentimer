import SwiftUI
import UIKit

final class AppDelegate: NSObject, UIApplicationDelegate {

    func applicationWillTerminate(_ application: UIApplication) {
        // 兜底：应用被系统或用户正常终止时，立即把亮度还原
        BrightnessController.shared.dimNow()
    }

    /// 由 OrientationManager 控制：滚动字幕可选横屏，其它模式固定竖屏
    func application(
        _ application: UIApplication,
        supportedInterfaceOrientationsFor window: UIWindow?
    ) -> UIInterfaceOrientationMask {
        OrientationManager.shared.mask
    }
}

@main
struct WhiteScreenTimerApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var store = SettingsStore.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .preferredColorScheme(.light)
        }
    }
}