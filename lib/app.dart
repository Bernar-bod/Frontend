import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/state/auth_state.dart';

/// Raíz de la aplicación PaperControl Móvil.
class PaperControlApp extends StatefulWidget {
  const PaperControlApp({super.key, required this.authState});

  final AuthState authState;

  @override
  State<PaperControlApp> createState() => _PaperControlAppState();
}

class _PaperControlAppState extends State<PaperControlApp> {
  late final GoRouter _router = createAppRouter(widget.authState);

  @override
  void initState() {
    super.initState();
    widget.authState.bootstrap();
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AuthState>.value(
      value: widget.authState,
      child: MaterialApp.router(
        title: 'PaperControl',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        routerConfig: _router,
      ),
    );
  }
}
