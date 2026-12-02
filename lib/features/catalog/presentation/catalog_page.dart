import 'package:material_ui/material_ui.dart';

import '../../../features/shared/widgets/empty_state.dart';

/// Pantalla del catálogo de productos (Día 1: sin datos reales).
class CatalogPage extends StatelessWidget {
  const CatalogPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Catálogo')),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: TextField(
                enabled: false,
                decoration: InputDecoration(
                  hintText: 'Buscar productos',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ),
            const Expanded(
              child: EmptyState(
                icon: Icons.menu_book_outlined,
                message: 'Aún no hay productos disponibles',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
