/// Formatos usados en la interfaz.
String formatMoney(double value) {
  final String fixed = value.toStringAsFixed(2);
  final List<String> parts = fixed.split('.');
  final String enteros = parts.first.replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
    (Match match) => '${match[1]}.',
  );
  return '\$ $enteros,${parts.last}';
}

String formatDate(DateTime? date) {
  if (date == null) {
    return '—';
  }
  final String dia = date.day.toString().padLeft(2, '0');
  final String mes = date.month.toString().padLeft(2, '0');
  return '$dia/$mes/${date.year}';
}
