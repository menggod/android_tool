import 'dart:async';
import 'dart:convert';

import 'package:android_tool/page/aquarium/aquarium_catalog.dart';
import 'package:android_tool/page/aquarium/aquarium_ecology.dart';
import 'package:android_tool/page/aquarium/aquarium_models.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 浮光鱼缸全局世界存档与操作（移植自 AurumPulse Web 版 store.ts）。
///
/// 独立本地存档，与网络日志 / 设备数据互不引用；每 20 秒按真实时间步进一次。
class AquariumWorldStore extends ChangeNotifier {
  AquariumWorldStore._();

  static final AquariumWorldStore instance = AquariumWorldStore._();

  static const String storageKey = 'aquarium_world_v1_desktop';

  late AquariumWorldState _state = createInitialState();
  SharedPreferences? _prefs;
  bool _initialized = false;
  Timer? _syncTimer;

  AquariumWorldState get state => _state;
  bool get initialized => _initialized;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      _prefs = await SharedPreferences.getInstance();
      final text = _prefs?.getString(storageKey);
      dynamic raw;
      if (text != null && text.isNotEmpty) {
        try {
          raw = jsonDecode(text);
        } catch (_) {
          raw = null;
        }
      }
      final now = DateTime.now().millisecondsSinceEpoch;
      final normalized = normalizeState(raw, now);
      final outcome = advanceTime(normalized, now);
      _state = outcome.state;
      _save();
    } catch (_) {
      _state = createInitialState();
    }
    _syncTimer?.cancel();
    _syncTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      syncWithClock();
    });
    notifyListeners();
  }

  void _save() {
    try {
      _prefs?.setString(storageKey, jsonEncode(_state.toJson()));
    } catch (_) {
      // 隐私模式 / 配额不足时静默降级为内存态
    }
  }

  void _persist(AquariumWorldState next) {
    _state = next;
    _save();
    notifyListeners();
  }

  List<String> _logLine(String text) {
    final logs = [..._state.recentLog, text];
    if (logs.length > MAX_RECENT_LOGS) {
      return logs.sublist(logs.length - MAX_RECENT_LOGS);
    }
    return logs;
  }

  TankBiomeState currentTank() => tankOf(_state);

  TickOutcome syncWithClock([int? nowMs]) {
    final outcome = advanceTime(_state, nowMs);
    if (!identical(outcome.state, _state)) {
      _persist(outcome.state);
    }
    return outcome;
  }

  void resetAquarium() {
    _prefs?.remove(storageKey);
    _state = createInitialState();
    _save();
    notifyListeners();
  }

  ActionResult claimDailyVisitReward([int? nowMsArg]) {
    final nowMs = nowMsArg ?? DateTime.now().millisecondsSinceEpoch;
    final current = _state;
    final today = dayKey(nowMs);
    if (current.lastDailyCheckInDay == today) {
      return const ActionResult(success: false, message: '今天已经领过赏鱼贝壳啦');
    }
    final incomeBonus = decorBonus(currentTank(), 'SHELL_INCOME');
    final reward = (45 * (1 + incomeBonus / 100)).round();
    _persist(current.copyWith(
      shells: current.shells + reward,
      lastDailyCheckInDay: today,
      recentLog: _logLine('🐚 今日赏鱼打卡，收获 $reward 枚贝壳币！'),
    ));
    return ActionResult(success: true, message: '今日赏鱼打卡 +$reward 贝壳币');
  }

  void selectBiome(String biome) {
    if (_state.activeBiomeId == biome) return;
    _persist(_state.copyWith(activeBiomeId: biome));
  }

  String cycleBiome() {
    const order = ['marine_reef', 'freshwater_planted', 'koi_pond'];
    final idx = order.indexOf(_state.activeBiomeId);
    final next = order[(idx + 1) % order.length];
    selectBiome(next);
    return next;
  }

  void setLightingMode(String mode) {
    _persist(_state.copyWith(lightingModeId: mode));
  }

  String cycleLightingMode() {
    const order = ['auto_clock', 'daylight', 'dusk', 'night_lamp'];
    final idx = order.indexOf(_state.lightingModeId);
    final next = order[(idx + 1) % order.length];
    setLightingMode(next);
    return next;
  }

  void setVisualSkin(String skin) {
    _persist(_state.copyWith(visualSkinId: skin));
  }

  String toggleVisualSkin() {
    final next = _state.visualSkinId == 'realistic' ? 'cartoon' : 'realistic';
    setVisualSkin(next);
    return next;
  }

  void selectFood(String foodId) {
    _persist(_state.copyWith(selectedFoodId: foodId));
  }

  void toggleSlowLifespanMode() {
    _persist(_state.copyWith(slowLifespanMode: !_state.slowLifespanMode));
  }

  ActionResult feedActiveTank([FoodSpec? foodArg, int? nowMsArg]) {
    final food = foodArg ?? FOOD_MAP[_state.selectedFoodId] ?? FOODS[0];
    final nowMs = nowMsArg ?? DateTime.now().millisecondsSinceEpoch;
    final current = _state;
    final items = Map<String, int>.from(current.itemCounts);
    final itemKey = food.shopItemId;
    if (itemKey != null) {
      final left = items[itemKey] ?? 0;
      if (left <= 0) {
        return ActionResult(
            success: false, message: '${food.label}用完啦，去商店补点货或切回基础鱼粮吧');
      }
      items[itemKey] = left - 1;
    }
    final tank = currentTank();
    final updatedFishes = tank.fishes.map((fish) {
      return fish.copyWith(
        satiety: minDouble(100, fish.satiety + food.satietyGain),
        growthHours: fish.growthHours + food.growthBoostMinutes / 60,
        mood: minDouble(100, fish.mood + food.moodGain),
        health: minDouble(100, fish.health + 2),
        illnessId: fish.illnessId == 'overfed' ? 'none' : fish.illnessId,
      );
    }).toList();
    final waterDelta = food.id == 'spirulina_gold' ? 0.5 : 1.4;
    final updatedTank = tank.copyWith(
      fishes: updatedFishes,
      waterQuality: maxDouble(35, tank.waterQuality - waterDelta),
      lastFedAtMs: nowMs,
    );
    final shellTip = nowMs - tank.lastFedAtMs >= 15000 ? 3 : 0;
    final totalFeeds = current.totalFeeds + 1;
    final tanks = Map<String, TankBiomeState>.from(current.tanks);
    tanks[tank.biomeId] = updatedTank;
    _persist(current.copyWith(
      shells: current.shells + shellTip,
      itemCounts: items,
      tanks: tanks,
      totalFeeds: totalFeeds,
      recentLog: shellTip > 0
          ? _logLine('🍽 向${biomeTitle(tank.biomeId)}投喂了${food.label}，鱼群饱腹成长中（累计第 $totalFeeds 次投喂）。')
          : current.recentLog,
    ));
    final suffix = shellTip > 0 ? '（+$shellTip 🐚）' : '';
    return ActionResult(success: true, message: '撒下了${food.label}$suffix');
  }

  ActionResult cleanActiveTank([bool usePurifier = false, int? nowMsArg]) {
    final nowMs = nowMsArg ?? DateTime.now().millisecondsSinceEpoch;
    final current = _state;
    final items = Map<String, int>.from(current.itemCounts);
    if (usePurifier) {
      final left = items['item_purifier'] ?? 0;
      if (left <= 0) return const ActionResult(success: false, message: '净水精华不足');
      items['item_purifier'] = left - 1;
    }
    final tank = currentTank();
    final targetQuality =
        usePurifier ? 100.0 : minDouble(100, tank.waterQuality + 28);
    final updatedFishes = tank.fishes.map((fish) {
      return fish.copyWith(
        mood: minDouble(100, fish.mood + (usePurifier ? 12 : 6)),
        health: minDouble(100, fish.health + (usePurifier ? 10 : 4)),
        illnessId: fish.illnessId == 'overfed' ||
                (usePurifier && fish.illnessId == 'lethargy')
            ? 'none'
            : fish.illnessId,
      );
    }).toList();
    final shellReward = tank.waterQuality < 92 ? 6 : 0;
    final updatedTank = tank.copyWith(
      waterQuality: targetQuality,
      fishes: updatedFishes,
      lastCleanedAtMs: nowMs,
    );
    final tanks = Map<String, TankBiomeState>.from(current.tanks);
    tanks[tank.biomeId] = updatedTank;
    _persist(current.copyWith(
      shells: current.shells + shellReward,
      itemCounts: items,
      tanks: tanks,
      totalCleanings: current.totalCleanings + 1,
      recentLog: _logLine(
          '💧 给${biomeTitle(tank.biomeId)}换上了清冽新水（水质 ${targetQuality.floor()}%）。'),
    ));
    return ActionResult(
        success: true, message: '换水完成，水质恢复至 ${targetQuality.floor()}%');
  }

  ActionResult cureActiveTank() {
    final current = _state;
    final tank = currentTank();
    final sickCount = tank.fishes.where((f) => f.illnessId != 'none').length;
    if (sickCount == 0) {
      return const ActionResult(success: false, message: '这缸鱼都很健康，暂时不用吃药哦');
    }
    final items = Map<String, int>.from(current.itemCounts);
    final medLeft = items['item_medicine'] ?? 0;
    if (medLeft <= 0) {
      return const ActionResult(success: false, message: '温柔鱼药用完啦，去商店补一盒吧');
    }
    items['item_medicine'] = medLeft - 1;
    final updatedTank = tank.copyWith(
      waterQuality: minDouble(100, tank.waterQuality + 12),
      fishes: tank.fishes.map((fish) {
        return fish.copyWith(
          illnessId: 'none',
          health: 100,
          mood: minDouble(100, fish.mood + 15),
        );
      }).toList(),
    );
    final tanks = Map<String, TankBiomeState>.from(current.tanks);
    tanks[tank.biomeId] = updatedTank;
    _persist(current.copyWith(
      itemCounts: items,
      tanks: tanks,
      recentLog: _logLine(
          '💊 治愈了${biomeTitle(tank.biomeId)}的 $sickCount 条小鱼，全员恢复活力！'),
    ));
    return ActionResult(
        success: true, message: '温柔鱼药见效啦，$sickCount 条小鱼满血复活！');
  }

  ActionResult triggerBreedingEssence([int? nowMsArg]) {
    final nowMs = nowMsArg ?? DateTime.now().millisecondsSinceEpoch;
    final current = _state;
    final tank = currentTank();
    if (tank.fishes.length + tank.eggs.length >= MAX_FISH_PER_TANK) {
      return const ActionResult(success: false, message: '鱼缸已经满员啦，先留点游动空间吧');
    }
    final groups = <String, List<FishEntity>>{};
    for (final fish in tank.fishes) {
      if (fish.illnessId != 'none') continue;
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
      if (stage != 'ADULT' && stage != 'PRIME') continue;
      groups.putIfAbsent(fish.speciesId, () => []).add(fish);
    }
    List<FishEntity>? pair;
    for (final g in groups.values) {
      if (g.length >= 2) {
        pair = g;
        break;
      }
    }
    if (pair == null) {
      return const ActionResult(
          success: false, message: '缸里需要至少 2 条同种健康成年鱼才能求偶产卵哦');
    }
    final items = Map<String, int>.from(current.itemCounts);
    final left = items['item_breed_essence'] ?? 0;
    if (left <= 0) {
      return const ActionResult(success: false, message: '促繁水草露不足，可在商店购买');
    }
    items['item_breed_essence'] = left - 1;

    final egg = createEggFromParents(pair[0], pair[1], nowMs, 0.08);
    final updatedFishes = tank.fishes.map((f) {
      if (f.id == pair![0].id || f.id == pair[1].id) {
        return f.copyWith(offspringCount: f.offspringCount + 1, mood: 100);
      }
      return f;
    }).toList();
    final updatedTank = tank.copyWith(
      fishes: updatedFishes,
      eggs: [...tank.eggs, egg],
    );
    final tanks = Map<String, TankBiomeState>.from(current.tanks);
    tanks[tank.biomeId] = updatedTank;
    _persist(current.copyWith(
      itemCounts: items,
      tanks: tanks,
      recentLog: _logLine('💕 ${egg.parentNames} 浪漫共游并产下鱼卵，片刻后即可孵化！'),
    ));
    return ActionResult(
        success: true, message: '${egg.parentNames} 产下晶莹鱼卵啦！稍等片刻即可点击孵化');
  }

  ActionResult hatchEggNow(String eggId, [int? nowMsArg]) {
    final nowMs = nowMsArg ?? DateTime.now().millisecondsSinceEpoch;
    final current = _state;
    final tank = currentTank();
    final eggList = tank.eggs.where((e) => e.id == eggId).toList();
    if (eggList.isEmpty) {
      return const ActionResult(success: false, message: '鱼卵已经孵化啦');
    }
    final egg = eggList.first;
    if (tank.fishes.length >= MAX_FISH_PER_TANK) {
      return const ActionResult(success: false, message: '当前鱼缸已满员');
    }
    final existingNames = tank.fishes.map((f) => f.name).toList();
    final baby = spawnFish(SpawnOptions(
      speciesId: egg.speciesId,
      nowMs: nowMs,
      ageHours: 0,
      growthHours: 0,
      generation: egg.generation,
      parentNames: egg.parentNames,
      forceVariant: egg.isVariant,
      existingNames: existingNames,
    ));
    baby.primaryColor = egg.primaryColor;
    baby.secondaryColor = egg.secondaryColor;
    baby.accentColor = egg.accentColor;
    final dex = Map<String, SpeciesDexEntry>.from(current.dexEntries);
    recordDex(dex, baby);
    final updatedTank = tank.copyWith(
      fishes: [...tank.fishes, baby],
      eggs: tank.eggs.where((e) => e.id != eggId).toList(),
    );
    final tanks = Map<String, TankBiomeState>.from(current.tanks);
    tanks[tank.biomeId] = updatedTank;
    final variantTag = baby.isVariant ? '【稀有变异】' : '';
    _persist(current.copyWith(
      shells: current.shells + (baby.isVariant ? 40 : 18),
      tanks: tanks,
      dexEntries: dex,
      totalHatched: current.totalHatched + 1,
      recentLog: _logLine('🐣 欢迎$variantTag第 ${baby.generation} 代小鱼苗「${baby.name}」诞生！'),
    ));
    return ActionResult(
        success: true,
        message: '诞生了$variantTag第 ${baby.generation} 代「${baby.name}」！',
        hatchedFish: baby);
  }

  ActionResult buyFish(FishSpeciesSpec species, [int? nowMsArg]) {
    final nowMs = nowMsArg ?? DateTime.now().millisecondsSinceEpoch;
    final current = _state;
    final tank = tankOf(current, species.biome);
    final title = biomeTitle(species.biome);
    if (tank.fishes.length >= MAX_FISH_PER_TANK) {
      return ActionResult(success: false, message: '$title已达 $MAX_FISH_PER_TANK 条上限啦');
    }
    if (current.shells < species.price) {
      return ActionResult(
          success: false, message: '贝壳币不足（还需要 ${species.price - current.shells} 🐚）');
    }
    final existingNames = tank.fishes.map((f) => f.name).toList();
    final newFish = spawnFish(SpawnOptions(
      speciesId: species.id,
      nowMs: nowMs,
      ageHours: 12,
      growthHours: 12,
      existingNames: existingNames,
    ));
    final dex = Map<String, SpeciesDexEntry>.from(current.dexEntries);
    recordDex(dex, newFish);
    final updatedTank = tank.copyWith(fishes: [...tank.fishes, newFish]);
    final tanks = Map<String, TankBiomeState>.from(current.tanks);
    tanks[species.biome] = updatedTank;
    final variantNote = newFish.isVariant
        ? '竟然买到了稀有变异「${species.variantName}」！'
        : '已放入$title。';
    _persist(current.copyWith(
      shells: current.shells - species.price,
      tanks: tanks,
      dexEntries: dex,
      recentLog: _logLine('🐟 新伙伴「${newFish.name}」（${species.name}）入缸！$variantNote'),
    ));
    return ActionResult(
        success: true,
        message: '「${newFish.name}」入缸成功！$variantNote',
        hatchedFish: newFish);
  }

  ActionResult buyShopItem(ShopItemSpec item) {
    final current = _state;
    if (current.shells < item.price) {
      return const ActionResult(success: false, message: '贝壳币不足');
    }
    final items = Map<String, int>.from(current.itemCounts);
    items[item.id] = (items[item.id] ?? 0) + item.packCount;
    _persist(current.copyWith(
      shells: current.shells - item.price,
      itemCounts: items,
    ));
    return ActionResult(success: true, message: '已购入 ${item.label}');
  }

  ActionResult buyOrToggleDecor(DecorSpec decor, [String? slotArg]) {
    final slot = slotArg ?? decor.preferredSlot;
    final current = _state;
    final owned = [...current.ownedDecorIds];
    var shells = current.shells;
    if (!owned.contains(decor.id)) {
      if (shells < decor.price) {
        return ActionResult(
            success: false, message: '贝壳币不足（还需要 ${decor.price - shells} 🐚）');
      }
      shells -= decor.price;
      owned.add(decor.id);
    }
    final tank = tankOf(current, decor.biome);
    final placed = Map<String, String>.from(tank.placedDecor);
    String? alreadyPlacedSlot;
    placed.forEach((k, v) {
      if (v == decor.id) alreadyPlacedSlot = k;
    });
    String msg;
    if (alreadyPlacedSlot != null) {
      placed.remove(alreadyPlacedSlot);
      msg = '已收起造景「${decor.name}」';
    } else {
      placed[slot] = decor.id;
      final slotLabel = DECOR_SLOTS
          .firstWhere((s) => s['id'] == slot, orElse: () => {'label': slot})['label'];
      msg = '已将「${decor.name}」摆放到$slotLabel';
    }
    final tanks = Map<String, TankBiomeState>.from(current.tanks);
    tanks[decor.biome] = tank.copyWith(placedDecor: placed);
    _persist(current.copyWith(
      shells: shells,
      ownedDecorIds: owned,
      tanks: tanks,
    ));
    return ActionResult(success: true, message: msg);
  }

  ActionResult renameFish(String fishId, String newName) {
    final trimmed = newName.trim();
    final name = trimmed.length > 10 ? trimmed.substring(0, 10) : trimmed;
    if (name.isEmpty) {
      return const ActionResult(success: false, message: '名字不能为空');
    }
    final current = _state;
    final tank = currentTank();
    final updatedTank = tank.copyWith(
      fishes: tank.fishes
          .map((f) => f.id == fishId ? f.copyWith(name: name) : f)
          .toList(),
    );
    final tanks = Map<String, TankBiomeState>.from(current.tanks);
    tanks[tank.biomeId] = updatedTank;
    _persist(current.copyWith(tanks: tanks));
    return ActionResult(success: true, message: '已改名为「$name」');
  }

  ActionResult equipStarlightCharm(String fishId) {
    final current = _state;
    final tank = currentTank();
    final targets = tank.fishes.where((f) => f.id == fishId).toList();
    if (targets.isEmpty) {
      return const ActionResult(success: false, message: '没找到这条小鱼');
    }
    final target = targets.first;
    if (target.hasStarlightCharm) {
      return ActionResult(success: false, message: '「${target.name}」已经戴上星光守护符啦');
    }
    final items = Map<String, int>.from(current.itemCounts);
    final left = items['item_starlight_charm'] ?? 0;
    if (left <= 0) {
      return const ActionResult(success: false, message: '还没有星光守护符，可在商店购买');
    }
    items['item_starlight_charm'] = left - 1;
    final updatedTank = tank.copyWith(
      fishes: tank.fishes.map((f) {
        if (f.id == fishId) {
          return f.copyWith(hasStarlightCharm: true, mood: 100, health: 100);
        }
        return f;
      }).toList(),
    );
    final tanks = Map<String, TankBiomeState>.from(current.tanks);
    tanks[tank.biomeId] = updatedTank;
    _persist(current.copyWith(
      itemCounts: items,
      tanks: tanks,
      recentLog: _logLine('🌟 「${target.name}」戴上了星光守护符，将永久定格壮年陪在你身边。'),
    ));
    return ActionResult(success: true, message: '已为「${target.name}」佩戴星光守护符');
  }

  ActionResult releaseFish(String fishId) {
    final current = _state;
    final tank = currentTank();
    if (tank.fishes.length <= 1) {
      return const ActionResult(success: false, message: '缸里至少留一条鱼作伴吧');
    }
    final targets = tank.fishes.where((f) => f.id == fishId).toList();
    if (targets.isEmpty) {
      return const ActionResult(success: false, message: '未找到该鱼');
    }
    final target = targets.first;
    final refund =
        maxInt(10, (getSpecies(target.speciesId).price * 0.45).round());
    final updatedTank = tank.copyWith(
      fishes: tank.fishes.where((f) => f.id != fishId).toList(),
    );
    final tanks = Map<String, TankBiomeState>.from(current.tanks);
    tanks[tank.biomeId] = updatedTank;
    _persist(current.copyWith(
      shells: current.shells + refund,
      tanks: tanks,
      recentLog: _logLine('🌊 温柔放归了「${target.name}」，获赠 $refund 枚回礼贝壳币。'),
    ));
    return ActionResult(
        success: true, message: '已温柔放归「${target.name}」，收到 $refund 🐚 回礼');
  }

  void recordFishQuote(String fishId, String quote) {
    final trimmed = quote.trim();
    final value = trimmed.length > 80 ? trimmed.substring(0, 80) : trimmed;
    if (value.isEmpty) return;
    final current = _state;
    final tank = currentTank();
    if (!tank.fishes.any((f) => f.id == fishId)) return;
    final updatedTank = tank.copyWith(
      fishes: tank.fishes
          .map((f) => f.id == fishId ? f.copyWith(favoriteQuote: value) : f)
          .toList(),
    );
    final tanks = Map<String, TankBiomeState>.from(current.tanks);
    tanks[tank.biomeId] = updatedTank;
    _persist(current.copyWith(tanks: tanks));
  }

  ActionResult recordWonderEvent(WonderSpec event) {
    final current = _state;
    final isFirst = !current.discoveredWonderIds.contains(event.id);
    final bonus = isFirst ? event.rewardShells : 4;
    _persist(current.copyWith(
      shells: current.shells + bonus,
      discoveredWonderIds: isFirst
          ? [...current.discoveredWonderIds, event.id]
          : current.discoveredWonderIds,
      recentLog:
          _logLine('✨ 触发奇遇「${event.title}」' + (isFirst ? '（新图鉴 +$bonus 🐚）' : '')),
    ));
    return ActionResult(
        success: true,
        message: '触发「${event.title}」' + (isFirst ? ' · 解锁图鉴 +$bonus 🐚' : ''));
  }

  int preloadItemCount(String itemId) => _state.itemCounts[itemId] ?? 0;

  @override
  void dispose() {
    _syncTimer?.cancel();
    super.dispose();
  }
}

// 小工具，避免额外导入 dart:math 造成命名冲突
double minDouble(num a, num b) => a < b ? a.toDouble() : b.toDouble();
double maxDouble(num a, num b) => a > b ? a.toDouble() : b.toDouble();
int maxInt(int a, int b) => a > b ? a : b;
