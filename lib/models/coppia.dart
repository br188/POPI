/// Identificativo di una coppia di papà (contatti.md §5.1, chat.md §5.1).
///
/// È lo stesso per il documento `contatti/{idCoppia}` e per la chat 1:1
/// `chat/{idCoppia}`: i due uid in ordine lessicografico uniti da `_`.
/// Gli uid di Firebase Auth non contengono mai `_`, quindi l'id si può
/// sempre ridividere nei due uid.
library;

/// Separatore tra i due uid.
const String separatoreCoppia = '_';

/// Id della coppia formata da [uidA] e [uidB], in qualsiasi ordine.
///
/// Esempio: `idCoppia('bbb', 'aaa') == 'aaa_bbb'`.
/// Lancia [ArgumentError] se i due uid sono uguali, vuoti o contengono `_`
/// (non può esistere una coppia con sé stessi).
String idCoppia(String uidA, String uidB) {
  for (final uid in [uidA, uidB]) {
    if (uid.isEmpty || uid.contains(separatoreCoppia)) {
      throw ArgumentError.value(uid, 'uid', 'uid non valido per una coppia');
    }
  }
  if (uidA == uidB) {
    throw ArgumentError('Una coppia richiede due uid diversi');
  }
  // Stesso confronto delle regole (`a < b`): ordine dei caratteri.
  return uidA.compareTo(uidB) < 0
      ? '$uidA$separatoreCoppia$uidB'
      : '$uidB$separatoreCoppia$uidA';
}

/// I due uid ordinati di una coppia, oppure `null` se [id] non è un id di
/// coppia valido (es. una chat dell'evento `evento_xyz` ha un altro formato:
/// la chiamata va fatta solo per le chat dirette).
(String, String)? membriDiCoppia(String id) {
  final parti = id.split(separatoreCoppia);
  if (parti.length != 2) return null;
  final (a, b) = (parti[0], parti[1]);
  if (a.isEmpty || b.isEmpty || a.compareTo(b) >= 0) return null;
  return (a, b);
}

/// L'altro membro della coppia [id] visto da [me], oppure `null` se [me]
/// non fa parte della coppia (link vecchio o chat altrui).
String? altroDellaCoppia(String id, String me) {
  final membri = membriDiCoppia(id);
  if (membri == null) return null;
  if (membri.$1 == me) return membri.$2;
  if (membri.$2 == me) return membri.$1;
  return null;
}
