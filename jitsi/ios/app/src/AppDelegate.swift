import UIKit
import Firebase
import JitsiMeetSDK

@main
class AppDelegate: UIResponder, UIApplicationDelegate {

    var window: UIWindow?
    #if DEBUG
    private var cellularSignalingProxy: LabCellularSignalingProxy?
    private var pendingLaunchOptions: [UIApplication.LaunchOptionsKey: Any] = [:]
    #endif

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        self.window = UIWindow(frame: UIScreen.main.bounds)
        #if DEBUG
        if ProcessInfo.processInfo.environment["MELIORA_CELLULAR_SIGNALING_PROXY"] == "1" {
            pendingLaunchOptions = launchOptions ?? [:]
            let holdingViewController = UIViewController()
            holdingViewController.view.backgroundColor = .white
            self.window?.rootViewController = holdingViewController
            self.window?.makeKeyAndVisible()
            let proxy = LabCellularSignalingProxy()
            cellularSignalingProxy = proxy
            proxy.start { [weak self] ready in
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    if ready {
                        LabCellularSignalingProxy.installReactNativeSessionProvider()
                    } else {
                        NSLog("JitsiNetDiag SIGNAL_PROXY_DISABLED reason=listener_start_failed")
                        self.cellularSignalingProxy = nil
                    }
                    self.finishLaunch(UIApplication.shared, launchOptions: self.pendingLaunchOptions,
                                      preferBosh: ready)
                    self.pendingLaunchOptions = [:]
                }
            }
            return true
        }
        #endif
        finishLaunch(application, launchOptions: launchOptions ?? [:], preferBosh: false)
        return true
    }

    private func finishLaunch(_ application: UIApplication,
                              launchOptions: [UIApplication.LaunchOptionsKey: Any],
                              preferBosh: Bool) {
        let jitsiMeet = JitsiMeet.sharedInstance()

        // jitsiMeet.webRtcLoggingSeverity = .verbose

        jitsiMeet.conferenceActivityType = "org.jitsi.JitsiMeet.ios.conference" // Must match the one defined in Info.plist{}
        jitsiMeet.customUrlScheme = "org.jitsi.meet"
        jitsiMeet.universalLinkDomains = ["meet.jit.si", "alpha.jitsi.net", "beta.meet.jit.si"]

        jitsiMeet.defaultConferenceOptions = JitsiMeetConferenceOptions.fromBuilder { builder in
            // For testing configOverrides a room needs to be set
            // builder.room = "https://meet.jit.si/test0988test"

            builder.setFeatureFlag("welcomepage.enabled", withBoolean: true)
            builder.setFeatureFlag("ios.screensharing.enabled", withBoolean: true)
            builder.setFeatureFlag("ios.recording.enabled", withBoolean: true)
            #if DEBUG
            if preferBosh {
                builder.setConfigOverride("preferBosh", withBoolean: true)
                builder.setFeatureFlag("meliora.cellularSignalingProxy.enabled", withBoolean: true)
            }
            #endif
        }

        jitsiMeet.application(application, didFinishLaunchingWithOptions: launchOptions)

        if self.appContainsRealServiceInfoPlist() {
            print("Enabling Firebase")
            FirebaseApp.configure()
            Crashlytics.crashlytics().setCrashlyticsCollectionEnabled(!jitsiMeet.isCrashReportingDisabled())
        }

        let vc = ViewController()
        self.window?.rootViewController = vc
        jitsiMeet.showSplashScreen()

        self.window?.makeKeyAndVisible()

    }

    func applicationWillTerminate(_ application: UIApplication) {
        print("Application will terminate!")
        if let rootController = self.window?.rootViewController as? ViewController {
            rootController.terminate()
        }
    }

    // MARK: Linking delegate methods

    func application(_ application: UIApplication, continue userActivity: NSUserActivity, restorationHandler: @escaping ([UIUserActivityRestoring]?) -> Void) -> Bool {
        return JitsiMeet.sharedInstance().application(application, continue: userActivity, restorationHandler: restorationHandler)
    }

    func application(_ app: UIApplication, open url: URL, options: [UIApplication.OpenURLOptionsKey: Any] = [:]) -> Bool {
        if url.absoluteString.contains("google/link/?dismiss=1&is_weak_match=1") {
            return false
        }

        return JitsiMeet.sharedInstance().application(app, open: url, options: options)
    }

    func application(_ application: UIApplication, supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        return JitsiMeet.sharedInstance().application(application, supportedInterfaceOrientationsFor: window)
    }
}

// Firebase utilities
extension AppDelegate {
    func appContainsRealServiceInfoPlist() -> Bool {
        return InfoPlistUtil.containsRealServiceInfoPlist(in: Bundle.main)
    }
}
