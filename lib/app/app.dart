import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'providers.dart';
import 'router.dart';
import 'theme.dart';

class TiyaApp extends ConsumerStatefulWidget {
  const TiyaApp({super.key});

  @override
  ConsumerState<TiyaApp> createState() => _TiyaAppState();
}

class _TiyaAppState extends ConsumerState<TiyaApp> {
  late final _router = createRouter(
    initialLocation: ref.read(startsSetUpProvider) ? '/' : '/setup',
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: 'Tiya',
    theme: tiyaTheme(Brightness.light),
    darkTheme: tiyaTheme(Brightness.dark),
    locale: ref.watch(settingsProvider.select((s) => s.locale)),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    routerConfig: _router,
  );
}
