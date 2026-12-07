import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CalculatorProvider with ChangeNotifier {
  static const _darkModeKey = 'dark_mode';

  bool _isDarkMode = false;
  bool get isDarkMode => _isDarkMode;

  int _calcCount = 0;
  DateTime? _adsRemovedUntil;
  Timer? _adsRemovedTimer;

  /// Loads the saved theme. Falls back to the device theme on first launch.
  Future<void> loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getBool(_darkModeKey);
      _isDarkMode = saved ??
          WidgetsBinding.instance.platformDispatcher.platformBrightness ==
              Brightness.dark;
    } catch (_) {
      // Keep the default theme if storage is unavailable.
    }
  }

  void toggleTheme() {
    _isDarkMode = !_isDarkMode;
    notifyListeners();
    SharedPreferences.getInstance()
        .then((prefs) => prefs.setBool(_darkModeKey, _isDarkMode))
        .catchError((_) => false);
  }

  bool get areAdsRemoved =>
      _adsRemovedUntil != null && DateTime.now().isBefore(_adsRemovedUntil!);

  void removeAdsFor(int minutes) {
    final duration = Duration(minutes: minutes);
    _adsRemovedUntil = DateTime.now().add(duration);
    // Bring the banners back automatically when the ad-free time ends.
    _adsRemovedTimer?.cancel();
    _adsRemovedTimer = Timer(duration, notifyListeners);
    notifyListeners();
  }

  @override
  void dispose() {
    _adsRemovedTimer?.cancel();
    super.dispose();
  }

  int get calcCount => _calcCount;

  void incrementCalcCount() {
    _calcCount++;
    notifyListeners();
  }

  void resetCalcCount() {
    _calcCount = 0;
    notifyListeners();
  }

  /// Parses user input. Accepts a comma as decimal separator and ignores
  /// spaces and thousands separators like "1,234.50". Returns null if invalid.
  static double? parseNumber(String input) {
    var s = input.trim().replaceAll(' ', '');
    if (s.isEmpty) return null;
    if (s.contains(',') && s.contains('.')) {
      s = s.replaceAll(',', ''); // "1,234.5"
    } else if (s.contains(',')) {
      s = s.replaceAll(',', '.'); // "12,5"
    }
    final value = double.tryParse(s);
    return (value == null || !value.isFinite) ? null : value;
  }

  // Common Calculations

  // 1. Percentage of a number (X% of Y = Z)
  double calcPercentageOf(double number, double percent) {
    return (percent / 100) * number;
  }

  // 2. Percentage Increase/Decrease
  // Change = ((New - Original) / Original) * 100
  double calcChangePercentage(double original, double newValue) {
    if (original == 0) return 0;
    return ((newValue - original) / original) * 100;
  }
  
  // 3. Discount Calculator
  // Final Price = Original - (Original * (Discount / 100))
  double calcDiscount(double price, double discount) {
    return price - (price * (discount / 100));
  }
  
  double calcSavings(double price, double discount) {
    return price * (discount / 100);
  }

  // 4. Reverse Percentage (Find Original Price)
  // Original = Final / (1 + (Percent / 100)) for increase
  // Original = Final / (1 - (Percent / 100)) for decrease
  double calcOriginalPrice(double finalValue, double percent, bool wasIncrease) {
    if (wasIncrease) {
      return finalValue / (1 + (percent / 100));
    } else {
      double factor = 1 - (percent / 100);
      return factor == 0 ? 0 : finalValue / factor;
    }
  }

  // 5. Tip Calculator
  double calcTipAmount(double total, double tipPercent) {
    return total * (tipPercent / 100);
  }
  
  double calcTotalWithTip(double total, double tipPercent) {
    return total + calcTipAmount(total, tipPercent);
  }
  
  double calcPerPerson(double total, double tipPercent, int people) {
    if (people <= 0) return 0;
    return calcTotalWithTip(total, tipPercent) / people;
  }
}
