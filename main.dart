import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'core/app_state.dart';
import 'core/app_theme.dart';
import 'features/shell.dart';
import 'services/local_storage_service.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();
  await Store.instance.init();
  final app = AppState();
  await app.load();
  await Notifs.instance.init();
  runApp(CreatorFlowApp(app: app));
  Notifs.instance.sync();
}

class CreatorFlowApp extends StatelessWidget {
  const CreatorFlowApp({super.key, required this.app});
  final AppState app;

  @override
  Widget build(BuildContext context) => AppScope(
        app: app,
        child: Builder(builder: (ctx) {
          final a = AppScope.of(ctx);
          return MaterialApp(
            title: 'CreatorFlow',
            debugShowCheckedModeBanner: false,
            theme: buildTheme(false),
            darkTheme: buildTheme(true),
            themeMode: a.dark ? ThemeMode.dark : ThemeMode.light,
            locale: Locale(a.lang),
            supportedLocales: const [Locale('en'), Locale('am')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: const Shell(),
          );
        }),
      );
}
