import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:app_links/app_links.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:get/get.dart';
import 'package:open_file/open_file.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:raks/utils/firebase_services.dart';
import 'package:raks/utils/preference_manager.dart';
import 'package:raks/utils/app_update/src/upgrader.dart';
import 'package:raks/utils/globals.dart';
import 'package:sprintf/sprintf.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:version/version.dart';

import 'api_service/api_services.dart';


void main() async {
  WidgetsBinding widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);
  //await InAppWebViewController.setWebContentsDebuggingEnabled(true);
  await Firebase.initializeApp();
  if (Platform.isAndroid) {
    await MessagingService().init();
  } else if (Platform.isIOS) {
    APNSManager().registeriOSPush();
    FirebaseMessaging.instance.getToken().then((value) {
      SharedPreferenceUtils.setString("fcmToken", value!);
      print("Token : $value");
    });
    await Future.delayed(const Duration(milliseconds: 5000), () {
      APNSManager().getiOSPushToken();
    });
    APNSManager().initAPNSHandler();
  }
  await Get.putAsync(() => SharedPreferenceUtils.init());
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(const MyApp());
}

class OnboardingScreen extends StatefulWidget {
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int currentPage = 0;

  final List<Map<String, String>> introData = [
    {
      "title": "Welcome",
      "body": "This is the first screen",
      "image": "lib/assets/splash_1.jpg"
    },
    {
      "title": "Explore",
      "body": "Learn about features",
      "image": "lib/assets/splash_2.jpg"
    },
    {
      "title": "Get Started",
      "body": "Start using the app",
      "image": "lib/assets/splash_3.jpg"
    },
    {
      "title": "Get Started",
      "body": "Start using the app",
      "image": "lib/assets/splash_4.jpg"
    },
    {
      "title": "Get Started",
      "body": "Start using the app",
      "image": "lib/assets/splash_5.jpg"
    },
  ];

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    FlutterNativeSplash.remove();
  }

  void _onDonePressed() {
    Get.off(() => SimpleWebView());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            itemCount: introData.length,
            onPageChanged: (index) => setState(() => currentPage = index),
            itemBuilder: (context, index) {
              final data = introData[index];
              return Container(
                width: double.infinity,
                height: double.infinity,
                decoration: BoxDecoration(
                  image: DecorationImage(
                    image: AssetImage(data["image"]!),
                    fit: BoxFit.cover,
                  ),
                ),
                child: currentPage == introData.length - 1
                    ? SingleChildScrollView(
                  child: Container(
                    height: Get.height,
                    width: Get.width,
                    //color: Colors.red.withOpacity(0.7),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                         SizedBox(height: Get.height * 0.3),
                        Align(
                          alignment: Alignment.center,
                          child: GestureDetector(
                            onTap: _onDonePressed,
                            child: Container(
                              padding: const EdgeInsets.all(12.0),

                              decoration: BoxDecoration(
                                color: const Color(0xFF4760A4),
                                borderRadius: BorderRadius.circular(8.0),
                              ),
                              child: const Text(
                                "Get Started",
                                style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 20),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
                    : const SizedBox.shrink(),
              );
            },
          ),

          // Dots Indicator
          Positioned(
            bottom: 20,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                introData.length,
                    (index) => AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.symmetric(horizontal: 5),
                  width: currentPage == index ? 22 : 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: currentPage == index ? Colors.white : Colors.grey,
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Raks Connect',
      home: FirstOpen.isFirstRun() ? OnboardingScreen() : SimpleWebView(),
    );
  }
}

class SimpleWebView extends StatefulWidget {
  @override
  _SimpleWebViewState createState() => _SimpleWebViewState();
}

class _SimpleWebViewState extends State<SimpleWebView> {
  InAppWebViewController? webViewController;
  String url = "https://rakscbse.connectedschool.app/";  // cbse
  //String url = "https://raks.connectedschool.app/";  // igcse
  final cookieManager = CookieManager.instance();
  //String loginUrl = "https://rakscbse.connectedschool.app/login";
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  final Connectivity _connectivity = Connectivity();
  bool isActiveNetwork = true;
  bool isLoading = true;
  StreamSubscription<Uri>? linkSubscription;


  @override
  void initState() {
    initDeepLinks();
    super.initState();
    FlutterNativeSplash.remove();
    callForceUpdate();
    webViewController?.addJavaScriptHandler(
      handlerName: 'onLogoutClicked',
      callback: (args) async {
        print("🔁 onLogoutClicked called with args: $args");

        if (args.isNotEmpty && args[0] == 'clicked') {
          print("✅ Logout icon was tapped!");

          await Future.delayed(Duration(milliseconds: 500));
          await forceClearWebStorage(); // your custom storage clear
          await clearCookiesAndCache(); // your session clear method
        } else {
          print("⚠️ Ignored logout trigger due to empty or wrong args");
        }
      },
    );
    _subscription = _connectivity.onConnectivityChanged.listen((List<ConnectivityResult> results) {
      // Example: check if there's any active connection
      if (results.contains(ConnectivityResult.mobile)) {
        print("Connected to Mobile Data");
        isActiveNetwork = true;
      } else if (results.contains(ConnectivityResult.wifi)) {
        print("Connected to Wi-Fi");
        isActiveNetwork = true;
      } else if (results.contains(ConnectivityResult.ethernet)) {
        print("Connected to Ethernet");
        isActiveNetwork = true;
      } else {
        isActiveNetwork = false;
      }
      setState(() {
        isActiveNetwork = isActiveNetwork;
      });
    });
  }

  @override
  void dispose() {
    linkSubscription?.cancel();
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> initDeepLinks() async {
    // Handle links
    linkSubscription = AppLinks().uriLinkStream.listen((uri) {
      debugPrint('onAppLink: $uri');
      openAppLink(uri);
    });
  }

  void openAppLink(Uri uri) {
   // _navigatorKey.currentState?.pushNamed(uri.fragment);
  }

  Future<void> clearCookiesAndCache() async {
    await cookieManager.deleteAllCookies(); // 🔥 Delete cookies
    await InAppWebViewController.clearAllCache(); // 🔥 Clear cache
    print("Cookies and cache cleared.");
  }

  Future<bool> _handleBack() async {
    if (webViewController != null) {
      if (await webViewController!.canGoBack()) {
        webViewController!.goBack();
        return false;
      }
    }
    return true; // Allow app to close
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(

      body: SafeArea(
        child: WillPopScope(
          onWillPop: _handleBack,
          child: isActiveNetwork ?  Stack(
            children: [
              InAppWebView(
                initialUrlRequest: URLRequest(url: WebUri(url)),
                  initialSettings: InAppWebViewSettings(
                      javaScriptEnabled: true,
                      supportMultipleWindows: false,
                      javaScriptCanOpenWindowsAutomatically: true,
                      useShouldOverrideUrlLoading: true,
                      useOnDownloadStart: true,
                      useShouldInterceptRequest: true,
                      allowsInlineMediaPlayback: true,
                    userAgent: "random"
                  ),
                  initialOptions: InAppWebViewGroupOptions(
                    crossPlatform: InAppWebViewOptions(userAgent: "random",clearCache: true),

                  ),
                onWebViewCreated: (controller) {
                  webViewController = controller;
                  WebViewBridge.controller = controller;
                  controller.addJavaScriptHandler(
                    handlerName: 'onLogoutClicked',
                    callback: (args) async {
                      print("🔁 onLogoutClicked called with args: $args");

                      if (args.isNotEmpty && args[0] == 'clicked') {
                        print("✅ Logout icon was tapped!");

                        await Future.delayed(Duration(milliseconds: 500));
                        await forceClearWebStorage(); // your custom method
                        await clearCookiesAndCache(); // your session clear
                      } else {
                        print("⚠️ Ignored logout trigger due to empty or wrong args");
                      }
                    },
                  );
                  controller.addJavaScriptHandler(
                    handlerName: 'onPdfFound',
                    callback: (args) {
                      String pdfUrl = args[0];
                      print("📄 PDF found: $pdfUrl");
                      // You can now download it, open it, etc.
                    },
                  );
                  controller.addJavaScriptHandler(
                    handlerName: 'FlutterBridge',
                    callback: (args) async {
                      if (args.isEmpty) return;

                      // args.first is a JSON STRING – decode it
                      final raw = args.first;
                      final data = jsonDecode(raw) as Map<String, dynamic>;

                      print("👤 userId : ${data["user_id"]}");
                      var userId = data["user_id"] ?? "";
                      var fcmToken = SharedPreferenceUtils.getString("fcmToken");
                      if (userId.isNotEmpty) {
                        await NotificationApiService().registerFcmToken(
                          userId: data["user_id"],
                          fcmToken: fcmToken!,
                          platform: Platform.isIOS ? "ios" : "android",
                        );
                      }
                    },
                  );
                },
                shouldInterceptRequest: (controller, request) async {
                  final url = request.url.toString();

                  if (url.contains("pdf") || request.headers?['accept']?.contains("application/pdf") == true) {
                    return await _downloadProtectedPdf(url, request.headers ?? {});
                  }
                  return null;
                },
                onReceivedError: (controller, request, error) {
                  controller.reload();
                },
                shouldOverrideUrlLoading: (popupController, navAction) async {
                  /*final url = navAction.request.url;
                  if (url != null && url.toString().endsWith(".pdf")) {
                    //Navigator.pop(context); // 🔁 Always close the popup first
                    if (Platform.isIOS) {
                      Future.delayed(Duration(milliseconds: 200), () async {
                        await launchUrl(Uri.parse(url.toString()),
                            mode: LaunchMode.externalApplication);
                      });
                    } else {
                      final filename = "download.pdf";

                      if (Platform.isAndroid) {
                        final status = await Permission.storage.request();
                        //if (!status.isGranted) return;
                      }

                      final dir = await getExternalStorageDirectory();
                      final path = "${dir!.path}/$filename";

                      try {
                        await Dio().download(url.toString(), path);
                        OpenFile.open(path);
                      } catch (e) {
                        print("Download error: $e");
                      }
                    }
                    //await launchUrl(Uri.parse(url.toString()), mode: LaunchMode.externalApplication);
                   // return NavigationActionPolicy.CANCEL;
                  } */
                  return NavigationActionPolicy.ALLOW;
                },
                onCreateWindow: (controller, createWindowRequest) async {
                  final url = createWindowRequest.request.url.toString();
                  await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
                  return true; // Prevent WebView from trying to open a new window
                },
                onLoadStart: (controller, url) async {
                  print("Started loading: $url");
                  if (url != null && url.toString().endsWith(".pdf")) {
                    //Navigator.pop(context); // 🔁 Close the popup WebView
                    Future.delayed(Duration(milliseconds: 200), () {
                      OpenFile.open(url.toString());
                     // launchUrl(Uri.parse(url.toString()), mode: LaunchMode.externalApplication);
                    });
                  }
                },
                onLoadStop: (controller, url) async {
                  print("Finished loading: $url");
                  setState(() {
                    isLoading = false;
                  });
                  // ✅ After logout finishes, load the login page
                  /*if (url.toString().contains("login")) {


                    await Future.delayed(Duration(milliseconds: 500));
                    await forceClearWebStorage();
                    clearCookiesAndCache();
                    *//*await controller.loadUrl(
                      urlRequest: URLRequest(url: WebUri(loginUrl)),
                    );*//*
                  }*/
                 /* if (url.toString().contains("access_token")) {
                    SharedPreferenceUtils.setBoolean("loggedIn", true);
                    //SharedPreferenceUtils.setInt("", value)
                  }*/
                  await controller.evaluateJavascript(source: """
                (function() {
                let logoutClicked = false;
                  document.addEventListener('click', function(event) {
                    let el = event.target;
              
                    // Traverse up DOM tree to check for logout icon
                    while (el) {
              if (el.tagName === 'svg' && el.classList.contains('lucide-log-out')) {
                if (!logoutClicked) {
                  logoutClicked = true;
                window.flutter_inappwebview.callHandler('onLogoutClicked','clicked');
                setTimeout(() => { logoutClicked = false; }, 1000); // Reset after 1s
                }
                break;
              }
              el = el.parentElement;
                    }
                  }, true);
                })();
              """);

                  await controller.evaluateJavascript(source: """
                document.addEventListener('click', function(e) {
                  // Check if the clicked element is a button or inside a button
                  let clicked = e.target;
                  if (clicked.closest('button, [role="button"], .btn')) {
                    // Give time for dynamic content to load
                    setTimeout(() => {
                      const elements = document.querySelectorAll('[src], [href]');
                      for (const el of elements) {
              const attr = el.getAttribute('src') || el.getAttribute('href');
              if (attr && attr.toLowerCase().endsWith('.pdf')) {
                const fullUrl = new URL(attr, window.location.href).href;
                window.flutter_inappwebview.callHandler('onPdfFound', fullUrl);
                break;
              }
                      }
                    }, 500); // wait 500ms for content changes
                  }
                }, true);
              """);
              //    }
                  await controller.evaluateJavascript(source: """
      window.isFlutterReady = true;
      window.dispatchEvent(new Event("flutter-ready"));
    """);
                },
                onUpdateVisitedHistory: (controller, url, androidIsReload) async {
                  print("Visited URL: $url");
                 /**/ /*if (url!.path.contains("login") && (SharedPreferenceUtils.getBoolean("loggedIn") != null && SharedPreferenceUtils.getBoolean("loggedIn") == true )) {
                    await Future.delayed(Duration(milliseconds: 500));
                    await forceClearWebStorage();
                    clearCookiesAndCache();
                  }*/
                 // _checkLogoutRedirect(url);
                  await controller.evaluateJavascript(source: """
                (function() {
                let logoutClicked = false;
                  document.addEventListener('click', function(event) {
                    let el = event.target;
              
                    // Traverse up DOM tree to check for logout icon
                    while (el) {
              if (el.tagName === 'svg' && el.classList.contains('lucide-log-out')) {
              if (!logoutClicked) {
                  logoutClicked = true;
                window.flutter_inappwebview.callHandler('onLogoutClicked','clicked');
                setTimeout(() => { logoutClicked = false; }, 1000); // Reset after 1s
                }
                break;
              }
              el = el.parentElement;
                    }
                  }, true);
                })();
              """);
                },
                onDownloadStartRequest: (controller, request) async {
                  await controller.evaluateJavascript(source: """
                document.addEventListener('click', function(e) {
                  // Check if the clicked element is a button or inside a button
                  let clicked = e.target;
                  if (clicked.closest('button, [role="button"], .btn')) {
                    // Give time for dynamic content to load
                    setTimeout(() => {
                      const elements = document.querySelectorAll('[src], [href]');
                      for (const el of elements) {
              const attr = el.getAttribute('src') || el.getAttribute('href');
              if (attr && attr.toLowerCase().endsWith('.pdf')) {
                const fullUrl = new URL(attr, window.location.href).href;
                window.flutter_inappwebview.callHandler('onPdfFound', fullUrl);
                break;
              }
                      }
                    }, 500); // wait 500ms for content changes
                  }
                }, true);
              """);
                },
                onConsoleMessage: (controller, consoleMessage) {
                  print("🧪 JS Console: ${consoleMessage.message}");
                },
                onJsAlert: (controller, jsAlertRequest) async {
                  print("Alert dialog opened: ${jsAlertRequest.message}");
                  return JsAlertResponse(
                    handledByClient: true,
                    action: JsAlertResponseAction.CONFIRM,
                  );
                },
                onJsConfirm: (controller, jsConfirmRequest) async {
                  print("Confirm dialog opened: ${jsConfirmRequest.message}");
                  return JsConfirmResponse(
                    handledByClient: true,
                    action: JsConfirmResponseAction.CONFIRM,
                  );
                },
                onJsPrompt: (controller, jsPromptRequest) async {
                  print("Prompt dialog opened: ${jsPromptRequest.message}");
                  return JsPromptResponse(
                    handledByClient: true,
                    action: JsPromptResponseAction.CONFIRM,
                    //promptResult: "Input value",
                  );
                },
              ),
              if (isLoading)
                Container(
                  color: Colors.white,
                  child: Center(
                      child: CircularProgressIndicator()
                  ),
                ),
            ],
          ) : Container(
            height: Get.height,
            child: Image(image: AssetImage("lib/assets/no_network.jpg",),fit: BoxFit.cover,),
          ),
        ),
      ),
    );
  }


  Future<WebResourceResponse?> _downloadProtectedPdf(
      String url,
      Map<String, String> headers,
      ) async {

    final cookies = await CookieManager.instance().getCookies(url: WebUri(url));
    final cookieHeader = cookies.map((c) => "${c.name}=${c.value}").join("; ");

    final dio = Dio();

    final response = await dio.get<List<int>>(
      url,
      options: Options(
        responseType: ResponseType.bytes,
        headers: {
          "Cookie": cookieHeader,
          ...headers,
        },
      ),
    );

    final bytes = Uint8List.fromList(response.data!);

    final file = File(
        "${(await getApplicationDocumentsDirectory()).path}/${DateTime.now().millisecondsSinceEpoch}.pdf"
    );

    await file.writeAsBytes(bytes);
    OpenFile.open(file.path);

    return WebResourceResponse(
      contentType: "application/pdf",
      data: bytes,    // ✅ Uint8List
    );
  }

  forceClearWebStorage() async {
    if (webViewController != null) {
      await webViewController!.evaluateJavascript(source: '''
        localStorage.clear();
        sessionStorage.clear();
        indexedDB.databases().then(dbs => {
          dbs.forEach(db => indexedDB.deleteDatabase(db.name));
        });
      ''');
      print("✅ localStorage, sessionStorage, and indexedDB cleared");
    }
  }




  callForceUpdate() {
    isAppUpdateAlert();
  }

  Future isAppUpdateAlert([bool? isDashboard]) async {
    await showAppUpdateAlert();
  }

  Future isNewVersionAvailable () async {
    await Upgrader().initialize();
    // if(Get.currentRoute != RouteName.LANDING_ROUTE) {
    // commonController.dismissGeneralLoader();
    // }
    PackageInfo packageInfo = await PackageInfo.fromPlatform();
    if(appStoreVersion.isNotEmpty) {
      final playStoreVersion = Version.parse(appStoreVersion);
      final installedVersion = Version.parse(packageInfo.version);
      bool available = playStoreVersion > installedVersion;
      return available;
    }
    return false;
  }

  showAppUpdateAlert() async {
    var isVersionNeedUpdate = await isNewVersionAvailable();
    if (isVersionNeedUpdate) {
      showUpdatePopUp();
    }
  }

  showUpdatePopUp() async {
    PackageInfo packageInfo = await PackageInfo.fromPlatform();
    return Platform.isAndroid ?
    showDialog(
        context: Get.context!,
        barrierDismissible: false,
        builder: (context) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            showPopup = true;
          });
          return WillPopScope(
            onWillPop: () async => false,
            child: AlertDialog(
              title: new Text(appUpdateTitleText.tr),
              content: Text(
                  sprintf(appUpdateVersionDetailsText.tr, [packageInfo.appName, appStoreVersion]),
                  style: TextStyle(
                      fontWeight: FontWeight.w400
                  )
              ),
              actions: <Widget>[
                isAppUpdateCancelButtonEnabled ? TextButton(
                  child: Text(appUpdateCancelText.tr),
                  onPressed: () {
                    showPopup = false;
                    Get.back();
                  },
                ) : Container(),
                TextButton(
                  child: Text(appUpdateNowText.tr),
                  onPressed: () async {
                    showPopup = false;
                    Get.back();
                    if (await canLaunchUrl(Uri.parse(appStoreURL))) {
                      try {
                        await launchUrl(Uri.parse(appStoreURL),
                            mode: Platform.isAndroid
                                ? LaunchMode.externalNonBrowserApplication
                                : LaunchMode.externalNonBrowserApplication);
                      } catch (e) {
                        print('launch to app store failed: $e');
                      }
                    } else {}
                  },
                ),
              ],
            ),
          );
        }
    ) :
    showCupertinoDialog(
        context: Get.context!,
        barrierDismissible: false,
        builder: (context) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            showPopup = true;
          });
          return CupertinoAlertDialog(
            title: new Text(appUpdateTitleText.tr),
            content: Text(
                sprintf(appUpdateVersionDetailsText.tr, [packageInfo.appName, appStoreVersion]),
                style: TextStyle(
                    fontWeight: FontWeight.w400
                )
            ),
            actions: <Widget>[
              isAppUpdateCancelButtonEnabled ? CupertinoDialogAction(
                child: Text(appUpdateCancelText.tr),
                onPressed: () {
                  showPopup = false;
                  Get.back();
                },
              ) : Container(),
              CupertinoDialogAction(
                child: Text(appUpdateNowText.tr),
                onPressed: () async {
                  showPopup = false;
                  Get.back();
                  if (await canLaunchUrl(Uri.parse(appStoreURL))) {
                    try {
                      await launchUrl(Uri.parse(appStoreURL),
                          mode: Platform.isAndroid
                              ? LaunchMode.externalNonBrowserApplication
                              : LaunchMode.externalNonBrowserApplication);
                    } catch (e) {
                      print('launch to app store failed: $e');
                    }
                  } else {}
                },
              ),
            ],
          );
        }
    );
  }
}

class ApiConstants {

  static String LAST_UPDATE_DATE = "last_update_date";
  static const IN_APP_UPDATE_COUNT = "in_app_update_count";
  static String APP_STORE_VERSION = "app_store_version";

}

