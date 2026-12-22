/// 浮光鱼缸数据模型（移植自 AurumPulse Web 版 types.ts）。
///
/// 存档结构与 AurumPulse 的 `aquarium_world_v1` / Web localStorage 保持同构，
/// 颜色字段为 HEX 字符串。

class FishEntity {
  String id;
  String speciesId;
  String name;
  String personalityId;
  String primaryColor;
  String secondaryColor;
  String accentColor;
  bool isVariant;
  int bornAtMs;
  double ageHours;
  double growthHours;
  double lifespanDays;
  double satiety;
  double health;
  double mood;
  String illnessId;
  bool hasStarlightCharm;
  int generation;
  String parentNames;
  int offspringCount;
  double breedCooldownHours;
  String favoriteQuote;

  FishEntity({
    required this.id,
    required this.speciesId,
    required this.name,
    required this.personalityId,
    required this.primaryColor,
    required this.secondaryColor,
    required this.accentColor,
    required this.isVariant,
    required this.bornAtMs,
    required this.ageHours,
    required this.growthHours,
    required this.lifespanDays,
    required this.satiety,
    required this.health,
    required this.mood,
    required this.illnessId,
    required this.hasStarlightCharm,
    required this.generation,
    required this.parentNames,
    required this.offspringCount,
    required this.breedCooldownHours,
    required this.favoriteQuote,
  });

  FishEntity copyWith({
    String? name,
    double? ageHours,
    double? growthHours,
    double? satiety,
    double? health,
    double? mood,
    String? illnessId,
    bool? hasStarlightCharm,
    int? offspringCount,
    double? breedCooldownHours,
    String? favoriteQuote,
  }) {
    return FishEntity(
      id: id,
      speciesId: speciesId,
      name: name ?? this.name,
      personalityId: personalityId,
      primaryColor: primaryColor,
      secondaryColor: secondaryColor,
      accentColor: accentColor,
      isVariant: isVariant,
      bornAtMs: bornAtMs,
      ageHours: ageHours ?? this.ageHours,
      growthHours: growthHours ?? this.growthHours,
      lifespanDays: lifespanDays,
      satiety: satiety ?? this.satiety,
      health: health ?? this.health,
      mood: mood ?? this.mood,
      illnessId: illnessId ?? this.illnessId,
      hasStarlightCharm: hasStarlightCharm ?? this.hasStarlightCharm,
      generation: generation,
      parentNames: parentNames,
      offspringCount: offspringCount ?? this.offspringCount,
      breedCooldownHours: breedCooldownHours ?? this.breedCooldownHours,
      favoriteQuote: favoriteQuote ?? this.favoriteQuote,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'speciesId': speciesId,
      'name': name,
      'personalityId': personalityId,
      'primaryColor': primaryColor,
      'secondaryColor': secondaryColor,
      'accentColor': accentColor,
      'isVariant': isVariant,
      'bornAtMs': bornAtMs,
      'ageHours': ageHours,
      'growthHours': growthHours,
      'lifespanDays': lifespanDays,
      'satiety': satiety,
      'health': health,
      'mood': mood,
      'illnessId': illnessId,
      'hasStarlightCharm': hasStarlightCharm,
      'generation': generation,
      'parentNames': parentNames,
      'offspringCount': offspringCount,
      'breedCooldownHours': breedCooldownHours,
      'favoriteQuote': favoriteQuote,
    };
  }

  static FishEntity fromJson(Map<String, dynamic> json) {
    return FishEntity(
      id: _str(json['id'], 'f_${DateTime.now().microsecondsSinceEpoch}'),
      speciesId: _str(json['speciesId'], 'marine_clownfish'),
      name: _str(json['name'], '小鱼'),
      personalityId: _str(json['personalityId'], 'philosopher'),
      primaryColor: _str(json['primaryColor'], '#FF6B1A'),
      secondaryColor: _str(json['secondaryColor'], '#FDF8F5'),
      accentColor: _str(json['accentColor'], '#1F1612'),
      isVariant: _bool(json['isVariant']),
      bornAtMs: _int(json['bornAtMs'], DateTime.now().millisecondsSinceEpoch),
      ageHours: _double(json['ageHours'], 0),
      growthHours: _double(json['growthHours'], 0),
      lifespanDays: _double(json['lifespanDays'], 22),
      satiety: _double(json['satiety'], 82),
      health: _double(json['health'], 96),
      mood: _double(json['mood'], 88),
      illnessId: _str(json['illnessId'], 'none'),
      hasStarlightCharm: _bool(json['hasStarlightCharm']),
      generation: _int(json['generation'], 1),
      parentNames: _str(json['parentNames'], ''),
      offspringCount: _int(json['offspringCount'], 0),
      breedCooldownHours: _double(json['breedCooldownHours'], 0),
      favoriteQuote: _str(json['favoriteQuote'], ''),
    );
  }
}

class FishEggEntity {
  String id;
  String speciesId;
  String parentNames;
  int generation;
  String primaryColor;
  String secondaryColor;
  String accentColor;
  bool isVariant;
  int laidAtMs;
  double hatchHoursRemaining;
  double anchorXRatio;
  double anchorYRatio;

  FishEggEntity({
    required this.id,
    required this.speciesId,
    required this.parentNames,
    required this.generation,
    required this.primaryColor,
    required this.secondaryColor,
    required this.accentColor,
    required this.isVariant,
    required this.laidAtMs,
    required this.hatchHoursRemaining,
    required this.anchorXRatio,
    required this.anchorYRatio,
  });

  FishEggEntity copyWith({double? hatchHoursRemaining}) {
    return FishEggEntity(
      id: id,
      speciesId: speciesId,
      parentNames: parentNames,
      generation: generation,
      primaryColor: primaryColor,
      secondaryColor: secondaryColor,
      accentColor: accentColor,
      isVariant: isVariant,
      laidAtMs: laidAtMs,
      hatchHoursRemaining: hatchHoursRemaining ?? this.hatchHoursRemaining,
      anchorXRatio: anchorXRatio,
      anchorYRatio: anchorYRatio,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'speciesId': speciesId,
      'parentNames': parentNames,
      'generation': generation,
      'primaryColor': primaryColor,
      'secondaryColor': secondaryColor,
      'accentColor': accentColor,
      'isVariant': isVariant,
      'laidAtMs': laidAtMs,
      'hatchHoursRemaining': hatchHoursRemaining,
      'anchorXRatio': anchorXRatio,
      'anchorYRatio': anchorYRatio,
    };
  }

  static FishEggEntity fromJson(Map<String, dynamic> json) {
    return FishEggEntity(
      id: _str(json['id'], 'egg_${DateTime.now().microsecondsSinceEpoch}'),
      speciesId: _str(json['speciesId'], 'marine_clownfish'),
      parentNames: _str(json['parentNames'], ''),
      generation: _int(json['generation'], 2),
      primaryColor: _str(json['primaryColor'], '#FF6B1A'),
      secondaryColor: _str(json['secondaryColor'], '#FDF8F5'),
      accentColor: _str(json['accentColor'], '#1F1612'),
      isVariant: _bool(json['isVariant']),
      laidAtMs: _int(json['laidAtMs'], DateTime.now().millisecondsSinceEpoch),
      hatchHoursRemaining: _double(json['hatchHoursRemaining'], 3),
      anchorXRatio: _double(json['anchorXRatio'], 0.5),
      anchorYRatio: _double(json['anchorYRatio'], 0.76),
    );
  }
}

class FishMemorialCard {
  String id;
  String name;
  String speciesId;
  String speciesName;
  String biomeId;
  bool isVariant;
  String primaryColor;
  String secondaryColor;
  int companionDays;
  int generation;
  int offspringCount;
  String farewellQuote;
  String departedDayKey;

  FishMemorialCard({
    required this.id,
    required this.name,
    required this.speciesId,
    required this.speciesName,
    required this.biomeId,
    required this.isVariant,
    required this.primaryColor,
    required this.secondaryColor,
    required this.companionDays,
    required this.generation,
    required this.offspringCount,
    required this.farewellQuote,
    required this.departedDayKey,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'speciesId': speciesId,
      'speciesName': speciesName,
      'biomeId': biomeId,
      'isVariant': isVariant,
      'primaryColor': primaryColor,
      'secondaryColor': secondaryColor,
      'companionDays': companionDays,
      'generation': generation,
      'offspringCount': offspringCount,
      'farewellQuote': farewellQuote,
      'departedDayKey': departedDayKey,
    };
  }

  static FishMemorialCard fromJson(Map<String, dynamic> json) {
    return FishMemorialCard(
      id: _str(json['id'], 'mem_${DateTime.now().microsecondsSinceEpoch}'),
      name: _str(json['name'], '小鱼'),
      speciesId: _str(json['speciesId'], 'marine_clownfish'),
      speciesName: _str(json['speciesName'], ''),
      biomeId: _str(json['biomeId'], 'marine_reef'),
      isVariant: _bool(json['isVariant']),
      primaryColor: _str(json['primaryColor'], '#FF6B1A'),
      secondaryColor: _str(json['secondaryColor'], '#FDF8F5'),
      companionDays: _int(json['companionDays'], 1),
      generation: _int(json['generation'], 1),
      offspringCount: _int(json['offspringCount'], 0),
      farewellQuote: _str(json['farewellQuote'], ''),
      departedDayKey: _str(json['departedDayKey'], ''),
    );
  }
}

class SpeciesDexEntry {
  String speciesId;
  bool discoveredNormal;
  bool discoveredVariant;
  int maxGeneration;
  int totalRaised;

  SpeciesDexEntry({
    required this.speciesId,
    required this.discoveredNormal,
    required this.discoveredVariant,
    required this.maxGeneration,
    required this.totalRaised,
  });

  Map<String, dynamic> toJson() {
    return {
      'speciesId': speciesId,
      'discoveredNormal': discoveredNormal,
      'discoveredVariant': discoveredVariant,
      'maxGeneration': maxGeneration,
      'totalRaised': totalRaised,
    };
  }

  static SpeciesDexEntry fromJson(Map<String, dynamic> json) {
    return SpeciesDexEntry(
      speciesId: _str(json['speciesId'], ''),
      discoveredNormal: _bool(json['discoveredNormal']),
      discoveredVariant: _bool(json['discoveredVariant']),
      maxGeneration: _int(json['maxGeneration'], 1),
      totalRaised: _int(json['totalRaised'], 0),
    );
  }
}

class TankBiomeState {
  String biomeId;
  double waterQuality;
  double temperatureC;
  List<FishEntity> fishes;
  List<FishEggEntity> eggs;
  Map<String, String> placedDecor;
  int lastCleanedAtMs;
  int lastFedAtMs;

  TankBiomeState({
    required this.biomeId,
    required this.waterQuality,
    required this.temperatureC,
    required this.fishes,
    required this.eggs,
    required this.placedDecor,
    required this.lastCleanedAtMs,
    required this.lastFedAtMs,
  });

  TankBiomeState copyWith({
    double? waterQuality,
    List<FishEntity>? fishes,
    List<FishEggEntity>? eggs,
    Map<String, String>? placedDecor,
    int? lastCleanedAtMs,
    int? lastFedAtMs,
  }) {
    return TankBiomeState(
      biomeId: biomeId,
      waterQuality: waterQuality ?? this.waterQuality,
      temperatureC: temperatureC,
      fishes: fishes ?? this.fishes,
      eggs: eggs ?? this.eggs,
      placedDecor: placedDecor ?? this.placedDecor,
      lastCleanedAtMs: lastCleanedAtMs ?? this.lastCleanedAtMs,
      lastFedAtMs: lastFedAtMs ?? this.lastFedAtMs,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'biomeId': biomeId,
      'waterQuality': waterQuality,
      'temperatureC': temperatureC,
      'fishes': fishes.map((e) => e.toJson()).toList(),
      'eggs': eggs.map((e) => e.toJson()).toList(),
      'placedDecor': placedDecor,
      'lastCleanedAtMs': lastCleanedAtMs,
      'lastFedAtMs': lastFedAtMs,
    };
  }

  static TankBiomeState fromJson(String biomeId, Map<String, dynamic> json) {
    return TankBiomeState(
      biomeId: biomeId,
      waterQuality: _double(json['waterQuality'], 94),
      temperatureC: _double(json['temperatureC'], 25),
      fishes: _list(json['fishes'])
          .whereType<Map>()
          .map((e) => FishEntity.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      eggs: _list(json['eggs'])
          .whereType<Map>()
          .map((e) => FishEggEntity.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      placedDecor: Map<String, String>.from(
          (json['placedDecor'] is Map ? json['placedDecor'] as Map : {})),
      lastCleanedAtMs: _int(json['lastCleanedAtMs'], 0),
      lastFedAtMs: _int(json['lastFedAtMs'], 0),
    );
  }
}

class AquariumWorldState {
  int schemaVersion;
  String activeBiomeId;
  String lightingModeId;
  String visualSkinId;
  String selectedFoodId;
  int shells;
  Map<String, TankBiomeState> tanks;
  Map<String, int> itemCounts;
  List<String> ownedDecorIds;
  Map<String, SpeciesDexEntry> dexEntries;
  List<String> discoveredWonderIds;
  List<FishMemorialCard> memorials;
  int lastSimulatedAtMs;
  String lastDailyCheckInDay;
  int totalFeeds;
  int totalCleanings;
  int totalHatched;
  bool slowLifespanMode;
  List<String> recentLog;

  AquariumWorldState({
    required this.schemaVersion,
    required this.activeBiomeId,
    required this.lightingModeId,
    required this.visualSkinId,
    required this.selectedFoodId,
    required this.shells,
    required this.tanks,
    required this.itemCounts,
    required this.ownedDecorIds,
    required this.dexEntries,
    required this.discoveredWonderIds,
    required this.memorials,
    required this.lastSimulatedAtMs,
    required this.lastDailyCheckInDay,
    required this.totalFeeds,
    required this.totalCleanings,
    required this.totalHatched,
    required this.slowLifespanMode,
    required this.recentLog,
  });

  AquariumWorldState copyWith({
    String? activeBiomeId,
    String? lightingModeId,
    String? visualSkinId,
    String? selectedFoodId,
    int? shells,
    Map<String, TankBiomeState>? tanks,
    Map<String, int>? itemCounts,
    List<String>? ownedDecorIds,
    Map<String, SpeciesDexEntry>? dexEntries,
    List<String>? discoveredWonderIds,
    List<FishMemorialCard>? memorials,
    int? lastSimulatedAtMs,
    String? lastDailyCheckInDay,
    int? totalFeeds,
    int? totalCleanings,
    int? totalHatched,
    bool? slowLifespanMode,
    List<String>? recentLog,
  }) {
    return AquariumWorldState(
      schemaVersion: schemaVersion,
      activeBiomeId: activeBiomeId ?? this.activeBiomeId,
      lightingModeId: lightingModeId ?? this.lightingModeId,
      visualSkinId: visualSkinId ?? this.visualSkinId,
      selectedFoodId: selectedFoodId ?? this.selectedFoodId,
      shells: shells ?? this.shells,
      tanks: tanks ?? this.tanks,
      itemCounts: itemCounts ?? this.itemCounts,
      ownedDecorIds: ownedDecorIds ?? this.ownedDecorIds,
      dexEntries: dexEntries ?? this.dexEntries,
      discoveredWonderIds: discoveredWonderIds ?? this.discoveredWonderIds,
      memorials: memorials ?? this.memorials,
      lastSimulatedAtMs: lastSimulatedAtMs ?? this.lastSimulatedAtMs,
      lastDailyCheckInDay: lastDailyCheckInDay ?? this.lastDailyCheckInDay,
      totalFeeds: totalFeeds ?? this.totalFeeds,
      totalCleanings: totalCleanings ?? this.totalCleanings,
      totalHatched: totalHatched ?? this.totalHatched,
      slowLifespanMode: slowLifespanMode ?? this.slowLifespanMode,
      recentLog: recentLog ?? this.recentLog,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'schemaVersion': schemaVersion,
      'activeBiomeId': activeBiomeId,
      'lightingModeId': lightingModeId,
      'visualSkinId': visualSkinId,
      'selectedFoodId': selectedFoodId,
      'shells': shells,
      'tanks': tanks.map((k, v) => MapEntry(k, v.toJson())),
      'itemCounts': itemCounts,
      'ownedDecorIds': ownedDecorIds,
      'dexEntries': dexEntries.map((k, v) => MapEntry(k, v.toJson())),
      'discoveredWonderIds': discoveredWonderIds,
      'memorials': memorials.map((e) => e.toJson()).toList(),
      'lastSimulatedAtMs': lastSimulatedAtMs,
      'lastDailyCheckInDay': lastDailyCheckInDay,
      'totalFeeds': totalFeeds,
      'totalCleanings': totalCleanings,
      'totalHatched': totalHatched,
      'slowLifespanMode': slowLifespanMode,
      'recentLog': recentLog,
    };
  }
}

class ActionResult {
  final bool success;
  final String message;
  final FishEntity? hatchedFish;

  const ActionResult({required this.success, required this.message, this.hatchedFish});
}

// ───────────── JSON 解析辅助 ─────────────

String _str(dynamic v, String fallback) {
  if (v is String) return v;
  if (v == null) return fallback;
  return v.toString();
}

bool _bool(dynamic v) => v == true;

int _int(dynamic v, int fallback) {
  if (v is int) return v;
  if (v is num) return v.round();
  if (v is String) return int.tryParse(v) ?? fallback;
  return fallback;
}

double _double(dynamic v, double fallback) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v) ?? fallback;
  return fallback;
}

List<dynamic> _list(dynamic v) => v is List ? v : const [];
