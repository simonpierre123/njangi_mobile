import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CurrencyManager {
  static const _key = 'preferred_currency';
  static final ValueNotifier<String> currency = ValueNotifier<String>('XAF');

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    currency.value = prefs.getString(_key) ?? 'XAF';
  }

  static Future<void> save(String code) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, code);
    currency.value = code;
  }

  static String displayLabel(String? cycleCurrency) {
    final code = currency.value.toUpperCase();
    return code == 'XAF' ? 'FCFA' : code;
  }
}
