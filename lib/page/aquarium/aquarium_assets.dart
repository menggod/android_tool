import 'dart:math';
import 'dart:ui' as ui;

import 'package:android_tool/page/aquarium/aquarium_catalog.dart';
import 'package:flutter/services.dart';

/// 鱼缸实景贴图资源加载与访问。
class AquariumAssets {
  static const String basePath = 'images/aquarium/';

  static final Map<String, ui.Image> _images = {};
  static bool ready = false;
  static bool _loading = false;
  static int loadedCount = 0;
  static int totalCount = 0;

  static const List<String> _preload = [
    'bg_marine_reef.jpg',
    'bg_freshwater.jpg',
    'bg_koi_pond.jpg',
    'pond_pad_large.png',
    'pond_pad_medium.png',
    'pond_pad_small.png',
    'pond_lotus.png',
    'pond_maple_1.png',
    'pond_maple_2.png',
    'shark_cruise.png',
    'shark_bite.png',
    'whale_shark.png',
    'benthic_crab.png',
    'benthic_clam_open.png',
    'benthic_clam_closed.png',
    'benthic_starfish.png',
    'scape_live_rock.png',
    'scape_coral_acropora.png',
    'scape_coral_seafan.png',
    'scape_anemone.png',
    'scape_dragon_rock.png',
    'scape_driftwood.png',
    'scape_plant_valis.png',
    'scape_plant_rotala.png',
    'scape_moss_pebbles.png',
    'scape_stone_arch.png',
    'scape_plant_anubias.png',
    'scape_plant_fern.png',
    'scape_plant_sword.png',
    'scape_seiryu_rock.png',
  ];

  static List<String> get _allPreload {
    final names = <String>{..._preload};
    for (final s in FISH_SPECIES) {
      final sprite = speciesSpriteFile(s.id);
      if (sprite != null) names.add(sprite);
      final fin = koiFinFile(s.id);
      if (fin != null) names.add(fin);
    }
    return names.toList();
  }

  static Future<void> preload() async {
    if (ready || _loading) return;
    _loading = true;
    final names = _allPreload;
    totalCount = names.length;
    loadedCount = 0;
    await Future.wait(names.map(_loadImage));
    ready = true;
    _loading = false;
  }

  static Future<void> _loadImage(String name) async {
    try {
      final data = await rootBundle.load('$basePath$name');
      final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      _images[name] = frame.image;
      codec.dispose();
    } catch (_) {
      // 单张素材缺失不阻断整体渲染
    }
    loadedCount++;
  }

  static ui.Image? getImage(String name) => _images[name];

  static bool hasAsset(String name) => _images.containsKey(name);

  static ui.Image? backgroundFor(String biomeId) {
    final file = biomeId == 'marine_reef'
        ? 'bg_marine_reef.jpg'
        : biomeId == 'freshwater_planted'
            ? 'bg_freshwater.jpg'
            : 'bg_koi_pond.jpg';
    return getImage(file);
  }

  static ui.Image? fishSprite(String speciesId) {
    final file = speciesSpriteFile(speciesId);
    return file == null ? null : getImage(file);
  }

  static ui.Image? koiFin(String speciesId) {
    final file = koiFinFile(speciesId);
    return file == null ? null : getImage(file);
  }

  static double aspectOf(ui.Image img) => img.height / max(1, img.width);
}
