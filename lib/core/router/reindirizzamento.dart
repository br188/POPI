import '../../models/stato_accesso.dart';
import 'percorsi.dart';

/// Testi legali: consultabili in ogni stato tranne il caricamento.
const Set<String> _percorsiLegali = {Percorsi.informativa, Percorsi.termini};

/// Schermate consentite in ogni fase (autenticazione.md §2 e profilo.md §2).
const Map<FaseAccesso, Set<String>> percorsiConsentiti = {
  FaseAccesso.caricamento: {Percorsi.avvio},
  FaseAccesso.ospite: {
    Percorsi.benvenuto,
    Percorsi.accedi,
    Percorsi.registrati,
    Percorsi.recuperoPassword,
    ..._percorsiLegali,
  },
  FaseAccesso.daVerificare: {Percorsi.verificaEmail, ..._percorsiLegali},
  FaseAccesso.senzaConsensi: {Percorsi.consensi, ..._percorsiLegali},
  FaseAccesso.profiloDaCompletare: {Percorsi.onboarding, ..._percorsiLegali},
  FaseAccesso.attivo: {
    Percorsi.home,
    Percorsi.profilo,
    Percorsi.profiloModifica,
    Percorsi.zonaCasa,
    Percorsi.eventi,
    Percorsi.eventoNuovo,
    Percorsi.messaggi,
    Percorsi.contatti,
    Percorsi.bloccati,
    Percorsi.affidabilita,
    ..._percorsiLegali,
  },
};

/// Schermata di destinazione di ogni fase (colonna "Destinazione" di §2).
const Map<FaseAccesso, String> destinazione = {
  FaseAccesso.caricamento: Percorsi.avvio,
  FaseAccesso.ospite: Percorsi.benvenuto,
  FaseAccesso.daVerificare: Percorsi.verificaEmail,
  FaseAccesso.senzaConsensi: Percorsi.consensi,
  FaseAccesso.profiloDaCompletare: Percorsi.onboarding,
  FaseAccesso.attivo: Percorsi.home,
};

/// Decide se il [percorso] richiesto è consentito nello [stato] corrente.
///
/// Restituisce `null` se si può restare dove si è, altrimenti il percorso di
/// destinazione. Vale per ogni navigazione: link, percorso digitato a mano,
/// tasto indietro e cambi di stato (es. dopo l'uscita si torna a Benvenuto).
/// Funzione pura: si testa senza Flutter.
String? reindirizzamento(StatoAccesso stato, String percorso) {
  final consentiti = percorsiConsentiti[stato.fase]!;
  if (consentiti.contains(percorso)) return null;
  // Scheda di un papà (`/papa/:uid`): solo con profilo completo (M2).
  if (stato.fase == FaseAccesso.attivo && _eSchedaPapa(percorso)) return null;
  // Conversazione (`/chat/<id>`, M4): solo con profilo completo.
  if (stato.fase == FaseAccesso.attivo && _eConversazione(percorso)) {
    return null;
  }
  // Evento (`/evento/<id>` e `/evento/<id>/modifica`, M5): profilo completo.
  if (stato.fase == FaseAccesso.attivo && _eEvento(percorso)) return null;
  return destinazione[stato.fase]!;
}

/// `true` per `/evento/<id>` e `/evento/<id>/modifica`.
bool _eEvento(String percorso) {
  const prefisso = '/evento/';
  if (!percorso.startsWith(prefisso) || percorso.length == prefisso.length) {
    return false;
  }
  final resto = percorso.substring(prefisso.length).split('/');
  return resto.first.isNotEmpty &&
      (resto.length == 1 || (resto.length == 2 && resto[1] == 'modifica'));
}

/// `true` per `/papa/<uid>` (un solo segmento dopo `/papa/`).
bool _eSchedaPapa(String percorso) {
  const prefisso = '/papa/';
  return percorso.startsWith(prefisso) &&
      percorso.length > prefisso.length &&
      !percorso.substring(prefisso.length).contains('/');
}

/// `true` per `/chat/<chatId>` (un solo segmento dopo `/chat/`).
bool _eConversazione(String percorso) {
  const prefisso = '/chat/';
  return percorso.startsWith(prefisso) &&
      percorso.length > prefisso.length &&
      !percorso.substring(prefisso.length).contains('/');
}
