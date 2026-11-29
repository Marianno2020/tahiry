/// 3000 -> "3 000"
String nombre(int n) {
  final s = n.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('\u00A0');
    buf.write(s[i]);
  }
  return (n < 0 ? '-' : '') + buf.toString();
}

/// 3000 -> "3 000 Ar"
String ariary(int n) => '${nombre(n)}\u00A0Ar';

/// "2026-10-31T10:24:00" -> "31/10/2026"
String dateFr(String iso) {
  final d = DateTime.parse(iso);
  final j = d.day.toString().padLeft(2, '0');
  final m = d.month.toString().padLeft(2, '0');
  return '$j/$m/${d.year}';
}

/// "2026-10-31T10:24:00" -> "10:24"
String heureFr(String iso) {
  final d = DateTime.parse(iso);
  final h = d.hour.toString().padLeft(2, '0');
  final m = d.minute.toString().padLeft(2, '0');
  return '$h:$m';
}

/// 1 -> "#V0001"
String numeroVente(int id) => '#V${id.toString().padLeft(4, '0')}';
