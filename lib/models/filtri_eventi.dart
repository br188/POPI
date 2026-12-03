import 'costanti_eventi.dart';

/// Filtro di periodo (scelta singola, eventi.md §4.3).
enum PeriodoEventi {
  /// "Tutti": da adesso a 90 giorni.
  tutti,

  /// "Questa settimana": da adesso a lunedì prossimo alle 00:00.
  settimana,

  /// "Weekend": da sabato 00:00 (o da adesso, se già passato) a lunedì
  /// prossimo alle 00:00.
  weekend,
}

/// Filtro sul tipo di evento (scelta singola facoltativa).
enum TipoEventi {
  /// "Con bambini": `conBambini == true`.
  conBambini,

  /// "Solo papà": `conBambini == false`.
  soloPapa,
}

/// I filtri rapidi della scheda "Vicino" (chip, §3.1).
class FiltriEventi {
  const FiltriEventi({
    this.periodo = PeriodoEventi.tutti,
    this.gratis = false,
    this.tipo,
  });

  final PeriodoEventi periodo;

  /// Solo gratuiti.
  final bool gratis;

  /// `null` = con e senza bambini.
  final TipoEventi? tipo;

  /// Valore del filtro `conBambini` della query (`null` = nessun filtro).
  bool? get conBambini => switch (tipo) {
    TipoEventi.conBambini => true,
    TipoEventi.soloPapa => false,
    null => null,
  };

  FiltriEventi copia({
    PeriodoEventi? periodo,
    bool? gratis,
    TipoEventi? tipo,
    bool togliTipo = false,
  }) => FiltriEventi(
    periodo: periodo ?? this.periodo,
    gratis: gratis ?? this.gratis,
    tipo: togliTipo ? null : (tipo ?? this.tipo),
  );

  @override
  bool operator ==(Object other) =>
      other is FiltriEventi &&
      other.periodo == periodo &&
      other.gratis == gratis &&
      other.tipo == tipo;

  @override
  int get hashCode => Object.hash(periodo, gratis, tipo);

  @override
  String toString() => 'FiltriEventi(${periodo.name}, $gratis, ${tipo?.name})';
}

/// Intervallo `[da, a)` dell'inizio degli eventi per [periodo], nel fuso
/// del telefono (§4.3). [adesso] è l'ora locale.
///
/// Esempi (CE10): mercoledì 11/12 10:00 → settimana fino a lunedì 16/12
/// 00:00, weekend da sabato 14/12 00:00 a lunedì 16/12 00:00; domenica
/// 15/12 18:00 → weekend da adesso a lunedì 16/12 00:00.
({DateTime da, DateTime a}) intervalloEventi(
  PeriodoEventi periodo,
  DateTime adesso,
) {
  // DateTime(anno, mese, giorno + n) gestisce fine mese e ora legale: è
  // sempre la mezzanotte locale di quel giorno.
  DateTime mezzanotteTra(int giorni) =>
      DateTime(adesso.year, adesso.month, adesso.day + giorni);
  // weekday: 1 = lunedì ... 7 = domenica.
  final lunediProssimo = mezzanotteTra(8 - adesso.weekday);
  switch (periodo) {
    case PeriodoEventi.tutti:
      return (da: adesso, a: adesso.add(CostantiEventi.anticipoMassimo));
    case PeriodoEventi.settimana:
      return (da: adesso, a: lunediProssimo);
    case PeriodoEventi.weekend:
      final sabato = mezzanotteTra(6 - adesso.weekday);
      return (da: sabato.isAfter(adesso) ? sabato : adesso, a: lunediProssimo);
  }
}
