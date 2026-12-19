import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/theme.dart';
import 'state/vault.dart';
import 'ui/shell.dart';

/// AlcreoVault — personal finance · Android · Web · Windows
/// Al Creoteco · Touati Billal
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final app = await Vault.boot();
  runApp(VaultApp(app));
}

class VaultApp extends StatelessWidget {
  const VaultApp(this.app, {super.key});
  final Vault app;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (context, _) => MaterialApp(
          title: 'AlcreoVault',
          debugShowCheckedModeBanner: false,
          navigatorKey: navKey,
          theme: buildTheme(app.lang),
          locale: Locale(app.lang),
          supportedLocales: const [Locale('ar'), Locale('fr'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Shell(app),
        ),
      );
}
