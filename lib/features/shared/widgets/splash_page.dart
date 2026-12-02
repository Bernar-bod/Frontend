import 'package:material_ui/material_ui.dart';

/// Pantalla mostrada mientras se revisa si hay una sesión guardada.
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Image.asset(
              'assets/images/logo.png',
              width: 200,
              fit: BoxFit.contain,
              semanticLabel: 'Logo de PaperControl',
            ),
            const SizedBox(height: 12),
            Text(
              'PaperControl',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 28),
            const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          ],
        ),
      ),
    );
  }
}
