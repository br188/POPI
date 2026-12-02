// Override comodi con i finti di M3–M4 (contatti, sicurezza, chat), per i
// test che avviano l'app intera o schermate che usano quei provider.
//
// Uso:
//   ProviderScope(overrides: [...altri, ...overrideFintiM3M4()])
// oppure, per controllare i finti:
//   final f = FintiM3M4();
//   ProviderScope(overrides: [...altri, ...f.override])

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:popi/providers/servizi_provider.dart';

import 'finti_chat.dart';
import 'finti_contatti.dart';

export 'finti_chat.dart';
export 'finti_contatti.dart';

/// I finti di M3–M4 collegati tra loro (il blocco chiude il contatto).
class FintiM3M4 {
  FintiM3M4({
    RepositoryContattiFinto? contatti,
    RepositorySicurezzaFinto? sicurezza,
    RepositoryChatFinto? chat,
  }) : contatti = contatti ?? RepositoryContattiFinto() {
    this.sicurezza =
        sicurezza ?? RepositorySicurezzaFinto(contatti: this.contatti);
    this.chat = chat ?? RepositoryChatFinto(contatti: this.contatti);
  }

  final RepositoryContattiFinto contatti;
  late final RepositorySicurezzaFinto sicurezza;
  late final RepositoryChatFinto chat;

  List<Override> get override => [
    repositoryContattiProvider.overrideWithValue(contatti),
    repositorySicurezzaProvider.overrideWithValue(sicurezza),
    repositoryChatProvider.overrideWithValue(chat),
  ];
}

/// Override con finti nuovi e vuoti (nessun contatto, blocco o chat).
List<Override> overrideFintiM3M4() => FintiM3M4().override;
