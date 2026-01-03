import UIKit
import Flutter

@main
@objc class AppDelegate: FlutterAppDelegate {
    // Device token information for push notification service.
    var deviceToken = ""
    var pushTokenData : Data? = nil
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
      // Registering for the Apple push notification service.
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert,.sound,.badge]) { (didAllow, error) in
        UNUserNotificationCenter.current().delegate = self //// Should confirm this delegate in order to handel the receving push messages from APNS.
      }
      UIApplication.shared.registerForRemoteNotifications()

      // Creating the flutter method channel to send the device token from here to flutter codebase.
      let controller : FlutterViewController = window!.rootViewController as! FlutterViewController
      // iOSPushNotification - channel name
      // getiOSPushToken - method name
      let channel = FlutterMethodChannel(name: "iOSPushNotification", binaryMessenger: controller.binaryMessenger)
      channel.setMethodCallHandler({
        [weak self] (call: FlutterMethodCall, result: @escaping FlutterResult) -> Void in
        guard call.method == "getiOSPushToken" else {
          result(FlutterMethodNotImplemented)
          return
        }
        result(self?.getDeviceToken())
      })
        // Handling to unregister for push while doing logout - starts
        let channel2 = FlutterMethodChannel(name: "unregisteriOSPush", binaryMessenger: controller.binaryMessenger)
        channel2.setMethodCallHandler({
          [weak self] (call: FlutterMethodCall, result: @escaping FlutterResult) -> Void in
          guard call.method == "unregisterPush" else {
            result(FlutterMethodNotImplemented)
            return
          }
          result(self?.unregisterPush())
        })
        
        let channel3 = FlutterMethodChannel(name: "registeriOSPush", binaryMessenger: controller.binaryMessenger)
        channel3.setMethodCallHandler({
          [weak self] (call: FlutterMethodCall, result: @escaping FlutterResult) -> Void in
          guard call.method == "registerPush" else {
            result(FlutterMethodNotImplemented)
            return
          }
          result(self?.registerPush())
        })
      
      DispatchQueue.main.asyncAfter(deadline: .now() + .seconds(1)) {
          if let remoteNotif = launchOptions?[.remoteNotification] as? [AnyHashable: Any] {
              NSLog("------Push Launch")
              // Convert payload to JSON string (just like didReceive)
              let jsonString: String
              if let jsonData = try? JSONSerialization.data(withJSONObject: remoteNotif, options: .prettyPrinted),
                 let json = String(data: jsonData, encoding: .utf8) {
                  jsonString = json
                  print("Remote Notification Content: \(jsonString)")
              } else {
                  jsonString = remoteNotif.description
                  print("Remote Notification Content (fallback): \(jsonString)")
              }

              // Pass payload down to Flutter
              self.invokePushHandler(source: "PUSH", pushdata: jsonString)
          } else {
              NSLog("------Normal launch")
          }
      }


        NotificationCenter.default.addObserver(self,
           selector: #selector(appWillEnterForeground),
           name: UIApplication.willEnterForegroundNotification,
           object: nil)
      
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
    
    @objc func appWillEnterForeground() {
        let controller : FlutterViewController = window!.rootViewController as! FlutterViewController
        let deeplinkChannel = FlutterMethodChannel(name: "iOSDeepLinkChannel",
                               binaryMessenger: controller.binaryMessenger)
        // need to call the dart deeplinking function.
      }

    

    //Method to get the device token for Apple push mesaage service
    override func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data)
    {
        self.pushTokenData = deviceToken;
        self.deviceToken = deviceToken.reduce("", {$0 + String(format: "%02X", $1)})
    }

    override func application(_ application: UIApplication, didReceiveRemoteNotification userInfo: [AnyHashable : Any], fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void) {
        completionHandler(UIBackgroundFetchResult.newData)
    }

    // Received notification when the app is in foreground state.
    override func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void)
    {
        completionHandler(.alert)
    }

    // Triggered when user tapped the notification from notification center.
    @available(iOS 10.0, *)
    override func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let userInfo = response.notification.request.content.userInfo
        print(userInfo)

        // Attempt to serialize userInfo to JSON string
        let jsonString: String
        if let jsonData = try? JSONSerialization.data(withJSONObject: userInfo, options: .prettyPrinted),
           let json = String(data: jsonData, encoding: .utf8) {
            jsonString = json
            print("Notification Content: \(jsonString)")
        } else {
            jsonString = userInfo.description
            print("Notification Content: \(jsonString)")
        }

        // Handle notification based on its identifier
        if response.notification.request.identifier != "999" {
            invokePushHandler(source: "PUSH", pushdata: jsonString)
        } else {
            invokePushHandler(source: "GEOFENCE")
        }

        // Notify the system that the handling is complete
        completionHandler()
    }

    func invokePushHandler(source: String?, pushdata: String = "") {
        guard let controller = window?.rootViewController as? FlutterViewController else {
            print("RootViewController is not a FlutterViewController")
            return
        }

        let pushMessageChannel = FlutterMethodChannel(
            name: "HandelPushMessage",
            binaryMessenger: controller.binaryMessenger
        )

        // Invoke method channel based on the source
        if source == "PUSH" {
            pushMessageChannel.invokeMethod("pushMessageHandler", arguments: pushdata)
        } else {
            pushMessageChannel.invokeMethod("pushMessageHandler", arguments: "GEOFENCE")
        }
    }

    // To send device token to flutter
    private func getDeviceToken() -> String {
        return self.deviceToken
    }
    
    // Unregister/register for push notification - starts
    private func unregisterPush() -> String {
        UIApplication.shared.unregisterForRemoteNotifications()
        return "unregisterPush"
    }
    
    private func registerPush() -> String {
        UNUserNotificationCenter.current().delegate = self
        UIApplication.shared.registerForRemoteNotifications()
        return "registerPush"
    }

  // Handle universal links
  override func application(
    _ application: UIApplication,
    continue userActivity: NSUserActivity,
    restorationHandler: @escaping ([UIUserActivityRestoring]?) -> Void
  ) -> Bool {
    if userActivity.activityType == NSUserActivityTypeBrowsingWeb,
       let url = userActivity.webpageURL {
      // 🔥 Pass URL to Flutter via method channel or plugin
      print("Received universal link: \(url)")
    }
    return true
  }
}


