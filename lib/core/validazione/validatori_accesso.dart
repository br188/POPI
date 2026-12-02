// Validatori dei moduli di accesso (autenticazione.md §3.3, §3.5, §4).
//
// Sono funzioni "pure": non usano Flutter né Firebase, ricevono un testo e
// restituiscono `null` se il valore va bene, altrimenti un [ErroreCampo].
// Il designer trasforma l'ErroreCampo nel messaggio da mostrare sotto il campo.

import '../../models/errore_campo.dart';

/// Lunghezza massima di un indirizzo email (standard RFC 5321).
const int lunghezzaMassimaEmail = 254;

/// Lunghezza minima e massima della password.
const int lunghezzaMinimaPassword = 8;
const int lunghezzaMassimaPassword = 128;

// Formato "qualcosa@dominio.estensione": niente spazi, una sola @,
// almeno un punto nel dominio e un'estensione di almeno 2 caratteri.
final RegExp _formatoEmail = RegExp(
  r'^[^\s@]+@[^\s@]+\.[^\s@.]{2,}$',
);

final RegExp _unaLettera = RegExp(r'[A-Za-zÀ-ÖØ-öø-ÿ]');
final RegExp _unaCifra = RegExp(r'[0-9]');

/// Pulisce l'email come richiesto dalla specifica: toglie gli spazi
/// all'inizio e alla fine e la porta in minuscolo.
/// La usa il servizio di accesso prima di inviare l'email a Firebase.
String pulisciEmail(String email) => email.trim().toLowerCase();

/// Valida l'email (dopo la pulizia).
/// Restituisce [ErroreCampo.emailVuota] o [ErroreCampo.emailNonValida], oppure `null`.
ErroreCampo? validaEmail(String? email) {
  final pulita = pulisciEmail(email ?? '');
  if (pulita.isEmpty) return ErroreCampo.emailVuota;
  if (pulita.length > lunghezzaMassimaEmail) return ErroreCampo.emailNonValida;
  if (!_formatoEmail.hasMatch(pulita)) return ErroreCampo.emailNonValida;
  return null;
}

/// Valida la password nella REGISTRAZIONE: 8–128 caratteri, almeno una
/// lettera e una cifra.
ErroreCampo? validaPasswordNuova(String? password) {
  final valore = password ?? '';
  if (valore.isEmpty) return ErroreCampo.passwordVuota;
  if (valore.length > lunghezzaMassimaPassword) {
    return ErroreCampo.passwordTroppoLunga;
  }
  if (valore.length < lunghezzaMinimaPassword ||
      !_unaLettera.hasMatch(valore) ||
      !_unaCifra.hasMatch(valore)) {
    return ErroreCampo.passwordNonConforme;
  }
  return null;
}

/// Valida la password nell'ACCESSO: basta che non sia vuota (le regole di
/// formato valgono solo quando la si sceglie, non quando la si digita).
ErroreCampo? validaPasswordAccesso(String? password) {
  if ((password ?? '').isEmpty) return ErroreCampo.passwordVuota;
  return null;
}

/// Valida la conferma della password: deve coincidere con [password].
ErroreCampo? validaConfermaPassword(String? password, String? conferma) {
  if ((conferma ?? '') != (password ?? '')) return ErroreCampo.passwordDiverse;
  return null;
}

/// Valida la casella "Dichiaro di avere almeno 18 anni".
ErroreCampo? validaMaggiorenne(bool? spuntata) =>
    spuntata == true ? null : ErroreCampo.maggiorenneMancante;

/// Valida la casella "Ho letto e accetto l'informativa privacy e i termini d'uso".
ErroreCampo? validaConsensi(bool? spuntata) =>
    spuntata == true ? null : ErroreCampo.consensiMancanti;
