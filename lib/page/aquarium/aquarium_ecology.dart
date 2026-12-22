import 'dart:math';

import 'package:android_tool/page/aquarium/aquarium_catalog.dart';
import 'package:android_tool/page/aquarium/aquarium_models.dart';

const int MAX_FISH_PER_TANK = 42;
const int MAX_EGGS_PER_TANK = 4;
const int MAX_MEMORIALS = 40;
const int MAX_RECENT_LOGS = 24;
const int SCHEMA_VERSION = 1;

final Random _rand = Random();

String dayKey(int nowMs) {
  final d = DateTime.fromMillisecondsSinceEpoch(nowMs);
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '${d.year}-$m-$day';
}

String _uid(String prefix) {
  final rand = _rand.nextInt(1 << 30).toRadixString(36);
  return '${prefix}_$rand';
}

class SpawnOptions {
  final String speciesId;
  final int nowMs;
  final double ageHours;
  final double growthHours;
  final int generation;
  final String parentNames;
  final bool? forceVariant;
  final String? nameOverride;
  final Iterable<String> existingNames;

  SpawnOptions({
    required this.speciesId,
    required this.nowMs,
    this.ageHours = 0,
    this.growthHours = 0,
    this.generation = 1,
    this.parentNames = '',
    this.forceVariant,
    this.nameOverride,
    this.existingNames = const [],
  });
}

FishEntity spawnFish(SpawnOptions opts) {
  final spec = getSpecies(opts.speciesId);
  final isVariant = opts.forceVariant ?? _rand.nextDouble() < 0.08;
  final personalityId = PERSONALITY_IDS[_rand.nextInt(PERSONALITY_IDS.length)];
  final name = opts.nameOverride ?? pickDefaultName(spec.biome, opts.existingNames);
  final ageHours = opts.ageHours;
  final growthHours = opts.growthHours;
  return FishEntity(
    id: _uid('f'),
    speciesId: spec.id,
    name: name,
    personalityId: personalityId,
    primaryColor: isVariant ? spec.variantPrimaryColor : spec.primaryColor,
    secondaryColor: isVariant ? spec.variantSecondaryColor : spec.secondaryColor,
    accentColor: isVariant ? spec.variantAccentColor : spec.accentColor,
    isVariant: isVariant,
    bornAtMs: opts.nowMs - (ageHours * 3600000).round(),
    ageHours: ageHours,
    growthHours: growthHours,
    lifespanDays: spec.lifespanDays,
    satiety: 82,
    health: 96,
    mood: 88,
    illnessId: 'none',
    hasStarlightCharm: false,
    generation: opts.generation,
    parentNames: opts.parentNames,
    offspringCount: 0,
    breedCooldownHours: 0,
    favoriteQuote: '',
  );
}

AquariumWorldState createInitialState([int? nowMs]) {
  final now = nowMs ?? DateTime.now().millisecondsSinceEpoch;
  FishEntity make(String speciesId, String nameOverride, double ageHours) {
    return spawnFish(SpawnOptions(
      speciesId: speciesId,
      nowMs: now,
      ageHours: ageHours,
      growthHours: ageHours,
      nameOverride: nameOverride,
      forceVariant: false,
    ));
  }

  const defaultOwnedDecor = [
    'decor_marine_acropora',
    'decor_marine_seafan',
    'decor_fresh_driftwood',
    'decor_fresh_valisneria',
    'decor_koi_lotus_pink',
    'decor_koi_taihu_rock',
  ];

  final marineFish = [
    make('marine_clownfish', '橘宝', 36),
    make('marine_clownfish', '泡芙', 34),
    make('marine_blue_tang', '蓝胖子', 42),
    make('marine_yellow_tang', '柠萌', 28),
    make('marine_royal_gramma', '海盐', 24),
    make('marine_moon_jelly', '星月', 30),
    make('marine_blood_shrimp', '白袜子', 26),
    make('marine_reef_crab', '横行霸道', 28),
  ];
  final freshFish = [
    make('fresh_neon_tetra', '星河', 32),
    make('fresh_neon_tetra', '微光', 31),
    make('fresh_neon_tetra', '小霓', 30),
    make('fresh_guppy', '火焰', 35),
    make('fresh_angelfish', '青羽', 40),
    make('fresh_panda_cory', '滚滚', 28),
    make('fresh_crystal_shrimp', '小水晶', 24),
    make('fresh_fire_red_shrimp', '极火红', 24),
  ];
  final koiFish = [
    make('koi_kohaku', '朱砂', 48),
    make('koi_kohaku', '绯云', 46),
    make('koi_sanke', '墨韵', 50),
    make('koi_yamabuki', '流金', 42),
    make('koi_platinum', '太白', 38),
    make('koi_asagi', '青岚', 34),
  ];

  final marineTank = TankBiomeState(
    biomeId: 'marine_reef',
    waterQuality: 96,
    temperatureC: 25.5,
    fishes: marineFish,
    eggs: [],
    placedDecor: {
      'back_left': 'decor_marine_acropora',
      'back_right': 'decor_marine_seafan',
    },
    lastCleanedAtMs: now,
    lastFedAtMs: now,
  );
  final freshTank = TankBiomeState(
    biomeId: 'freshwater_planted',
    waterQuality: 95,
    temperatureC: 24.0,
    fishes: freshFish,
    eggs: [],
    placedDecor: {
      'back_left': 'decor_fresh_driftwood',
      'back_right': 'decor_fresh_valisneria',
    },
    lastCleanedAtMs: now,
    lastFedAtMs: now,
  );
  final koiTank = TankBiomeState(
    biomeId: 'koi_pond',
    waterQuality: 97,
    temperatureC: 20.5,
    fishes: koiFish,
    eggs: [],
    placedDecor: {
      'back_left': 'decor_koi_taihu_rock',
      'back_right': 'decor_koi_lotus_pink',
    },
    lastCleanedAtMs: now,
    lastFedAtMs: now,
  );

  final dexEntries = <String, SpeciesDexEntry>{};
  for (final fish in [...marineFish, ...freshFish, ...koiFish]) {
    recordDex(dexEntries, fish);
  }

  return AquariumWorldState(
    schemaVersion: SCHEMA_VERSION,
    activeBiomeId: 'marine_reef',
    lightingModeId: 'auto_clock',
    visualSkinId: 'realistic',
    selectedFoodId: 'basic_flake',
    shells: 220,
    tanks: {
      'marine_reef': marineTank,
      'freshwater_planted': freshTank,
      'koi_pond': koiTank,
    },
    itemCounts: {
      'item_brine_shrimp': 3,
      'item_purifier': 2,
      'item_medicine': 2,
    },
    ownedDecorIds: List<String>.from(defaultOwnedDecor),
    dexEntries: dexEntries,
    discoveredWonderIds: [],
    memorials: [],
    lastSimulatedAtMs: now,
    lastDailyCheckInDay: '',
    totalFeeds: 0,
    totalCleanings: 0,
    totalHatched: 0,
    slowLifespanMode: false,
    recentLog: ['浮光鱼缸开缸大吉！海水礁缸、淡水草缸与中式锦鲤池已就绪。'],
  );
}

TankBiomeState emptyTank(String biomeId) {
  return TankBiomeState(
    biomeId: biomeId,
    waterQuality: 94,
    temperatureC: 25,
    fishes: [],
    eggs: [],
    placedDecor: {},
    lastCleanedAtMs: 0,
    lastFedAtMs: 0,
  );
}

TankBiomeState tankOf(AquariumWorldState state, [String? biome]) {
  final id = biome ?? state.activeBiomeId;
  return state.tanks[id] ?? emptyTank(id);
}

int itemCount(AquariumWorldState state, String itemId) {
  return state.itemCounts[itemId] ?? 0;
}

int decorBonus(TankBiomeState tank, String type) {
  var total = 0;
  for (final decorId in tank.placedDecor.values) {
    final decor = getDecor(decorId);
    if (decor != null && decor.bonusType == type) {
      total += decor.bonusPercent;
    }
  }
  return total;
}

void recordDex(Map<String, SpeciesDexEntry> dex, FishEntity fish) {
  final prev = dex[fish.speciesId] ??
      SpeciesDexEntry(
        speciesId: fish.speciesId,
        discoveredNormal: false,
        discoveredVariant: false,
        maxGeneration: 1,
        totalRaised: 0,
      );
  dex[fish.speciesId] = SpeciesDexEntry(
    speciesId: fish.speciesId,
    discoveredNormal: prev.discoveredNormal || !fish.isVariant,
    discoveredVariant: prev.discoveredVariant || fish.isVariant,
    maxGeneration: max(prev.maxGeneration, fish.generation),
    totalRaised: prev.totalRaised + 1,
  );
}

class TickOutcome {
  final AquariumWorldState state;
  final List<FishEntity> newlyHatched;
  final List<FishEggEntity> newlyLaidEggs;
  final List<FishMemorialCard> newlyDeparted;
  final List<String> newlySickFishNames;

  TickOutcome({
    required this.state,
    required this.newlyHatched,
    required this.newlyLaidEggs,
    required this.newlyDeparted,
    required this.newlySickFishNames,
  });
}

FishEggEntity createEggFromParents(
  FishEntity parentA,
  FishEntity parentB,
  int nowMs, [
  double hatchHours = 3.0,
]) {
  final spec = getSpecies(parentA.speciesId);
  final parentHasVariant = parentA.isVariant || parentB.isVariant;
  final variantChance = parentHasVariant ? 0.42 : 0.2;
  final isVariant = _rand.nextDouble() < variantChance;
  final nextGen = max(parentA.generation, parentB.generation) + 1;
  return FishEggEntity(
    id: _uid('egg'),
    speciesId: spec.id,
    parentNames: '${parentA.name} × ${parentB.name}',
    generation: nextGen,
    primaryColor: isVariant ? spec.variantPrimaryColor : spec.primaryColor,
    secondaryColor: isVariant ? spec.variantSecondaryColor : spec.secondaryColor,
    accentColor: isVariant ? spec.variantAccentColor : spec.accentColor,
    isVariant: isVariant,
    laidAtMs: nowMs,
    hatchHoursRemaining: hatchHours,
    anchorXRatio: 0.25 + _rand.nextDouble() * 0.5,
    anchorYRatio: spec.biome == 'koi_pond'
        ? 0.35 + _rand.nextDouble() * 0.35
        : 0.72 + _rand.nextDouble() * 0.14,
  );
}

class _BreedResult {
  final List<FishEntity> fishes;
  final FishEggEntity egg;
  _BreedResult(this.fishes, this.egg);
}

_BreedResult? _tryNaturalBreeding(
  List<FishEntity> fishes,
  int nowMs,
  double elapsedHours,
  int breedBonusPercent,
) {
  final bySpecies = <String, List<FishEntity>>{};
  for (final fish in fishes) {
    if (!_isBreedableFish(fish)) continue;
    bySpecies.putIfAbsent(fish.speciesId, () => []).add(fish);
  }
  final groups = bySpecies.values.where((g) => g.length >= 2).toList();
  if (groups.isEmpty) return null;

  final chance = min(0.42, 0.045 * elapsedHours * (1 + breedBonusPercent / 100));
  if (_rand.nextDouble() >= chance) return null;

  final group = groups[_rand.nextInt(groups.length)];
  final parentA = group[0];
  final parentB = group[1];
  final egg = createEggFromParents(parentA, parentB, nowMs, 3.5);
  final updated = fishes.map((fish) {
    if (fish.id == parentA.id || fish.id == parentB.id) {
      return fish.copyWith(
        offspringCount: fish.offspringCount + 1,
        breedCooldownHours: 18,
        mood: min(100, fish.mood + 10),
      );
    }
    return fish;
  }).toList();
  return _BreedResult(updated, egg);
}

bool _isBreedableFish(FishEntity fish) {
  final stage = fish.growthHours < 8
      ? 'FRY'
      : fish.growthHours < 30
          ? 'JUVENILE'
          : fish.hasStarlightCharm
              ? 'PRIME'
              : fish.ageHours / (fish.lifespanDays * 24) < 0.58
                  ? 'ADULT'
                  : fish.ageHours / (fish.lifespanDays * 24) < 0.84
                      ? 'PRIME'
                      : 'ELDER';
  return (stage == 'ADULT' || stage == 'PRIME') &&
      fish.illnessId == 'none' &&
      fish.satiety >= 60 &&
      fish.health >= 75 &&
      fish.breedCooldownHours <= 0;
}

/// 离线 / 定时微生态推演：水质衰减、成长、饥饱、低频生病、自然寿终归海、孵化与自然繁殖。
/// 单次最多按 72 小时温和折算，离线安全下限保护（水质 ≥ 35，饱腹 ≥ 22，健康 ≥ 42）。
TickOutcome advanceTime(AquariumWorldState state, [int? nowMsArg]) {
  final nowMs = nowMsArg ?? DateTime.now().millisecondsSinceEpoch;
  final lastMs = state.lastSimulatedAtMs > 0 ? state.lastSimulatedAtMs : nowMs;
  if (nowMs <= lastMs) {
    return TickOutcome(
      state: state,
      newlyHatched: [],
      newlyLaidEggs: [],
      newlyDeparted: [],
      newlySickFishNames: [],
    );
  }
  final rawElapsedHours = (nowMs - lastMs) / 3600000;
  final elapsedHours = min(rawElapsedHours, 72.0);
  final lifeFactor = state.slowLifespanMode ? 0.5 : 1.0;

  final updatedTanks = Map<String, TankBiomeState>.from(state.tanks);
  final updatedDex = Map<String, SpeciesDexEntry>.from(state.dexEntries);
  final updatedMemorials = List<FishMemorialCard>.from(state.memorials);
  final logs = List<String>.from(state.recentLog);
  var shells = state.shells;
  var totalHatched = state.totalHatched;

  final hatchedList = <FishEntity>[];
  final laidList = <FishEggEntity>[];
  final departedList = <FishMemorialCard>[];
  final sickNames = <String>[];

  const biomes = ['marine_reef', 'freshwater_planted', 'koi_pond'];
  for (final biomeId in biomes) {
    final tank = tankOf(state, biomeId);
    final waterStability = min(60, decorBonus(tank, 'WATER_STABILITY'));
    final breedBonus = min(70, decorBonus(tank, 'BREED_CHANCE'));
    final fishLoad = min(2.2, max(0.4, tank.fishes.length / 6));
    final decayRatePerHour = 0.55 * fishLoad * (1 - waterStability / 100);
    final newWaterQuality =
        min(100.0, max(35.0, tank.waterQuality - elapsedHours * decayRatePerHour));

    final survivingFish = <FishEntity>[];
    final existingNames = tank.fishes.map((f) => f.name).toSet();

    for (var fish in tank.fishes) {
      final ageDelta = fish.hasStarlightCharm ? 0.0 : elapsedHours * lifeFactor;
      final newAgeHours = fish.ageHours + ageDelta;
      final growthMultiplier =
          fish.satiety >= 50 && fish.illnessId == 'none' ? 1.0 : 0.45;
      final newGrowthHours = fish.growthHours + elapsedHours * growthMultiplier;
      final newSatiety =
          min(100.0, max(22.0, fish.satiety - (elapsedHours * 1.45).round()));
      final newBreedCooldown = max(0.0, fish.breedCooldownHours - elapsedHours);

      var illness = fish.illnessId;
      var health = fish.health;
      var mood = fish.mood;

      final currentSickCount =
          survivingFish.where((f) => f.illnessId != 'none').length;
      if (illness == 'none' && newWaterQuality < 38 && currentSickCount < 1) {
        final sickChance =
            ((38 - newWaterQuality) / 800) * min(0.4, elapsedHours / 48);
        if (_rand.nextDouble() < sickChance) {
          illness = _rand.nextDouble() < 0.5 ? 'lethargy' : 'white_spot';
          sickNames.add(fish.name);
          logs.add(
              '「${fish.name}」在${biomeTitle(biomeId)}有点${illness == 'lethargy' ? '打蔫' : '小白点'}，换水或喂鱼药就能恢复。');
        }
      } else if (illness != 'none' && newWaterQuality >= 70) {
        illness = 'none';
        health = min(100.0, health + 12);
      }

      if (illness != 'none') {
        health = max(42.0, health - (elapsedHours * 0.8).round());
        mood = max(35.0, mood - (elapsedHours * 0.9).round());
      } else {
        final recovery =
            newWaterQuality >= 75 && newSatiety >= 45 ? (elapsedHours * 1.2).round() : 0;
        health = min(100.0, max(55.0, health + recovery));
        mood = min(
            100.0, max(45.0, mood + (newWaterQuality >= 70 ? 1 : -1)));
      }

      final progressed = fish.copyWith(
        ageHours: newAgeHours,
        growthHours: newGrowthHours,
        satiety: newSatiety,
        health: health,
        mood: mood,
        illnessId: illness,
        breedCooldownHours: newBreedCooldown,
      );

      final reachedNaturalEnd = !progressed.hasStarlightCharm &&
          progressed.ageHours >= progressed.lifespanDays * 24 &&
          survivingFish.length + (tank.fishes.length - 1) >= 1;

      if (reachedNaturalEnd) {
        final spec = getSpecies(progressed.speciesId);
        final quote = progressed.favoriteQuote.isNotEmpty
            ? progressed.favoriteQuote
            : farewellQuote(progressed.name);
        final memorial = FishMemorialCard(
          id: _uid('mem'),
          name: progressed.name,
          speciesId: progressed.speciesId,
          speciesName: spec.name,
          biomeId: biomeId,
          isVariant: progressed.isVariant,
          primaryColor: progressed.primaryColor,
          secondaryColor: progressed.secondaryColor,
          companionDays: companionDaysOf(progressed),
          generation: progressed.generation,
          offspringCount: progressed.offspringCount,
          farewellQuote: quote,
          departedDayKey: dayKey(nowMs),
        );
        updatedMemorials.insert(0, memorial);
        departedList.add(memorial);
        shells += 45 + companionDaysOf(progressed);
        logs.add('✨ 「${progressed.name}」满载星光优雅回归大海，留下一枚纪念鳞片与贝壳币。');
      } else {
        survivingFish.add(progressed);
      }
    }

    // 孵化推进
    final remainingEggs = <FishEggEntity>[];
    for (final egg in tank.eggs) {
      final left = egg.hatchHoursRemaining - elapsedHours;
      if (left <= 0 && survivingFish.length < MAX_FISH_PER_TANK) {
        final spawned = spawnFish(SpawnOptions(
          speciesId: egg.speciesId,
          nowMs: nowMs,
          ageHours: 0,
          growthHours: 0,
          generation: egg.generation,
          parentNames: egg.parentNames,
          forceVariant: egg.isVariant,
          existingNames: existingNames,
        ));
        final baby = spawned.copyWith();
        // 继承卵的颜色（与 Web 版一样直接覆盖颜色字段）
        baby.primaryColor = egg.primaryColor;
        baby.secondaryColor = egg.secondaryColor;
        baby.accentColor = egg.accentColor;
        existingNames.add(baby.name);
        survivingFish.add(baby);
        hatchedList.add(baby);
        totalHatched += 1;
        shells += baby.isVariant ? 40 : 18;
        recordDex(updatedDex, baby);
        final variantTag = baby.isVariant ? '【稀有变异】' : '';
        logs.add('🐣 ${biomeTitle(biomeId)}孵出了$variantTag第 ${baby.generation} 代小鱼苗「${baby.name}」！');
      } else {
        remainingEggs.add(egg.copyWith(hatchHoursRemaining: max(0.1, left)));
      }
    }

    // 自然求偶繁殖判定
    if (newWaterQuality >= 75 &&
        survivingFish.length + remainingEggs.length < MAX_FISH_PER_TANK &&
        remainingEggs.length < MAX_EGGS_PER_TANK &&
        elapsedHours >= 1.5) {
      final breedResult =
          _tryNaturalBreeding(survivingFish, nowMs, elapsedHours, breedBonus);
      if (breedResult != null) {
        survivingFish
          ..clear()
          ..addAll(breedResult.fishes);
        remainingEggs.add(breedResult.egg);
        laidList.add(breedResult.egg);
        logs.add('💕 ${breedResult.egg.parentNames} 在${biomeTitle(biomeId)}产下了晶莹鱼卵，即将孵化新生命！');
      }
    }

    updatedTanks[biomeId] = tank.copyWith(
      waterQuality: newWaterQuality,
      fishes: survivingFish,
      eggs: remainingEggs,
    );
  }

  final nextState = state.copyWith(
    shells: shells,
    tanks: updatedTanks,
    dexEntries: updatedDex,
    memorials: updatedMemorials.take(MAX_MEMORIALS).toList(),
    lastSimulatedAtMs: max(lastMs, nowMs),
    totalHatched: totalHatched,
    recentLog: logs.length > MAX_RECENT_LOGS
        ? logs.sublist(logs.length - MAX_RECENT_LOGS)
        : logs,
  );

  return TickOutcome(
    state: nextState,
    newlyHatched: hatchedList,
    newlyLaidEggs: laidList,
    newlyDeparted: departedList,
    newlySickFishNames: sickNames,
  );
}

/// 校验并补全从本地存档读入的状态。
AquariumWorldState normalizeState(dynamic raw, [int? nowMsArg]) {
  final now = nowMsArg ?? DateTime.now().millisecondsSinceEpoch;
  final fallback = createInitialState(now);
  if (raw is! Map) return fallback;
  final obj = Map<String, dynamic>.from(raw);
  final rawTanks = obj['tanks'];
  if (rawTanks is! Map || rawTanks.isEmpty) return fallback;

  final tanks = <String, TankBiomeState>{};
  for (final biomeId in const ['marine_reef', 'freshwater_planted', 'koi_pond']) {
    final t = rawTanks[biomeId];
    tanks[biomeId] = t is Map
        ? TankBiomeState.fromJson(biomeId, Map<String, dynamic>.from(t))
        : emptyTank(biomeId);
  }

  final itemCounts = <String, int>{};
  if (obj['itemCounts'] is Map) {
    (obj['itemCounts'] as Map).forEach((k, v) {
      if (v is num) itemCounts[k.toString()] = v.toInt();
    });
  } else {
    itemCounts.addAll(fallback.itemCounts);
  }

  final dexEntries = <String, SpeciesDexEntry>{};
  if (obj['dexEntries'] is Map) {
    (obj['dexEntries'] as Map).forEach((k, v) {
      if (v is Map) {
        dexEntries[k.toString()] =
            SpeciesDexEntry.fromJson(Map<String, dynamic>.from(v));
      }
    });
  } else {
    dexEntries.addAll(fallback.dexEntries);
  }

  final ownedDecorIds = obj['ownedDecorIds'] is List
      ? (obj['ownedDecorIds'] as List).map((e) => e.toString()).toList()
      : fallback.ownedDecorIds;
  final discoveredWonderIds = obj['discoveredWonderIds'] is List
      ? (obj['discoveredWonderIds'] as List).map((e) => e.toString()).toList()
      : <String>[];
  final memorials = obj['memorials'] is List
      ? (obj['memorials'] as List)
          .whereType<Map>()
          .map((e) => FishMemorialCard.fromJson(Map<String, dynamic>.from(e)))
          .toList()
      : <FishMemorialCard>[];
  final recentLog = obj['recentLog'] is List
      ? (obj['recentLog'] as List).map((e) => e.toString()).toList()
      : fallback.recentLog;

  String str(String key, String fb) =>
      obj[key] is String ? obj[key] as String : fb;
  int integer(String key, int fb) =>
      obj[key] is num ? (obj[key] as num).toInt() : fb;

  return AquariumWorldState(
    schemaVersion: SCHEMA_VERSION,
    activeBiomeId: str('activeBiomeId', fallback.activeBiomeId),
    lightingModeId: str('lightingModeId', fallback.lightingModeId),
    visualSkinId: str('visualSkinId', fallback.visualSkinId),
    selectedFoodId: str('selectedFoodId', fallback.selectedFoodId),
    shells: integer('shells', fallback.shells),
    tanks: tanks,
    itemCounts: itemCounts,
    ownedDecorIds: ownedDecorIds,
    dexEntries: dexEntries,
    discoveredWonderIds: discoveredWonderIds,
    memorials: memorials,
    lastSimulatedAtMs: integer('lastSimulatedAtMs', now),
    lastDailyCheckInDay: str('lastDailyCheckInDay', ''),
    totalFeeds: integer('totalFeeds', 0),
    totalCleanings: integer('totalCleanings', 0),
    totalHatched: integer('totalHatched', 0),
    slowLifespanMode: obj['slowLifespanMode'] == true,
    recentLog: recentLog,
  );
}
