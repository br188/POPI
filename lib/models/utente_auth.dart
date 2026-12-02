/// L'utente autenticato come lo vede l'app, indipendente da Firebase.
///
/// Il servizio di accesso trasforma il `User` di Firebase in questa classe:
/// così provider, router e test non dipendono dal pacchetto `firebase_auth`.
class UtenteAuth {
  /// Crea un utente autenticato.
  const UtenteAuth({
    required this.uid,
    required this.email,
    required this.emailVerificata,
  });

  /// Identificativo univoco di Firebase Auth (anche id del documento `utenti/{uid}`).
  final String uid;

  /// Email dell'account (resta solo in Firebase Auth, mai in Firestore).
  final String? email;

  /// `true` se l'utente ha confermato l'email aprendo il link ricevuto.
  final bool emailVerificata;

  /// Restituisce una copia con alcuni campi cambiati.
  UtenteAuth copyWith({String? uid, String? email, bool? emailVerificata}) {
    return UtenteAuth(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      emailVerificata: emailVerificata ?? this.emailVerificata,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is UtenteAuth &&
      other.uid == uid &&
      other.email == email &&
      other.emailVerificata == emailVerificata;

  @override
  int get hashCode => Object.hash(uid, email, emailVerificata);

  @override
  String toString() =>
      'UtenteAuth(uid: $uid, email: $email, emailVerificata: $emailVerificata)';
}
