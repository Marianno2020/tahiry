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

const _jours = [
  'lundi', 'mardi', 'mercredi', 'jeudi', 'vendredi', 'samedi', 'dimanche'
];
const _mois = [
  'janvier', 'février', 'mars', 'avril', 'mai', 'juin', 'juillet', 'août',
  'septembre', 'octobre', 'novembre', 'décembre'
];

/// "dimanche 29 novembre 2026"
String dateLongue(DateTime d) =>
    '${_jours[d.weekday - 1]} ${d.day} ${_mois[d.month - 1]} ${d.year}';

/// "Lun", "Mar", ...
String jourCourt(DateTime d) {
  final j = _jours[d.weekday - 1];
  return j[0].toUpperCase() + j.substring(1, 3);
}

/// 12500 -> "13k", 1200000 -> "1,2M"
String abrege(int n) {
  if (n >= 1000000) {
    final v = n / 1000000;
    return '${v.toStringAsFixed(v >= 10 ? 0 : 1).replaceAll('.', ',')}M';
  }
  if (n >= 1000) return '${(n / 1000).round()}k';
  return '$n';
}
