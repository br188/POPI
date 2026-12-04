import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart';
import 'package:vector_tile_renderer/vector_tile_renderer.dart';

/// Percorso dello stile "liberty" incluso nell'app (vedi assets/mappe/FONTE.md).
const String percorsoStileAsset = 'assets/mappe/stile_liberty.json';

/// Unico host ammesso per gli indirizzi contenuti nello stile (SEC-018).
const String hostStileAmmesso = 'tiles.openfreemap.org';

/// Errore: lo stile contiene un indirizzo di un host non ammesso.
class HostStileNonAmmesso implements Exception {
  HostStileNonAmmesso(this.url);
  final String url;
  @override
  String toString() => 'Host non ammesso nello stile mappa: $url';
}

/// Controlla che [url] sia https e sull'host ammesso; altrimenti lancia.
Uri verificaHostStile(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null || uri.scheme != 'https' || uri.host != hostStileAmmesso) {
    throw HostStileNonAmmesso(url);
  }
  return uri;
}

/// Legge il testo dell'asset; restituisce null se manca o e' vuoto.
Future<String?> leggiTestoAsset(String percorso) async {
  try {
    final testo = await rootBundle.loadString(percorso);
    return testo.trim().isEmpty ? null : testo;
  } catch (_) {
    // Asset non presente nel bundle: si usa il ripiego sulla rete.
    return null;
  }
}

Future<List<int>> _scarica(Uri uri) async {
  final client = HttpClient();
  try {
    final richiesta = await client.getUrl(uri);
    final risposta = await richiesta.close();
    if (risposta.statusCode != 200) {
      throw HttpException('HTTP ${risposta.statusCode}', uri: uri);
    }
    final byte = <int>[];
    await for (final blocco in risposta) {
      byte.addAll(blocco);
    }
    return byte;
  } finally {
    client.close();
  }
}

/// Costruisce lo [Style] a partire dal JSON dello stile (letto da asset).
///
/// Il tema viene dal JSON locale; solo i tile (e gli sprite) vengono dalla
/// rete, e solo dall'host `tiles.openfreemap.org`.
Future<Style> costruisciStileDaJson(
  String testo, {
  Future<List<int>> Function(Uri uri) scarica = _scarica,
}) async {
  final json = jsonDecode(testo);
  if (json is! Map<String, dynamic>) {
    throw const FormatException('Stile mappa non valido');
  }
  final sources = json['sources'];
  if (sources is! Map) throw const FormatException('Stile senza sources');

  final providers = <String, VectorTileProvider>{};
  for (final e in sources.entries) {
    final tipo = TileProviderType.values
        .where((t) => t.name.replaceAll('_', '-') == e.value['type'])
        .firstOrNull;
    if (tipo == null) continue;
    Map source = e.value as Map;
    final url = source['url'] as String?;
    if (url != null) {
      // TileJSON remoto: indirizzo verificato prima di scaricarlo.
      final dati = jsonDecode(
        utf8.decode(await scarica(verificaHostStile(url))),
      );
      if (dati is! Map) throw const FormatException('TileJSON non valido');
      source = dati;
    }
    final tiles = source['tiles'];
    if (tiles is List && tiles.isNotEmpty) {
      final modello = tiles[0] as String;
      verificaHostStile(modello);
      providers[e.key as String] = NetworkVectorTileProvider(
        type: tipo,
        urlTemplate: modello,
        maximumZoom: source['maxzoom'] as int? ?? 14,
        minimumZoom: source['minzoom'] as int? ?? 1,
      );
    }
  }
  if (providers.isEmpty) throw const FormatException('Nessuna sorgente tile');

  SpriteStyle? sprites;
  final sprite = json['sprite'];
  if (sprite is String && sprite.trim().isNotEmpty) {
    final uriJson = verificaHostStile('$sprite.json');
    final uriPng = verificaHostStile('$sprite.png');
    try {
      final indice = jsonDecode(utf8.decode(await scarica(uriJson)));
      sprites = SpriteStyle(
        atlasProvider: () async => Uint8List.fromList(await scarica(uriPng)),
        index: SpriteIndexReader().read(indice),
      );
    } catch (_) {
      // Sprite non raggiungibili: la mappa funziona comunque, senza icone.
      sprites = null;
    }
  }

  final centro = json['center'];
  LatLng? punto;
  if (centro is List && centro.length == 2) {
    punto = LatLng(
      (centro[1] as num).toDouble(),
      (centro[0] as num).toDouble(),
    );
  }
  var zoom = (json['zoom'] as num?)?.toDouble();
  if (zoom != null && zoom < 2) {
    zoom = null;
    punto = null;
  }
  return Style(
    name: json['name'] as String?,
    theme: ThemeReader().read(json),
    providers: TileProviders(providers),
    sprites: sprites,
    center: punto,
    zoom: zoom,
  );
}
