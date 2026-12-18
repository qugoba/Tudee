import 'package:shared_preferences/shared_preferences.dart';

class LocalStorageService {
  static const _userNameKey = 'userName';

  static late SharedPreferences _prefs;

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  static String? getUserName() {
    final name = _prefs.getString(_userNameKey)?.trim();
    return (name == null || name.isEmpty) ? null : name;
  }

  static Future<bool> saveUserName(String name) {
    return _prefs.setString(_userNameKey, name);
  }

  static Future<bool> removeUserName() => _prefs.remove(_userNameKey);

  static bool getBool(String key) => _prefs.getBool(key) ?? false;

  static Future<bool> setBool(String key, bool value) =>
      _prefs.setBool(key, value);
}
