enum CatalogSortOption {
  recent('Recientes'),
  nameAsc('Nombre (A-Z)'),
  nameDesc('Nombre (Z-A)'),
  priceAsc('Precio: Menor a Mayor'),
  priceDesc('Precio: Mayor a Menor'),
  costAsc('Costo: Menor a Mayor'),
  costDesc('Costo: Mayor a Menor'),
  highStock('Mayor Stock'),
  lowStock('Menor Stock'),
  statusAsc('Inactivos primero'),
  statusDesc('Activos primero');

  final String label;
  const CatalogSortOption(this.label);

  /// Opciones principales visibles en los selectores de toolbar/móvil.
  static const List<CatalogSortOption> toolbarOptions = [
    recent,
    nameAsc,
    nameDesc,
    priceAsc,
    priceDesc,
    highStock,
    lowStock,
  ];
}

enum CatalogStockFilter {
  all('Todos', 0),
  inStock('En Stock', 1),
  outOfStock('Agotados', 2);

  final String label;
  final int value;
  const CatalogStockFilter(this.label, this.value);
}

enum CatalogExportFormat { excel, pdf, csv }
