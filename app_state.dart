import 'package:flutter/material.dart';
import '../data/repositories.dart';
import 'app_strings.dart';

export 'app_strings.dart';

class AppState extends ChangeNotifier {
  int rev = 0; // bumped whenever DB-backed lists must reload
  int tab = 0;
  Map<String, String> s = {};

  Future<void> load() async {
    s = await Repo.settings.all();
    notifyListeners();
  }

  Future<void> setSetting(String k, String v) async {
    s[k] = v;
    notifyListeners();
    await Repo.settings.set(k, v);
  }

  void bump() {
    rev++;
    notifyListeners();
  }

  void goTab(int i) {
    tab = i;
    notifyListeners();
  }

  String get lang => s['lang'] ?? 'en';
  bool get dark => (s['theme'] ?? 'dark') == 'dark';
  double get tpSpeed => double.tryParse(s['tp_speed'] ?? '') ?? 1.0;
  int get tpSize => int.tryParse(s['tp_size'] ?? '') ?? 32;
  bool get remindersOn => (s['reminders'] ?? '1') == '1';
  int get leadMin => int.tryParse(s['lead_min'] ?? '') ?? 60;
  String get name => s['profile_name'] ?? '';
  String get handle => s['profile_handle'] ?? '';
  String get avatar => s['profile_avatar'] ?? '';
  String get bio => s['profile_bio'] ?? '';
  String get footer => s['profile_footer'] ?? '';
  String get tags => s['profile_tags'] ?? '';
  int get wpm => int.tryParse(s['profile_wpm'] ?? '') ?? 130;
  int get weeklyGoal => int.tryParse(s['profile_weekly'] ?? '') ?? 2;
  List<String> get profilePlatforms {
    final v = s['profile_platforms'] ?? '';
    return v.isEmpty ? [] : v.split('|');
  }

  List<String> defaultChecklist() => [for (final k in ['ck1', 'ck2', 'ck3', 'ck4']) S.get(lang, k)];
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState app, required super.child}) : super(notifier: app);
  static AppState of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
  static AppState read(BuildContext c) => c.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}

extension Tr on BuildContext {
  String t(String key) => S.get(AppScope.of(this).lang, key);
}
