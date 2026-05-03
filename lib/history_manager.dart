import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

class HistoryManager {
  static const String key = "sign_history";

  // Save word with time
  static Future<void> saveWord(String word) async {
    final prefs = await SharedPreferences.getInstance();

    List<String> history = prefs.getStringList(key) ?? [];

    String time = DateFormat('hh:mm a').format(DateTime.now());

    String entry = "$word|$time";

    history.add(entry);

    await prefs.setStringList(key, history);
  }

  // Get history
  static Future<List<String>> getHistory() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(key) ?? [];
  }

  // Clear history
  static Future<void> clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(key);
  }
}
