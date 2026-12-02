/// I due testi legali che l'utente deve accettare per usare POPI.
///
/// Usato dal router (`/informativa` e `/termini`) e dalla schermata
/// `TestoLegaleScreen` per sapere quale testo mostrare.
enum TipoTestoLegale {
  /// Informativa sulla privacy (GDPR).
  informativa,

  /// Termini d'uso del servizio.
  termini,
}
