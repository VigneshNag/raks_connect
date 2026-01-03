import 'package:shared_preferences/shared_preferences.dart';

class SharedPreferenceUtils {
  static Future<SharedPreferences> get _getInstance async =>
      _prefsInstance ??= await SharedPreferences.getInstance();
  static SharedPreferences? _prefsInstance;

  static Future<SharedPreferences> init() async {
    _prefsInstance = await _getInstance;
    return _prefsInstance!;
  }

  static Future<bool> reset() async {
    _prefsInstance = await _getInstance;
    return _prefsInstance!.clear();
  }

  static String? getString(String? key, [String? defValue]) {
    return _prefsInstance!.getString(key!) ?? defValue ?? "";
  }

  static bool? getBoolean(String? key, [bool? defValue]) {
    return _prefsInstance!.getBool(key!) ?? defValue ?? false;
  }

  static int getInt(String? key, [int? defValue]) {
    return _prefsInstance!.getInt(key!) ?? defValue ?? 0;
  }

  static setString(String key, String value) async {
    var prefs = await _getInstance;
    prefs.setString(key, value);
  }

  static void setBoolean(String key, bool value) async {
    var prefs = await _getInstance;
    prefs.setBool(key, value);
  }

  static setInt(String key, int value) async {
    var prefs = await _getInstance;
    prefs.setInt(key, value);
  }
  static void setStringList(String key, List<String> values)async{
    var prefs = await _getInstance;
    prefs.setStringList(key, values);
  }

  static getStringList(String key, [List<String>? values])async{
    return _prefsInstance!.getStringList(key) ?? values ?? [];
  }

  static void reloadPrefs() async {
     _prefsInstance!.reload();
  }

  Future clearStringValue(String key, String value) async {
    var prefs = await _getInstance;
    prefs.setString(key, value);
  }

  static void clearPrefsByKey(String key) async {
    var prefs = await _getInstance;
    prefs.remove(key);
  }

  Future clearSession() async {
    var prefs = await _getInstance;
    await prefs.clear();
  }
}

class FirstOpen {
  static const _firstRunSettingsKey = 'is_first_run';

  static bool isFirstRun() {
    if (SharedPreferenceUtils.getBoolean(_firstRunSettingsKey, true)!) {
      SharedPreferenceUtils.setBoolean(_firstRunSettingsKey, false);
      return true;
    } else {
      return false;
    }
  }
}
