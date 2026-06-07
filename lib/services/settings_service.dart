import 'package:shared_preferences/shared_preferences.dart';

class SettingsService {
  static const String _limitKey = "monthly_limit";

  // Limiti kaydet
  Future<void> setLimit(double limit) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_limitKey, limit);
  }

  // Limiti oku (Eğer limit yoksa varsayılan 0 döner)
  Future<double> getLimit() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_limitKey) ?? 0.0;
  }
}
