import 'package:material_ui/material_ui.dart';

import 'api/api_client.dart';
import 'api/models.dart';
import 'api/session_store.dart';
import 'config.dart';
import 'screens/auth_screen.dart';
import 'screens/home_shell.dart';
import 'screens/profession_screen.dart';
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
  late AuthSession? _session = widget.api.session;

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
    final previous = _session;
    final session = widget.api.session;
    setState(() => _session = session);
    if ((previous == null) == (session == null)) return; // Token, rol veya meslek güncellendi.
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
    home: switch (_session) {
      null => AuthScreen(api: widget.api),
      AuthSession(profession: null) => ProfessionScreen(api: widget.api),
      final session => HomeShell(api: widget.api, session: session),
    },
  );
}
