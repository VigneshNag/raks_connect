import 'dart:io';

import 'package:dio/dio.dart';

import '../utils/globals.dart';

class NotificationApiService {
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: REGISTER_FCM_TOKEN_API_URL+REGISTER_FCM_TOKEN_API_VERSION,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: {
        'Content-Type': 'application/json',
      },
    ),
  );

  /// Register FCM token for Push Notifications
  Future<bool> registerFcmToken({
    required String userId,
    required String fcmToken,
    required String platform, // ios or android
  }) async {
    try {
      final response = await _dio.post(
        '/insert-user-fcm-token',
        data: {
          "user_id": userId,
          "fcm_token": fcmToken,
          "platform": Platform.isAndroid ? "android" : "ios",
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        print("token registed successfully!");
        return true;
      }
      print("token registration failed!");
      return false;
    } on DioException catch (e) {
      print("FCM Register Error: ${e.response?.data ?? e.message}");
      return false;
    } catch (e) {
      print("Unexpected Error: $e");
      return false;
    }
  }
}