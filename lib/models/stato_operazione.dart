import 'errore_accesso.dart';

/// Stato di un'azione dell'utente (registrati, accedi, invia link...).
///
/// Le schermate lo leggono per:
/// - disattivare il pulsante e mostrare l'indicatore quando [inCorso] è `true`
///   (niente doppi invii, CA6);
/// - mostrare il messaggio corrispondente a [errore] se l'ultima esecuzione è fallita;
/// - sapere se l'ultima esecuzione è andata a buon fine ([riuscita]).
class StatoOperazione {
  /// Crea uno stato.
  const StatoOperazione({
    this.inCorso = false,
    this.errore,
    this.riuscita = false,
  });

  /// Stato iniziale: niente in corso, nessun errore.
  static const StatoOperazione iniziale = StatoOperazione();

  /// `true` mentre l'operazione è in esecuzione.
  final bool inCorso;

  /// Errore dell'ultima esecuzione, oppure `null`.
  final ErroreAccesso? errore;

  /// `true` se l'ultima esecuzione è terminata senza errori.
  final bool riuscita;

  @override
  bool operator ==(Object other) =>
      other is StatoOperazione &&
      other.inCorso == inCorso &&
      other.errore == errore &&
      other.riuscita == riuscita;

  @override
  int get hashCode => Object.hash(inCorso, errore, riuscita);

  @override
  String toString() =>
      'StatoOperazione(inCorso: $inCorso, errore: $errore, riuscita: $riuscita)';
}
