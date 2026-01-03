import 'dart:convert';
import 'dart:math';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:raks/utils/preference_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';
String? url = "https://rakscbse.connectedschool.app/";
class MessagingService {
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;


  final localNotifications =  FlutterLocalNotificationsPlugin();

  AndroidNotificationChannel _androidChannel = AndroidNotificationChannel(
    'android_foreground_push_channel',
    'ForegroundNotification',
    description:
    'This channel is responsible to trigger local notification based on the receiving push message',
    importance: Importance.max,
    enableLights: true,
    enableVibration: true,
    playSound: true,
    showBadge: true,
  );

  int getNotificationId() {
    return Random().nextInt(100);
  }


  Future initLocalNotifications() async {
    const iOS = DarwinInitializationSettings();
    const android = AndroidInitializationSettings('ic_notification');
    const settings = InitializationSettings(android: android ,iOS: iOS);

    await localNotifications.initialize(
      settings,
      onDidReceiveNotificationResponse: handleClick,
      onDidReceiveBackgroundNotificationResponse: handleClick,
    );

    final platform = localNotifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await platform?.createNotificationChannel(_androidChannel);
  }

  static Future<void> handleClick(NotificationResponse? response) async {
    if (response!.payload!.isNotEmpty) {
      print("object ${response.payload.toString()}");
      if (WebViewBridge.controller != null) {
        await WebViewBridge.controller!.loadUrl(
          urlRequest: URLRequest(url: WebUri("${url.toString()}${response.payload!}")),
        );
      }
    }
  }

  Future<void> init() async {
    _fcm.requestPermission();
    await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(alert: true, badge: true, sound: true);
    FirebaseMessaging.instance.setAutoInitEnabled(true);
    FirebaseMessaging.instance.onTokenRefresh
        .listen((fcmToken) async {
      print("-------Android FCM Token------${fcmToken}------");
      SharedPreferenceUtils.setString("fcmToken", fcmToken);
    })
        .onError((err) {
      FirebaseMessaging.instance.getToken().then((value) {
        SharedPreferenceUtils.setString("fcmToken", value!);
      });
    });
    FirebaseMessaging.instance.getToken().then((value) {
      SharedPreferenceUtils.setString("fcmToken", value!);
    });

    FirebaseMessaging.onMessage.listen((RemoteMessage? message) {
      initLocalNotifications();
      print("onMessage: $message");
      int messageID = getNotificationId();
      if (message!.notification != null) {
        localNotifications.show(
            messageID, message.notification!.title, message.notification!.body,
            NotificationDetails(android: AndroidNotificationDetails(
                _androidChannel.id, _androidChannel.name,
                channelDescription: _androidChannel.description,
                icon: 'ic_notification')),
            payload: message.data["path"]);
      }
    });

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message)  {
      print("onMessageOpenedApp: $message");
     // if (message.data.isNotEmpty) {
        print("object ${message.data["path"].toString()}");
        if (WebViewBridge.controller != null) {
          WebViewBridge.controller!.loadUrl(
            urlRequest: URLRequest(url: WebUri("${url.toString()}${message.data["path"]!}")),
          );
        }
      //}
    });
  }
}

class APNSManager {
  // Method channel to receive the push message from APNS
  static MethodChannel _channel = const MethodChannel("HandelPushMessage");
  static MethodChannel _iosPushChannel = const MethodChannel("unregisteriOSPush");
  static MethodChannel _iosregisterPushChannel = const MethodChannel("registeriOSPush");
  /*-----
  initAPNSHandler - is called in the main function in order to construct the channel between native ios and flutter
  pushMessageHandler - is the method name declared in the Appdelegate.swift.
   ------*/
  initAPNSHandler()  {
    _channel.setMethodCallHandler((call) async {
      final String raw = call.arguments;
      final Map<String, dynamic> data = jsonDecode(raw);
      final String? path = data["path"];
      if (path!.isNotEmpty) {
        print("object ${path.toString()}");
        if (WebViewBridge.controller != null) {
          await WebViewBridge.controller!.loadUrl(
            urlRequest: URLRequest(url: WebUri("${url.toString()}${path}")),
          );
        }
      }
    }
    );
  }

  Future<void> getiOSPushToken()  async {
    const MethodChannel _channel = MethodChannel("iOSPushNotification");
    final result = await _channel.invokeMethod('getiOSPushToken');
    //await Session().setiOSAccountCode(result);
    //SharedPreferenceUtils.setString("fcmToken", result);
   // print("Token : $result");
  }

  unregisteriOSPush()  async {
    final result = await _iosPushChannel.invokeMethod('unregisterPush');
    print(result);
  }

  registeriOSPush()  async {
    final result = await _iosregisterPushChannel.invokeMethod('registerPush');
    print(result);
  }
}


class WebViewBridge {
  static InAppWebViewController? controller;
}