import 'catalog_store_base.dart';

/// En plataformas sin SQLite (por ejemplo Flutter Web) no hay caché local.
Future<CatalogStore?> openCatalogStore() async => null;
