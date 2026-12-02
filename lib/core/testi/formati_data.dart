/// Formati di data e ora in italiano, senza dipendenze (nessun pacchetto
/// `intl`): giorni e mesi sono in questo file, pronti per la localizzazione.
class FormatiData {
  const FormatiData._();

  static const List<String> _mesi = [
    'gennaio',
    'febbraio',
    'marzo',
    'aprile',
    'maggio',
    'giugno',
    'luglio',
    'agosto',
    'settembre',
    'ottobre',
    'novembre',
    'dicembre',
  ];

  static const List<String> _giorni = [
    'lunedì',
    'martedì',
    'mercoledì',
    'giovedì',
    'venerdì',
    'sabato',
    'domenica',
  ];

  static String _due(int n) => n.toString().padLeft(2, '0');

  /// "14:05" (ora locale).
  static String ora(DateTime data) {
    final l = data.toLocal();
    return '${_due(l.hour)}:${_due(l.minute)}';
  }

  /// "2 dicembre".
  static String giornoMese(DateTime data) {
    final l = data.toLocal();
    return '${l.day} ${_mesi[l.month - 1]}';
  }

  /// "lunedì 30 novembre".
  static String giornoCompleto(DateTime data) {
    final l = data.toLocal();
    return '${_giorni[l.weekday - 1]} ${l.day} ${_mesi[l.month - 1]}';
  }

  /// `true` se i due istanti cadono nello stesso giorno locale.
  static bool stessoGiorno(DateTime a, DateTime b) {
    final x = a.toLocal();
    final y = b.toLocal();
    return x.year == y.year && x.month == y.month && x.day == y.day;
  }

  /// Ora di una conversazione (chat.md §3.1): "14:05" se oggi, "ieri",
  /// altrimenti "30 nov" (con l'anno se diverso dal corrente).
  static String perElenco(DateTime data, DateTime adesso) {
    final d = data.toLocal();
    final a = adesso.toLocal();
    if (stessoGiorno(d, a)) return ora(d);
    if (stessoGiorno(d, a.subtract(const Duration(days: 1)))) return 'ieri';
    final mese = _mesi[d.month - 1].substring(0, 3);
    return d.year == a.year ? '${d.day} $mese' : '${d.day} $mese ${d.year}';
  }

  /// Separatore di giorno: "Oggi", "Ieri", "lunedì 30 novembre".
  static String separatore(DateTime data, DateTime adesso) {
    final d = data.toLocal();
    final a = adesso.toLocal();
    if (stessoGiorno(d, a)) return 'Oggi';
    if (stessoGiorno(d, a.subtract(const Duration(days: 1)))) return 'Ieri';
    return giornoCompleto(d);
  }
}
