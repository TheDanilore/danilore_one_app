/// Columna declarativa personalizada para exportación Excel/PDF de [AdminProTable].
class AdminTableExportColumn<T> {
  final String header;
  final String Function(T item) valueBuilder;
  final bool numeric;

  const AdminTableExportColumn({
    required this.header,
    required this.valueBuilder,
    this.numeric = false,
  });
}

/// Configuración de exportación en lote (Excel y PDF) para [AdminProTable].
class AdminTableExportConfig<T> {
  /// Título visible en la cabecera del reporte PDF y hoja Excel.
  final String title;

  /// Prefijo del archivo descargado (`<prefijo>_yyyyMMdd_HHmmss.xlsx/.pdf`).
  final String fileNamePrefix;

  /// Nombre de la pestaña en el libro Excel (se normaliza a máximo 31 caracteres).
  final String sheetName;

  /// Columnas explícitas de exportación. Si es `null`, se usan las columnas de
  /// la tabla excluyendo columnas de acciones (`excludeFromExport == true`).
  final List<AdminTableExportColumn<T>>? customColumns;

  /// Habilita botón de exportación Excel en la barra flotante.
  final bool enableExcel;

  /// Habilita botón de exportación PDF en la barra flotante.
  final bool enablePdf;

  const AdminTableExportConfig({
    required this.title,
    required this.fileNamePrefix,
    this.sheetName = 'Registros',
    this.customColumns,
    this.enableExcel = true,
    this.enablePdf = true,
  });
}
