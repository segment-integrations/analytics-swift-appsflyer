//
//  BasicExampleApp.swift
//  BasicExample
//
//  Created by Brandon Sneed on 2/23/22.
//

import AppsFlyerLib
import AppTrackingTransparency
import Combine
import Segment
import SegmentAppsFlyer
import SwiftUI
import UIKit

// Set these in the Xcode scheme: Edit Scheme > Run > Arguments > Environment Variables.
private let appsFlyerDevKey = ProcessInfo.processInfo.environment["AF_DEV_KEY"] ?? ""
private let appleAppId = ProcessInfo.processInfo.environment["APPLE_APP_ID"] ?? ""
private let segmentWriteKey = ProcessInfo.processInfo.environment["SEGMENT_WRITE_KEY"] ?? ""

@main
struct BasicExampleApp: App {
    // AppDelegate owns the host-side AppsFlyer setup and the Segment analytics instance.
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        WindowGroup {
            ContentView()
                .onOpenURL { url in
                    appDelegate.handleOpenURL(url)
                }
                .onContinueUserActivity(NSUserActivityTypeBrowsingWeb) { userActivity in
                    appDelegate.handleUserActivity(userActivity)
                }
        }
    }
}

private func prettyJSON(_ object: Any) -> String {
    if JSONSerialization.isValidJSONObject(object),
       let data = try? JSONSerialization.data(withJSONObject: object, options: [.prettyPrinted, .sortedKeys]),
       let text = String(data: data, encoding: .utf8) {
        return text
    }
    return String(describing: object)
}

/// Installed by `BasicExampleApp` through `@UIApplicationDelegateAdaptor`.
/// SwiftUI wraps the delegate, so `UIApplication.shared.delegate` is not this class. Use `AppDelegate.shared`.
final class AppDelegate: UIResponder, UIApplicationDelegate {
    private(set) static weak var shared: AppDelegate?

    private(set) var analytics: Analytics?

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        AppDelegate.shared = self

        // The unit tests use this app as their host. They drive the destination directly, so skip the live SDK setup.
        guard ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil else { return true }

        guard !appsFlyerDevKey.isEmpty, !appleAppId.isEmpty, !segmentWriteKey.isEmpty else {
            print("BasicExample: keys missing. Set AF_DEV_KEY, APPLE_APP_ID, and SEGMENT_WRITE_KEY in the Xcode scheme environment variables, then rebuild.")
            return true
        }

        // The host app owns AppsFlyer: initialize, set delegates, and start it. The destination only bridges events.
        let af = AppsFlyerLib.shared()
        af.isDebug = true
        af.initialize(devKey: appsFlyerDevKey, appId: appleAppId)
        af.handleLaunchOptions(launchOptions)
        af.delegate = self
        af.deepLinkDelegate = self

        let analytics = Analytics(
            configuration: Configuration(writeKey: segmentWriteKey).trackApplicationLifecycleEvents(true)
        )
        analytics.add(plugin: AppsFlyerDestination())
        self.analytics = analytics

        // AF 7: ATT + all-true consent once before start (no privacy UI).
        af.registerSessionReadyListener {
            SampleModel.shared.preparePrivacyThen {
                af.start()
            }
        }

        return true
    }

    /// Called from `.onOpenURL`, because SwiftUI scenes don't call `application(_:open:options:)`.
    func handleOpenURL(_ url: URL) {
        AppsFlyerLib.shared().handleOpen(url, options: [:])
    }

    /// Called from `.onContinueUserActivity` for universal links.
    func handleUserActivity(_ userActivity: NSUserActivity) {
        AppsFlyerLib.shared().continue(userActivity, restorationHandler: nil)
    }
}

extension AppDelegate: AppsFlyerLibDelegate {
    func onConversionDataSuccess(_ conversionInfo: [AnyHashable: Any]) {
        DispatchQueue.main.async {
            SampleModel.shared.applyConversionData(conversionInfo)
        }
    }

    func onConversionDataFail(_ error: Error) {
        DispatchQueue.main.async {
            SampleModel.shared.applyConversionData(["error": error.localizedDescription])
        }
    }
}

extension AppDelegate: AppsFlyerDeepLinkDelegate {
    func didResolveDeepLink(_ result: DeepLinkResult) {
        let status: String
        switch result.status {
        case .notFound: status = "NOT_FOUND"
        case .found: status = "FOUND"
        case .failure: status = "ERROR"
        @unknown default: status = "UNKNOWN"
        }
        var thin: [String: Any] = ["status": status]
        if let value = result.deepLink?.deeplinkValue { thin["deeplinkValue"] = value }
        if let clickEvent = result.deepLink?.clickEvent { thin["clickEvent"] = clickEvent }
        let summary = prettyJSON(thin)

        let shouldPresentSheet = result.status == .found && result.deepLink != nil
        DispatchQueue.main.async {
            SampleModel.shared.deeplinkText = summary.isEmpty ? "No deeplink yet" : summary
            if shouldPresentSheet, !summary.isEmpty { SampleModel.shared.deeplinkSheetText = summary }
        }
    }
}

final class SampleModel: ObservableObject {
    static let shared = SampleModel()

    @Published var conversionText = "Waiting for conversion data…"
    @Published var deeplinkText = "No deeplink yet"
    @Published var deeplinkSheetText: String?

    var analytics: Analytics? { AppDelegate.shared?.analytics }

    func applyConversionData(_ info: [AnyHashable: Any]) {
        conversionText = prettyJSON(Dictionary(info.map { ("\($0.key)", $0.value) }, uniquingKeysWith: { _, latest in latest }))
    }

    /// ATT (device only) + all-true consent, then invoke completion (before `start()`).
    func preparePrivacyThen(_ completion: @escaping () -> Void) {
        let finish = {
            let consent = AppsFlyerConsent(
                isUserSubjectToGDPR: true as NSNumber,
                hasConsentForDataUsage: true as NSNumber,
                hasConsentForAdsPersonalization: true as NSNumber,
                hasConsentForAdStorage: true as NSNumber
            )
            AppsFlyerLib.shared().setConsentData(consent)
            completion()
        }

        // Simulator has no dismissible ATT prompt in headless E2E; skip the dialog there.
        #if targetEnvironment(simulator)
        finish()
        #else
        DispatchQueue.main.async {
            if ATTrackingManager.trackingAuthorizationStatus == .notDetermined {
                ATTrackingManager.requestTrackingAuthorization { _ in
                    DispatchQueue.main.async(execute: finish)
                }
            } else {
                finish()
            }
        }
        #endif
    }
}
