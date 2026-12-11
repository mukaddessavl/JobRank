import 'package:material_ui/material_ui.dart';

import 'api/api_client.dart';
import 'api/session_store.dart';
import 'config.dart';
import 'screens/auth_screen.dart';
import 'screens/home_shell.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final api = ApiClient(baseUrl: apiBaseUrl, store: SecureSessionStore());
  await api.restoreSession();
  runApp(JobRankApp(api: api));
}

class JobRankApp extends StatefulWidget {
  const JobRankApp({super.key, required this.api});

  final ApiClient api;

  @override
  State<JobRankApp> createState() => _JobRankAppState();
}

class _JobRankAppState extends State<JobRankApp> {
  final _navigator = GlobalKey<NavigatorState>();
  late bool _signedIn = widget.api.session != null;

  @override
  void initState() {
    super.initState();
    widget.api.addListener(_onSessionChanged);
  }

  @override
  void dispose() {
    widget.api.removeListener(_onSessionChanged);
    super.dispose();
  }

  void _onSessionChanged() {
    final signedIn = widget.api.session != null;
    if (signedIn == _signedIn) return; // Yalnızca token yenilendi.
    setState(() => _signedIn = signedIn);
    // Oturum maç gibi üstte açılmış bir ekrandayken düşerse giriş ekranı görünür olsun.
    _navigator.currentState?.popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'JobRank',
    navigatorKey: _navigator,
    debugShowCheckedModeBanner: false,
    theme: buildTheme(Brightness.light),
    darkTheme: buildTheme(Brightness.dark),
    locale: const Locale('tr'),
    supportedLocales: const [Locale('tr')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: _signedIn ? HomeShell(api: widget.api) : AuthScreen(api: widget.api),
  );
}
