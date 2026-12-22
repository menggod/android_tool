import 'dart:math';

import 'package:android_tool/page/aquarium/aquarium_catalog.dart';
import 'package:android_tool/page/aquarium/aquarium_models.dart';

const double _TWO_PI = pi * 2;
const int KOI_SPINE_NODES = 12;
const double _KOI_WAVE_NUMBER = 5.95;
const double _KOI_BASE_ANG_AMP = 0.54;
const double _KOI_MAX_JOINT_RAD = 0.24;
const double _KOI_MAX_RENDER_JOINT_RAD = 0.28;
const double _FREE_SWIM_DIR_HOLD_SEC = 1.05;

final Random _rand = Random();

double _clamp(double v, double lo, double hi) => max(lo, min(hi, v));

double _hypot(double a, double b) => sqrt(a * a + b * b);

double _wrapAngle(double a) {
  var r = a;
  while (r > pi) {
    r -= _TWO_PI;
  }
  while (r < -pi) {
    r += _TWO_PI;
  }
  return r;
}

double _raf() => _rand.nextDouble();

int _randInt(int lo, int hi) => (_raf() * (hi - lo + 1)).floor() + lo;

class FishActor {
  FishEntity entity;
  double x;
  double y;
  double z;
  double vx;
  double vy;
  double vz;
  double yawRad;
  double yawTurnRate;
  double pitchRad;
  double rollRad;
  double turnDirectionSign;
  double yawSquash;
  double turnBend;
  double tailPhase;
  double pectoralPhase;
  double bobPhase;
  double bobFreq;
  double propulsionTimer;
  bool gliding;
  double verticalDir;
  double verticalLockTimer;
  double depthDir;
  double depthLockTimer;
  double panicTimer;
  double panicDepth;
  double courtshipTimer;
  double eatingTimer;
  double curiosityTimer;
  double curiosityX;
  double curiosityY;
  double anemoneNestTimer;
  double bubbleTimer;
  double heartTimer;
  bool facingRight;
  double screenX;
  double screenY;
  double screenRadius;
  double koiSpeed;
  double koiTurnRate;
  double koiDepth;
  double koiTargetDepth;
  double koiBeatAmp;
  double koiBeatHz;
  double koiGlideEffort;
  double koiRhythmTimer;
  bool koiPropelling;
  double koiWanderTimer;
  double koiTargetX;
  double koiTargetY;
  double? koiHeading;
  final List<double> spineNodeX = List<double>.filled(KOI_SPINE_NODES, 0);
  final List<double> spineNodeY = List<double>.filled(KOI_SPINE_NODES, 0);
  final List<double> spineRenderX = List<double>.filled(KOI_SPINE_NODES, 0);
  final List<double> spineRenderY = List<double>.filled(KOI_SPINE_NODES, 0);

  FishActor({
    required this.entity,
    required this.x,
    required this.y,
    required this.z,
    required this.vx,
    required this.vy,
    required this.vz,
    required this.yawRad,
    required this.yawTurnRate,
    required this.pitchRad,
    required this.rollRad,
    required this.turnDirectionSign,
    required this.yawSquash,
    required this.turnBend,
    required this.tailPhase,
    required this.pectoralPhase,
    required this.bobPhase,
    required this.bobFreq,
    required this.propulsionTimer,
    required this.gliding,
    required this.verticalDir,
    required this.verticalLockTimer,
    required this.depthDir,
    required this.depthLockTimer,
    required this.panicTimer,
    required this.panicDepth,
    required this.courtshipTimer,
    required this.eatingTimer,
    required this.curiosityTimer,
    required this.curiosityX,
    required this.curiosityY,
    required this.anemoneNestTimer,
    required this.bubbleTimer,
    required this.heartTimer,
    required this.facingRight,
    required this.screenX,
    required this.screenY,
    required this.screenRadius,
    required this.koiSpeed,
    required this.koiTurnRate,
    required this.koiDepth,
    required this.koiTargetDepth,
    required this.koiBeatAmp,
    required this.koiBeatHz,
    required this.koiGlideEffort,
    required this.koiRhythmTimer,
    required this.koiPropelling,
    required this.koiWanderTimer,
    required this.koiTargetX,
    required this.koiTargetY,
  });
}

class FoodPellet {
  double x;
  double y;
  double z;
  double vx;
  double vy;
  String color;
  double age;
  double maxAge;
  bool active;

  FoodPellet(this.x, this.y, this.z, this.vx, this.vy, this.color, this.age,
      this.maxAge, this.active);
}

class Bubble {
  double x;
  double y;
  double z;
  double vy;
  double radiusRatio;
  double wobblePhase;
  double alpha;
  bool isHeart;
  bool active;

  Bubble(this.x, this.y, this.z, this.vy, this.radiusRatio, this.wobblePhase,
      this.alpha, this.isHeart, this.active);
}

class WaterRipple {
  double x;
  double y;
  double radius;
  double maxRadius;
  double speed;
  double alpha;
  bool doubleRing;
  bool active;

  WaterRipple(this.x, this.y, this.radius, this.maxRadius, this.speed,
      this.alpha, this.doubleRing, this.active);
}

class FloatingLotus {
  double baseX;
  double baseY;
  double x;
  double y;
  double offsetX = 0;
  double offsetY = 0;
  double velX = 0;
  double velY = 0;
  final double radiusRatio;
  final double rotation;
  final bool hasFlower;
  final String flowerColor;
  final double phase;

  FloatingLotus({
    required this.baseX,
    required this.baseY,
    required this.x,
    required this.y,
    required this.radiusRatio,
    required this.rotation,
    required this.hasFlower,
    required this.flowerColor,
    required this.phase,
  });
}

class DriftingMapleLeaf {
  double x;
  double y;
  double vx;
  double vy;
  double rotation;
  double vRot;
  double scale;
  double age;
  double maxAge;
  String color;
  bool active;

  DriftingMapleLeaf(this.x, this.y, this.vx, this.vy, this.rotation, this.vRot,
      this.scale, this.age, this.maxAge, this.color, this.active);
}

class BenthicCrab {
  double x;
  double y;
  double targetX;
  double legPhase;
  double pauseTimer;
  double scaredTimer;

  BenthicCrab(this.x, this.y, this.targetX, this.legPhase, this.pauseTimer,
      this.scaredTimer);
}

class BenthicClam {
  double x;
  double y;
  double openAmount;
  double phaseTimer;
  bool opening;

  BenthicClam(this.x, this.y, this.openAmount, this.phaseTimer, this.opening);
}

class SharkActor {
  String state;
  double x;
  double y;
  double z;
  double vx;
  double vy;
  bool facingRight;
  double stateTimer;
  double tailPhase;
  double mouthOpen;
  String? targetFishId;

  SharkActor({
    required this.state,
    required this.x,
    required this.y,
    required this.z,
    required this.vx,
    required this.vy,
    required this.facingRight,
    required this.stateTimer,
    required this.tailPhase,
    required this.mouthOpen,
    this.targetFishId,
  });
}

class WhaleSharkActor {
  bool active;
  double x;
  double y;
  bool facingRight;
  double tailPhase;

  WhaleSharkActor({
    required this.active,
    required this.x,
    required this.y,
    required this.facingRight,
    required this.tailPhase,
  });
}

class AquariumSimEngine {
  String biomeId = 'marine_reef';
  double timeSec = 0;
  List<FishActor> fishes = [];
  List<FoodPellet> pellets = [];
  List<Bubble> bubbles = [];
  List<WaterRipple> ripples = [];
  List<FloatingLotus> lotuses = [];
  List<DriftingMapleLeaf> mapleLeaves = [];
  List<BenthicCrab> crabs = [];
  List<BenthicClam> clams = [];
  SharkActor shark = SharkActor(
    state: 'HIDDEN',
    x: -0.35,
    y: 0.38,
    z: 0.65,
    vx: 0.18,
    vy: 0,
    facingRight: true,
    stateTimer: 0,
    tailPhase: 0,
    mouthOpen: 0,
  );
  WhaleSharkActor whaleShark =
      WhaleSharkActor(active: false, x: -0.4, y: 0.28, facingRight: true, tailPhase: 0);
  double cleanWaveTimer = 0;
  double rainTimer = 0;
  double oxygenBathTimer = 0;
  double waterQuality = 95;
  Map<String, String> placedDecor = {};
  double lastViewportAspect = 1.38;
  double lastViewportWidth = 1280;
  double lastViewportHeight = 720;
  int nowMs = DateTime.now().millisecondsSinceEpoch;

  AquariumSimEngine() {
    _initBenthicAndLotuses();
  }

  void _initBenthicAndLotuses() {
    crabs = [BenthicCrab(0.48, 0.812, 0.64, 0, 0, 0)];
    clams = [BenthicClam(0.39, 0.816, 0, 2.4, true)];
    lotuses = [
      FloatingLotus(baseX: 0.18, baseY: 0.24, x: 0.18, y: 0.24, radiusRatio: 0.08, rotation: 0.4, hasFlower: true, flowerColor: '#F9A8D4', phase: 0.2),
      FloatingLotus(baseX: 0.24, baseY: 0.32, x: 0.24, y: 0.32, radiusRatio: 0.058, rotation: 1.9, hasFlower: false, flowerColor: '#F9A8D4', phase: 1.4),
      FloatingLotus(baseX: 0.54, baseY: 0.17, x: 0.54, y: 0.17, radiusRatio: 0.054, rotation: 2.8, hasFlower: false, flowerColor: '#FFFBEB', phase: 2.6),
      FloatingLotus(baseX: 0.32, baseY: 0.77, x: 0.32, y: 0.77, radiusRatio: 0.076, rotation: 0.9, hasFlower: true, flowerColor: '#FFFBEB', phase: 3.5),
      FloatingLotus(baseX: 0.76, baseY: 0.26, x: 0.76, y: 0.26, radiusRatio: 0.074, rotation: 4.1, hasFlower: true, flowerColor: '#FBCFE8', phase: 4.2),
      FloatingLotus(baseX: 0.82, baseY: 0.74, x: 0.82, y: 0.74, radiusRatio: 0.066, rotation: 5.2, hasFlower: true, flowerColor: '#F9A8D4', phase: 5.0),
    ];
  }

  bool get isTopDown => biomeId == 'koi_pond';

  bool hasDecor(String id) => placedDecor.values.contains(id);

  void syncFromTank(TankBiomeState tank, [int? now]) {
    nowMs = now ?? DateTime.now().millisecondsSinceEpoch;
    final biomeChanged = biomeId != tank.biomeId;
    biomeId = tank.biomeId;
    waterQuality = tank.waterQuality;
    final decorated = <String, String>{};
    tank.placedDecor.forEach((slot, decorId) {
      if (getDecor(decorId) != null) decorated[slot] = decorId;
    });
    placedDecor = decorated;

    if (biomeChanged) {
      fishes = [];
      pellets = [];
      bubbles = [];
      ripples = [];
      mapleLeaves = [];
      shark.state = 'HIDDEN';
      shark.targetFishId = null;
      whaleShark.active = false;
      rainTimer = 0;
      oxygenBathTimer = 0;
    }

    final existingById = {for (final a in fishes) a.entity.id: a};
    final nextList = <FishActor>[];
    for (var idx = 0; idx < tank.fishes.length; idx++) {
      final entity = tank.fishes[idx];
      final prev = existingById[entity.id];
      if (prev != null) {
        prev.entity = entity;
        nextList.add(prev);
      } else {
        nextList.add(_createActor(entity, tank.biomeId, idx, tank.fishes.length));
      }
    }
    fishes = nextList;

    if (biomeId == 'koi_pond' &&
        mapleLeaves.isEmpty &&
        hasDecor('decor_koi_maple_branch')) {
      _spawnMapleLeaf();
    }
  }

  FishActor _createActor(FishEntity entity, String targetBiome,
      [int index = 0, int total = 1]) {
    final spec = getSpecies(entity.speciesId);
    final topDown = targetBiome == 'koi_pond';
    final startX = topDown && total > 1
        ? _clamp(0.1 + ((index + 0.5) / total) * 0.8 + (_raf() - 0.5) * 0.08, 0.08, 0.92)
        : 0.14 + _raf() * 0.72;
    final startY = topDown && total > 1
        ? _clamp(0.22 + (index % 3) * 0.28 + (_raf() - 0.5) * 0.14, 0.16, 0.84)
        : spec.minYRatio + _raf() * max(0.08, spec.maxYRatio - spec.minYRatio);
    final startZ = 0.26 + _raf() * 0.62;
    final facingRight = _raf() < 0.5;
    final heading = topDown ? _raf() * _TWO_PI : (facingRight ? 0.0 : pi);
    final baseSpd = (spec.cruiseSpeed / 480) * (0.85 + _raf() * 0.3);
    final initKoiDepth = index % 3 == 0
        ? 0.08 + _raf() * 0.06
        : index % 3 == 1
            ? 0.22 + _raf() * 0.08
            : 0.38 + _raf() * 0.08;
    final initPropelling = index % 2 == 0;
    final actor = FishActor(
      entity: entity,
      x: startX,
      y: startY,
      z: startZ,
      vx: facingRight ? baseSpd : -baseSpd,
      vy: (_raf() - 0.5) * 0.015,
      vz: (_raf() - 0.5) * 0.02,
      yawRad: facingRight ? 0 : pi,
      yawTurnRate: 0,
      pitchRad: 0,
      rollRad: 0,
      turnDirectionSign: 1,
      yawSquash: 1,
      turnBend: 0,
      tailPhase: _raf() * _TWO_PI,
      pectoralPhase: _raf() * _TWO_PI,
      bobPhase: _raf() * _TWO_PI,
      bobFreq: 1.2 + _raf() * 1.1,
      propulsionTimer: 0.6 + _raf() * 1.6,
      gliding: false,
      verticalDir: 0,
      verticalLockTimer: 1.2,
      depthDir: 0,
      depthLockTimer: 1.2,
      panicTimer: 0,
      panicDepth: 0,
      courtshipTimer: 0,
      eatingTimer: 0,
      curiosityTimer: 0,
      curiosityX: 0.5,
      curiosityY: 0.45,
      anemoneNestTimer: 0,
      bubbleTimer: 2 + _raf() * 5,
      heartTimer: 0,
      facingRight: facingRight,
      screenX: 0,
      screenY: 0,
      screenRadius: 32,
      koiSpeed: 0.055 + _raf() * 0.03,
      koiTurnRate: 0,
      koiDepth: initKoiDepth,
      koiTargetDepth: initKoiDepth,
      koiBeatAmp: 0.85,
      koiBeatHz: 1.05,
      koiGlideEffort: initPropelling ? 0.9 : 0.25,
      koiRhythmTimer: 1.4 + _raf() * 2.2,
      koiPropelling: initPropelling,
      koiWanderTimer: 2,
      koiTargetX: _clamp(startX + (_raf() - 0.5) * 0.35, 0.12, 0.88),
      koiTargetY: 0.18 + _raf() * 0.64,
    );
    for (var i = 0; i < KOI_SPINE_NODES; i++) {
      actor.spineNodeX[i] = startX;
      actor.spineNodeY[i] = startY;
      actor.spineRenderX[i] = startX;
      actor.spineRenderY[i] = startY;
    }
    if (topDown) {
      final aspect = max(0.4, lastViewportAspect);
      final segLen = _koiSegmentLength(actor);
      final ca = cos(heading);
      final sa = sin(heading);
      for (var i = 0; i < KOI_SPINE_NODES; i++) {
        final nx = actor.x - (ca * segLen * i) / aspect;
        final ny = actor.y - sa * segLen * i;
        actor.spineNodeX[i] = nx;
        actor.spineNodeY[i] = ny;
        actor.spineRenderX[i] = nx;
        actor.spineRenderY[i] = ny;
      }
      actor.koiHeading = heading;
    }
    return actor;
  }

  double _koiHeadingOf(FishActor fish) {
    if (fish.koiHeading == null) {
      fish.koiHeading = atan2(
        -(fish.spineNodeY[0] - fish.spineNodeY[1]),
        -((fish.spineNodeX[0] - fish.spineNodeX[1]) * max(0.4, lastViewportAspect)),
      );
    }
    return fish.koiHeading!;
  }

  void _setKoiHeading(FishActor fish, double heading) {
    fish.koiHeading = _wrapAngle(heading);
  }

  double _koiSegmentLength(FishActor actor) {
    final stageScale = LIFE_STAGES[lifeStageOf(actor.entity)]!.sizeMultiplier;
    final spec = getSpecies(actor.entity.speciesId);
    final eff = spec.baseSize * stageScale * (1 - actor.koiDepth * 0.055);
    final totalLen = 0.168 * eff;
    return totalLen / (KOI_SPINE_NODES - 1);
  }

  void dropFood(double normX, double normY, String color, {int count = 5}) {
    final topDown = isTopDown;
    final cx = _clamp(normX, 0.08, 0.92);
    final cy = topDown ? _clamp(normY, 0.1, 0.9) : _clamp(normY, 0.08, 0.45);
    emitRipple(cx, cy, 0.14, 0.12, true);
    for (var i = 0; i < count; i++) {
      final spreadX = (_raf() - 0.5) * 0.08;
      final spreadY = (_raf() - 0.5) * 0.04;
      pellets.add(FoodPellet(
        _clamp(cx + spreadX, 0.06, 0.94),
        _clamp(cy + spreadY, 0.06, 0.9),
        0.34 + _raf() * 0.32,
        (_raf() - 0.5) * 0.015,
        topDown ? (_raf() - 0.5) * 0.01 : 0.055 + _raf() * 0.03,
        color,
        0,
        16,
        true,
      ));
    }
    if (topDown) _disturbLotuses(cx, cy, 0.045);
    for (final crab in crabs) {
      crab.targetX = _clamp(cx + (_raf() - 0.5) * 0.08, 0.18, 0.82);
      crab.pauseTimer = 0;
    }
  }

  void onWaterSwipe(double normX, double normY) {
    final cx = _clamp(normX, 0.05, 0.95);
    final cy = _clamp(normY, 0.05, 0.95);
    emitRipple(cx, cy, 0.1, 0.13, false);
    if (isTopDown) _disturbLotuses(cx, cy, 0.03);
  }

  void triggerCleanWave() {
    cleanWaveTimer = 2.4;
    for (var i = 0; i < 18; i++) {
      bubbles.add(Bubble(
        0.08 + _raf() * 0.84,
        0.75 + _raf() * 0.22,
        0.22 + _raf() * 0.65,
        0.14 + _raf() * 0.12,
        0.004 + _raf() * 0.008,
        _raf() * _TWO_PI,
        0.72,
        false,
        true,
      ));
    }
  }

  void triggerWonderEvent(String eventId) {
    switch (eventId) {
      case 'wonder_shark_prowl':
        if (biomeId == 'marine_reef') {
          final fromLeft = _raf() < 0.5;
          shark.state = 'ENTERING';
          shark.facingRight = fromLeft;
          shark.x = fromLeft ? -0.32 : 1.32;
          shark.y = 0.3 + _raf() * 0.28;
          shark.z = 0.52;
          shark.vx = fromLeft ? 0.16 : -0.16;
          shark.vy = 0;
          shark.stateTimer = 0;
          shark.mouthOpen = 0;
          shark.targetFishId = null;
        }
        break;
      case 'wonder_whale_shark':
        if (biomeId == 'marine_reef') {
          whaleShark.active = true;
          whaleShark.facingRight = _raf() < 0.5;
          whaleShark.x = whaleShark.facingRight ? -0.45 : 1.45;
          whaleShark.y = 0.22 + _raf() * 0.16;
        }
        break;
      case 'wonder_oxygen_pearling':
        oxygenBathTimer = 9;
        break;
      case 'wonder_maple_drift':
        for (var i = 0; i < 4; i++) {
          _spawnMapleLeaf();
        }
        break;
      case 'wonder_courtyard_rain':
        rainTimer = 10;
        break;
    }
  }

  void triggerCourtshipHearts() {
    for (final actor in fishes.take(2)) {
      actor.courtshipTimer = 5.5;
      _emitHeartBubble(actor.x, actor.y, actor.z);
    }
  }

  void tapGlass(double normX, double normY) {
    final x = _clamp(normX, 0.05, 0.95);
    final y = _clamp(normY, 0.1, 0.85);
    emitRipple(x, y, 0.12, 0.15, true);
    for (var i = 0; i < 3; i++) {
      if (bubbles.length >= 46) break;
      bubbles.add(Bubble(
        x + (_raf() - 0.5) * 0.025,
        y + (_raf() - 0.5) * 0.02,
        0.22,
        0.07 + _raf() * 0.06,
        0.0025 + _raf() * 0.0035,
        _raf() * _TWO_PI,
        0.72,
        false,
        true,
      ));
    }
    if (isTopDown) {
      for (final koi in fishes) {
        if (_hypot(koi.x - x, koi.y - y) < 0.35) {
          koi.koiTargetX = _clamp(x + (_raf() - 0.5) * 0.08, 0.12, 0.88);
          koi.koiTargetY = _clamp(y + (_raf() - 0.5) * 0.08, 0.12, 0.88);
          koi.koiWanderTimer = 2.6;
        }
      }
      return;
    }
    for (final actor in fishes) {
      final spec = getSpecies(actor.entity.speciesId);
      if (spec.isJelly || spec.shape == 'CRAB') continue;
      final d = _hypot(actor.x - x, actor.y - y);
      if (d > 0.42) continue;
      final isTimid = spec.shape == 'TETRA' ||
          spec.shape == 'SHRIMP' ||
          spec.id == 'marine_firefish' ||
          spec.id == 'marine_royal_gramma';
      if (isTimid) {
        actor.panicTimer = 1.05;
        final dx = actor.x - x;
        final dy = actor.y - y;
        final inv = 1 / max(0.03, d);
        actor.vx = dx * inv * 0.14;
        actor.vy = dy * inv * 0.06;
        actor.yawRad = atan2(actor.vy, actor.vx);
      } else {
        actor.curiosityTimer = 2.5 + _raf() * 1.1;
        actor.curiosityX = _clamp(x + (_raf() - 0.5) * 0.06, 0.1, 0.9);
        actor.curiosityY =
            _clamp(y + (_raf() - 0.5) * 0.05, spec.minYRatio, spec.maxYRatio);
        actor.gliding = false;
      }
    }
  }

  FishActor? hitTestFish(double screenX, double screenY) {
    FishActor? best;
    var bestDist = double.infinity;
    for (final fish in fishes) {
      final d = _hypot(screenX - fish.screenX, screenY - fish.screenY);
      final hitRadius = max(fish.screenRadius * 1.25, 44.0);
      if (d <= hitRadius && d < bestDist) {
        bestDist = d;
        best = fish;
      }
    }
    return best;
  }

  void step(double dtRaw, double viewportWidth, double viewportHeight, [int? now]) {
    final dt = _clamp(dtRaw, 0.001, 0.05);
    timeSec += dt;
    nowMs = now ?? DateTime.now().millisecondsSinceEpoch;
    if (viewportWidth > 1 && viewportHeight > 1) {
      lastViewportAspect = viewportWidth / viewportHeight;
      lastViewportWidth = viewportWidth;
      lastViewportHeight = viewportHeight;
    }

    if (cleanWaveTimer > 0) cleanWaveTimer = max(0, cleanWaveTimer - dt);
    if (rainTimer > 0) {
      rainTimer = max(0, rainTimer - dt);
      if (_raf() < dt * 4.8) {
        emitRipple(
          0.08 + _raf() * 0.84,
          0.08 + _raf() * 0.84,
          0.075 + _raf() * 0.055,
          0.11,
          _raf() < 0.45,
        );
      }
    }
    if (oxygenBathTimer > 0) {
      oxygenBathTimer = max(0, oxygenBathTimer - dt);
      if (_raf() < dt * 16) {
        bubbles.add(Bubble(
          0.1 + _raf() * 0.8,
          0.68 + _raf() * 0.24,
          0.22 + _raf() * 0.65,
          0.09 + _raf() * 0.09,
          0.0025 + _raf() * 0.0045,
          _raf() * _TWO_PI,
          0.82,
          false,
          true,
        ));
      }
    }

    _updatePellets(dt);
    _updateBubbles(dt);
    _updateRipples(dt);

    if (isTopDown) {
      _stepKoiPond(dt);
    } else {
      _stepSideViewTank(dt);
    }
  }

  /* ─────────────────────────── 平视缸仿真 ─────────────────────────── */

  void _stepSideViewTank(double dt) {
    _updateShark(dt);
    _updateWhaleShark(dt);
    _updateBenthic(dt);
    _spawnDecorAmbientBubbles(dt);

    final fishesList = fishes;
    for (var i = 0; i < fishesList.length; i++) {
      final fish = fishesList[i];
      final spec = getSpecies(fish.entity.speciesId);
      final sickFactor = fish.entity.illnessId != 'none' ? 0.48 : 1.0;
      final stage = lifeStageOf(fish.entity);
      final stageFactor = stage == 'FRY' ? 0.82 : stage == 'ELDER' ? 0.72 : 1.0;
      final baseSpeed = (spec.cruiseSpeed / 460) * sickFactor * stageFactor;

      if (fish.panicTimer > 0) fish.panicTimer = max(0, fish.panicTimer - dt);
      if (fish.courtshipTimer > 0) {
        fish.courtshipTimer = max(0, fish.courtshipTimer - dt);
        fish.heartTimer -= dt;
        if (fish.heartTimer <= 0) {
          fish.heartTimer = 0.9;
          _emitHeartBubble(fish.x, fish.y - 0.03, fish.z);
        }
      }
      if (fish.eatingTimer > 0) fish.eatingTimer = max(0, fish.eatingTimer - dt);
      if (fish.curiosityTimer > 0) fish.curiosityTimer = max(0, fish.curiosityTimer - dt);
      if (fish.anemoneNestTimer > 0) {
        fish.anemoneNestTimer = max(0, fish.anemoneNestTimer - dt);
      }

      // 月光水母：脉冲上浮 / 缓降
      if (spec.isJelly) {
        fish.tailPhase = (fish.tailPhase + dt * 2.4) % _TWO_PI;
        final pulse = max(0.0, sin(fish.tailPhase));
        final targetVy = -0.028 * pulse + 0.011;
        fish.vy += (targetVy - fish.vy) * min(1, dt * 3.5);
        fish.vx += (sin(timeSec * 0.45 + fish.bobPhase) * 0.018 - fish.vx) * min(1, dt * 1.5);
        fish.x = _clamp(fish.x + fish.vx * dt, 0.1, 0.9);
        fish.y = _clamp(fish.y + fish.vy * dt, 0.14, 0.72);
        fish.z = _clamp(fish.z + sin(timeSec * 0.3 + fish.bobPhase) * 0.006 * dt, 0.24, 0.82);
        continue;
      }

      // 珊瑚红礁蟹：白沙道横行
      if (spec.shape == 'CRAB') {
        fish.propulsionTimer -= dt;
        final sharkNear = biomeId == 'marine_reef' &&
            shark.state != 'HIDDEN' &&
            (shark.x - fish.x).abs() < 0.2;
        if (sharkNear) {
          fish.panicTimer = 1.6;
          fish.gliding = false;
          fish.vx = (fish.x < shark.x ? -1 : 1) * 0.085;
        } else if (fish.propulsionTimer <= 0) {
          fish.gliding = !fish.gliding;
          fish.propulsionTimer =
              fish.gliding ? 1.5 + _raf() * 2.4 : 1.2 + _raf() * 2.1;
          if (!fish.gliding) {
            final dir = fish.x < 0.5
                ? 1.0
                : fish.x > 0.74
                    ? -1.0
                    : (_raf() < 0.5 ? 1.0 : -1.0);
            fish.vx = dir * (0.018 + _raf() * 0.015);
          }
        }
        final moveVx = fish.gliding && fish.panicTimer <= 0 ? 0.0 : fish.vx;
        fish.x = _clamp(fish.x + moveVx * dt, 0.47, 0.78);
        final centerBias = (fish.x - 0.56).abs();
        final targetSandY = 0.812 - centerBias * 0.018 + (fish.z - 0.5) * 0.01;
        fish.y += (targetSandY - fish.y) * min(1, dt * 5);
        fish.vy = 0;
        fish.z = _clamp(fish.z, 0.28, 0.42);
        fish.yawSquash = 1;
        fish.facingRight = moveVx >= 0 ? fish.facingRight : false;
        if (moveVx.abs() > 0.002) {
          fish.tailPhase = (fish.tailPhase + dt * moveVx.abs() * 185) % _TWO_PI;
        }
        continue;
      }

      // 虾类：贴底慢爬 + 偶发轻弹
      if (spec.shape == 'SHRIMP') {
        fish.propulsionTimer -= dt;
        FoodPellet? targetFood;
        var bestD = 0.35;
        for (final p in pellets) {
          if (!p.active || p.y < 0.48) continue;
          final d = _hypot(p.x - fish.x, p.y - fish.y);
          if (d < bestD) {
            bestD = d;
            targetFood = p;
          }
        }
        if (targetFood != null && fish.entity.illnessId == 'none') {
          final dx = targetFood.x - fish.x;
          final dy = targetFood.y - fish.y;
          final d = max(0.01, _hypot(dx, dy));
          fish.vx += ((dx / d) * 0.085 - fish.vx) * min(1, dt * 5);
          fish.vy += ((dy / d) * 0.065 - fish.vy) * min(1, dt * 5);
          if (d < 0.032) {
            targetFood.active = false;
            fish.eatingTimer = 0.6;
          }
        } else {
          if (fish.propulsionTimer <= 0) {
            final modeRoll = _raf();
            fish.gliding = modeRoll < 0.42;
            fish.propulsionTimer =
                fish.gliding ? 1.5 + _raf() * 2.5 : 1.2 + _raf() * 2.0;
            if (!fish.gliding) {
              final dir = fish.x < 0.14
                  ? 1.0
                  : fish.x > 0.86
                      ? -1.0
                      : (_raf() < 0.5 ? 1.0 : -1.0);
              final hop = modeRoll > 0.9;
              fish.vx = dir * (hop ? 0.052 : 0.024);
              fish.vy = hop ? -0.026 : (_raf() - 0.5) * 0.005;
            }
          }
          final baseRestY = biomeId == 'marine_reef' ? 0.808 : 0.794;
          if (fish.gliding) {
            fish.vx *= 0.88;
            final restY = baseRestY + (fish.z - 0.5) * 0.014 + sin(fish.bobPhase) * 0.004;
            fish.vy += ((restY - fish.y) * 2.8 - fish.vy) * min(1, dt * 4);
          } else if (fish.y < baseRestY - 0.01) {
            fish.vy += 0.042 * dt;
          } else {
            fish.vy += ((baseRestY - fish.y) * 2.4 - fish.vy) * min(1, dt * 4);
          }
        }
        final wantVx = fish.vx;
        final wantSpeed = wantVx.abs();
        if (wantSpeed > 0.005 && !fish.gliding) {
          final curXDir = cos(fish.yawRad);
          final wantRev = wantVx * curXDir < -0.0001;
          double steerZ;
          if (wantRev) {
            final sign = fish.z < 0.48 ? -1.0 : 1.0;
            fish.turnDirectionSign = sign;
            steerZ = -sign * max(wantSpeed * 0.9, 0.032);
          } else {
            steerZ = fish.vz * 0.45;
          }
          final targetYaw = atan2(-steerZ * 1.3, wantVx);
          final yErr = _wrapAngle(targetYaw - fish.yawRad);
          final rate = _clamp(yErr * 3.8, -3, 3);
          fish.yawTurnRate += (rate - fish.yawTurnRate) * min(1, dt * 7.5);
          fish.yawRad = _wrapAngle(fish.yawRad + fish.yawTurnRate * dt);
          final moveSpd = _clamp(wantSpeed, 0.015, 0.068);
          final actualVx = cos(fish.yawRad) * moveSpd;
          fish.vz = -sin(fish.yawRad) * moveSpd * 0.52;
          fish.x = _clamp(fish.x + actualVx * dt, 0.06, 0.94);
        } else {
          fish.yawTurnRate *= 0.82;
          fish.vz *= 0.84;
          fish.x = _clamp(fish.x + fish.vx * dt, 0.06, 0.94);
        }
        final grazingPitch = fish.gliding
            ? -0.11
            : _clamp(-atan2(fish.vy, max(0.08, wantSpeed)), -0.09, 0.09);
        fish.pitchRad += (grazingPitch - fish.pitchRad) * min(1, dt * 4.5);
        fish.rollRad +=
            (_clamp(-fish.yawTurnRate * 0.03, -0.08, 0.08) - fish.rollRad) *
                min(1, dt * 6);
        fish.facingRight = cos(fish.yawRad) >= 0;
        fish.yawSquash = 0.34 + 0.66 * cos(fish.yawRad).abs();
        final maxShrimpY = biomeId == 'marine_reef' ? 0.82 : 0.806;
        fish.y = _clamp(fish.y + fish.vy * dt, 0.71, maxShrimpY);
        var shrimpAvoidZ = _computeHardscapeAvoidZ(fish.x, fish.y, fish.z);
        for (final crab in crabs) {
          if ((fish.x - crab.x).abs() < 0.075 &&
              (fish.z - 0.34).abs() < 0.14) {
            shrimpAvoidZ += 0.24;
          }
        }
        fish.z = _clamp(fish.z + (fish.vz + shrimpAvoidZ) * dt, 0.26, 0.86);
        fish.tailPhase =
            (fish.tailPhase + dt * _TWO_PI * (fish.gliding ? 0.7 : 2.2)) % _TWO_PI;
        fish.pectoralPhase =
            (fish.pectoralPhase + dt * _TWO_PI * (fish.gliding ? 2.2 : 4.2)) % _TWO_PI;
        continue;
      }

      // 普通游鱼：推进 / 滑行节拍
      final prevGliding = fish.gliding;
      fish.propulsionTimer -= dt;
      if (fish.propulsionTimer <= 0) {
        fish.gliding = !fish.gliding;
        fish.propulsionTimer =
            fish.gliding ? 0.75 + _raf() * 1.25 : 0.95 + _raf() * 1.5;
        if (prevGliding && !fish.gliding && bubbles.length < 42 && _raf() < 0.38) {
          bubbles.add(Bubble(
            fish.x + (fish.facingRight ? -0.032 : 0.032),
            fish.y + 0.005,
            fish.z,
            0.045,
            0.002,
            _raf() * _TWO_PI,
            0.48,
            false,
            true,
          ));
        }
      }
      final cadenceMult =
          fish.panicTimer > 0 ? 2.35 : fish.gliding ? 0.58 : 1.12;

      // 寻找最近鱼粮
      FoodPellet? targetPellet;
      var minPelletDist = 0.48;
      for (final p in pellets) {
        if (!p.active) continue;
        final d = _hypot(p.x - fish.x, p.y - fish.y);
        if (d < minPelletDist) {
          minPelletDist = d;
          targetPellet = p;
        }
      }

      // Boids 群游编队与分离
      var sepX = 0.0;
      var sepY = 0.0;
      var sepZ = 0.0;
      var aliX = 0.0;
      var aliY = 0.0;
      var aliZ = 0.0;
      var cohX = 0.0;
      var cohY = 0.0;
      var cohZ = 0.0;
      var schoolNeighbors = 0;
      for (var j = 0; j < fishesList.length; j++) {
        if (i == j) continue;
        final other = fishesList[j];
        if (getSpecies(other.entity.speciesId).isJelly) continue;
        final dx = fish.x - other.x;
        final dy = fish.y - other.y;
        final dz = (fish.z - other.z) * 0.45;
        final distSq = dx * dx + dy * dy;
        final dist3DSq = distSq + dz * dz;
        if (dist3DSq < 0.011 && dist3DSq > 1e-6) {
          final d3 = sqrt(dist3DSq);
          final inv = 1 / d3;
          final strength = (0.105 - d3) / 0.105;
          sepX += dx * inv * strength * 0.095;
          sepY += dy * inv * strength * 0.065;
          final zDir = (fish.z - other.z).abs() < 0.015
              ? (i < j ? -1.0 : 1.0)
              : (fish.z - other.z).sign;
          sepZ += zDir * strength * 0.14;
        }
        if (spec.schooling &&
            other.entity.speciesId == fish.entity.speciesId &&
            distSq < 0.18) {
          aliX += other.vx;
          aliY += other.vy;
          aliZ += other.vz;
          cohX += other.x;
          cohY += other.y;
          cohZ += other.z;
          schoolNeighbors++;
        }
      }

      var desiredVx = fish.vx;
      var desiredVy = fish.vy;
      var desiredVz = fish.vz;

      // 大白鲨警戒 + 恐慌传播
      var fleeingShark = false;
      if (biomeId == 'marine_reef' && shark.state != 'HIDDEN') {
        final predictX = shark.x + shark.vx * 0.45;
        final dx = fish.x - predictX;
        final dy = fish.y - shark.y;
        final dist = _hypot(dx, dy);
        if (dist < 0.28) {
          fleeingShark = true;
          fish.panicTimer = 1.6;
          fish.panicDepth = 0;
          final inv = 1 / max(0.02, dist);
          desiredVx = dx * inv * baseSpeed * 2.5;
          desiredVy = (dy >= 0 ? 1 : -1) * baseSpeed * 1.35 + dy * inv * 0.04;
          desiredVz = fish.z < 0.65 ? 0.14 : -0.06;
          for (final other in fishesList) {
            if (identical(other, fish) ||
                getSpecies(other.entity.speciesId).isJelly) {
              continue;
            }
            if (_hypot(other.x - fish.x, other.y - fish.y) < 0.16 &&
                other.panicTimer < 0.8) {
              other.panicTimer = 1.2;
              other.panicDepth = 1;
            }
          }
        }
      }

      if (!fleeingShark &&
          targetPellet != null &&
          fish.entity.illnessId == 'none') {
        final dx = targetPellet.x - fish.x;
        final dy = targetPellet.y - fish.y;
        final dist = max(0.005, _hypot(dx, dy));
        final chaseSpeed = baseSpeed * 1.85;
        desiredVx = (dx / dist) * chaseSpeed;
        desiredVy = (dy / dist) * chaseSpeed;
        desiredVz = (targetPellet.z - fish.z) * 1.4;
        if (dist < 0.034) {
          targetPellet.active = false;
          fish.eatingTimer = 0.65;
          bubbles.add(Bubble(
            fish.x + (fish.facingRight ? 0.02 : -0.02),
            fish.y - 0.01,
            fish.z,
            0.09,
            0.0038,
            _raf() * _TWO_PI,
            0.72,
            false,
            true,
          ));
        }
      } else if (!fleeingShark &&
          fish.curiosityTimer > 0 &&
          fish.entity.illnessId == 'none') {
        final dx = fish.curiosityX - fish.x;
        final dy = fish.curiosityY - fish.y;
        final dist = max(0.01, _hypot(dx, dy));
        final approachSpeed = dist > 0.055 ? baseSpeed * 1.25 : baseSpeed * 0.35;
        desiredVx = (dx / dist) * approachSpeed;
        desiredVy = (dy / dist) * approachSpeed * 0.72;
        desiredVz = (0.24 - fish.z) * 1.2;
      } else if (!fleeingShark) {
        // 小丑鱼依偎海葵
        if (biomeId == 'marine_reef' &&
            spec.id == 'marine_clownfish' &&
            fish.entity.illnessId == 'none' &&
            fish.anemoneNestTimer <= 0 &&
            (fish.x - 0.382).abs() < 0.22 &&
            _raf() < dt * 0.14) {
          fish.anemoneNestTimer = 3.4 + _raf() * 1.6;
        }
        if (fish.anemoneNestTimer > 0) {
          final targetAx = 0.382 + sin(timeSec * 1.4 + fish.bobPhase) * 0.024;
          final targetAy = 0.705 + cos(timeSec * 1.1 + fish.bobPhase) * 0.014;
          final dx = targetAx - fish.x;
          final dy = targetAy - fish.y;
          final d = max(0.01, _hypot(dx, dy));
          final spd = d > 0.04 ? baseSpeed * 0.85 : baseSpeed * 0.32;
          desiredVx = (dx / d) * spd;
          desiredVy = (dy / d) * spd;
          desiredVz = (0.54 - fish.z) * 1.2;
        } else {
          fish.verticalLockTimer -= dt;
          if (fish.verticalLockTimer <= 0) {
            fish.verticalLockTimer = _FREE_SWIM_DIR_HOLD_SEC + _raf() * 1.6;
            fish.verticalDir = fish.y < spec.minYRatio + 0.05
                ? 1
                : fish.y > spec.maxYRatio - 0.05
                    ? -1
                    : _randInt(-1, 1).toDouble();
          }
          fish.depthLockTimer -= dt;
          if (fish.depthLockTimer <= 0) {
            fish.depthLockTimer = _FREE_SWIM_DIR_HOLD_SEC + _raf() * 1.8;
            fish.depthDir = fish.z < 0.28
                ? 1
                : fish.z > 0.82
                    ? -1
                    : _randInt(-1, 1).toDouble();
          }
          final dirX = cos(fish.yawRad) >= 0 ? 1.0 : -1.0;
          final isGracefulTall =
              spec.shape == 'ANGELFISH' || spec.shape == 'DISCUS';
          final isLevelCruiser = isGracefulTall || spec.id == 'fresh_neon_tetra';
          final verticalFactor = isLevelCruiser ? 0.13 : 0.24;
          desiredVx = dirX * baseSpeed * cadenceMult + sepX;
          desiredVy = fish.verticalDir * baseSpeed * verticalFactor +
              sepY +
              sin(timeSec * fish.bobFreq + fish.bobPhase) *
                  (isLevelCruiser ? 0.004 : 0.008);
          desiredVz = fish.depthDir * 0.045 +
              sepZ +
              _computeHardscapeAvoidZ(fish.x, fish.y, fish.z);

          if (schoolNeighbors > 0) {
            final alignW = spec.id == 'fresh_neon_tetra'
                ? 0.68
                : spec.id == 'fresh_panda_cory' || spec.id == 'fresh_guppy'
                    ? 0.48
                    : spec.id == 'fresh_discus'
                        ? 0.28
                        : 0.36;
            final cohW = spec.id == 'fresh_neon_tetra'
                ? 0.38
                : spec.id == 'fresh_panda_cory' || spec.id == 'fresh_guppy'
                    ? 0.28
                    : spec.id == 'fresh_discus'
                        ? 0.16
                        : 0.2;
            final avgVx = aliX / schoolNeighbors;
            final avgVy = aliY / schoolNeighbors;
            final avgVz = aliZ / schoolNeighbors;
            final avgX = cohX / schoolNeighbors;
            final avgY = cohY / schoolNeighbors;
            final avgZ = cohZ / schoolNeighbors;
            desiredVx += (avgVx - fish.vx) * alignW + (avgX - fish.x) * cohW;
            desiredVy +=
                (avgVy - fish.vy) * alignW + (avgY - fish.y) * (cohW * 0.85);
            desiredVz +=
                (avgVz - fish.vz) * alignW + (avgZ - fish.z) * (cohW * 0.75);
          }
          if (fish.x < 0.11) desiredVx = (baseSpeed * 1.15).abs();
          if (fish.x > 0.89) desiredVx = -(baseSpeed * 1.15).abs();
        }
      }

      // 真 3D 360° 连续弧线转向动力学
      final urgentTurn = fleeingShark || targetPellet != null;
      final curDirX = cos(fish.yawRad);
      final reversingX = desiredVx * curDirX < -0.0002 &&
          desiredVx.abs() > 0.008;
      double steerVz;
      if (reversingX) {
        final prefSign = fish.z < 0.48
            ? -1.0
            : fish.z > 0.58
                ? 1.0
                : fish.turnDirectionSign;
        fish.turnDirectionSign = prefSign;
        steerVz = -prefSign * max(desiredVx.abs() * 0.85, 0.045);
      } else {
        steerVz = desiredVz;
      }
      final targetYaw = atan2(-steerVz * 1.35, desiredVx);
      final yawErr = _wrapAngle(targetYaw - fish.yawRad);
      final maxYawRate =
          urgentTurn ? 5.4 : _clamp(3.4 - spec.baseSize * 0.65, 2.1, 3.3);
      final desiredYawRate = _clamp(yawErr * 3.8, -maxYawRate, maxYawRate);
      fish.yawTurnRate += (desiredYawRate - fish.yawTurnRate) * min(1, dt * 7.5);
      fish.yawRad = _wrapAngle(fish.yawRad + fish.yawTurnRate * dt);

      final targetHorizSpeed = _clamp(
        _hypot(desiredVx, desiredVz),
        baseSpeed * 0.45,
        baseSpeed * (urgentTurn ? 2.2 : 1.35),
      );
      final turnSlowdown =
          1 - _clamp(fish.yawTurnRate.abs() / maxYawRate, 0, 1) * 0.22;
      final curHorizSpeed = _hypot(fish.vx, fish.vz);
      final nextHorizSpeed = curHorizSpeed +
          (targetHorizSpeed * turnSlowdown - curHorizSpeed) *
              min(1, dt * (urgentTurn ? 5.5 : 2.6));
      fish.vx = cos(fish.yawRad) * nextHorizSpeed;
      fish.vz = -sin(fish.yawRad) * nextHorizSpeed * 0.65;

      final accelY = urgentTurn ? 5.5 : 2.4;
      fish.vy += (desiredVy - fish.vy) * min(1, dt * accelY);

      final isTallGraceful =
          spec.shape == 'ANGELFISH' || spec.shape == 'DISCUS';
      final isTangShape = spec.shape == 'TANG';
      final maxPitchDeg = isTallGraceful
          ? 5.5
          : spec.id == 'fresh_neon_tetra'
              ? 7
              : spec.id == 'fresh_guppy'
                  ? 8.5
                  : isTangShape
                      ? 10
                      : 15;
      final maxPitchRad = maxPitchDeg * (pi / 180);
      final targetPitch = _clamp(
          -atan2(fish.vy, max(0.035, nextHorizSpeed)), -maxPitchRad, maxPitchRad);
      fish.pitchRad += (targetPitch - fish.pitchRad) * min(1, dt * 5);
      final targetRoll = _clamp(
        -fish.yawTurnRate * (isTallGraceful || isTangShape ? 0.065 : 0.085),
        -0.22,
        0.22,
      );
      fish.rollRad += (targetRoll - fish.rollRad) * min(1, dt * 6);

      fish.facingRight = cos(fish.yawRad) >= 0;
      fish.yawSquash = 0.34 + 0.66 * cos(fish.yawRad).abs();
      fish.turnBend = sin(fish.yawRad).abs();

      fish.x = _clamp(fish.x + fish.vx * dt, 0.05, 0.95);
      fish.y = _clamp(fish.y + fish.vy * dt, max(0.14, spec.minYRatio),
          min(0.76, spec.maxYRatio));
      fish.z = _clamp(fish.z + fish.vz * dt, 0.2, 0.9);

      final speedMag = _hypot(fish.vx, fish.vy);
      final turnBoostHz = fish.yawTurnRate.abs() * 0.32;
      final gracefulHzScale = isTallGraceful ? 0.78 : isTangShape ? 0.84 : 1.0;
      final tailHz = (1.45 + speedMag * 16.5 + turnBoostHz) *
          gracefulHzScale *
          (fish.gliding ? 0.56 : 1);
      fish.tailPhase =
          (fish.tailPhase + dt * _TWO_PI * tailHz) % _TWO_PI;
      fish.pectoralPhase = (fish.pectoralPhase +
              dt * _TWO_PI * (fish.gliding ? 2.9 : 2.1)) %
          _TWO_PI;

      fish.bubbleTimer -= dt;
      if (fish.bubbleTimer <= 0) {
        fish.bubbleTimer = 4.5 + _raf() * 7.5;
        if (fish.y < 0.76) {
          bubbles.add(Bubble(
            fish.x + (fish.facingRight ? 0.018 : -0.018),
            fish.y - 0.008,
            fish.z,
            0.075 + _raf() * 0.04,
            0.003 + _raf() * 0.003,
            _raf() * _TWO_PI,
            0.65,
            false,
            true,
          ));
        }
      }
    }
  }

  void _updateShark(double dt) {
    final sh = shark;
    if (sh.state == 'HIDDEN') return;
    sh.stateTimer += dt;
    final speedMag = _hypot(sh.vx, sh.vy);
    sh.tailPhase = (sh.tailPhase + dt * _TWO_PI * (1.2 + speedMag * 5)) % _TWO_PI;
    switch (sh.state) {
      case 'ENTERING':
        sh.x += sh.vx * dt;
        sh.y += sin(timeSec * 1.4) * 0.015 * dt;
        if ((sh.facingRight && sh.x > 0.16) ||
            (!sh.facingRight && sh.x < 0.84)) {
          sh.state = 'CRUISING';
          sh.stateTimer = 0;
        }
        break;
      case 'CRUISING':
        sh.x += sh.vx * dt;
        sh.y = _clamp(sh.y + sin(timeSec * 1.2) * 0.025 * dt, 0.2, 0.68);
        if (sh.stateTimer > 1.8) {
          final target = fishes.where((f) => !getSpecies(f.entity.speciesId).isJelly);
          if (target.isNotEmpty) {
            sh.targetFishId = target.first.entity.id;
            sh.state = 'STALKING';
            sh.stateTimer = 0;
          }
        }
        if (sh.x < -0.25 || sh.x > 1.25) sh.state = 'LEAVING';
        break;
      case 'STALKING':
        final preyList = fishes.where((f) => f.entity.id == sh.targetFishId);
        if (preyList.isNotEmpty) {
          final prey = preyList.first;
          final dx = prey.x - sh.x;
          final dy = prey.y - sh.y;
          final d = max(0.02, _hypot(dx, dy));
          sh.vx += ((dx / d) * 0.22 - sh.vx) * min(1, dt * 3);
          sh.vy += ((dy / d) * 0.14 - sh.vy) * min(1, dt * 3);
          sh.facingRight = sh.vx >= 0;
          sh.x += sh.vx * dt;
          sh.y = _clamp(sh.y + sh.vy * dt, 0.18, 0.7);
          if (d < 0.22 || sh.stateTimer > 2.2) {
            sh.state = 'LUNGING';
            sh.stateTimer = 0;
          }
        } else {
          sh.state = 'LEAVING';
        }
        break;
      case 'LUNGING':
        sh.mouthOpen = min(1, sh.mouthOpen + dt * 6);
        sh.x += sh.vx * 1.75 * dt;
        sh.y = _clamp(sh.y + sh.vy * 1.3 * dt, 0.18, 0.72);
        if (sh.stateTimer > 0.75) {
          sh.state = 'SHAKING';
          sh.stateTimer = 0;
          emitRipple(
              _clamp(sh.x, 0.1, 0.9), _clamp(sh.y, 0.15, 0.8), 0.18, 0.22, true);
        }
        break;
      case 'SHAKING':
        sh.mouthOpen = max(0, sh.mouthOpen - dt * 3.5);
        sh.x += sh.vx * 0.7 * dt;
        sh.y += sin(timeSec * 16) * 0.03 * dt;
        if (sh.stateTimer > 1.1) {
          sh.state = 'LEAVING';
          sh.stateTimer = 0;
          sh.vx = sh.facingRight ? 0.22 : -0.22;
          sh.vy = -0.02;
        }
        break;
      case 'LEAVING':
        sh.mouthOpen = max(0, sh.mouthOpen - dt * 4);
        sh.x += sh.vx * dt;
        sh.y += sh.vy * dt;
        if (sh.x < -0.45 || sh.x > 1.45) sh.state = 'HIDDEN';
        break;
    }
  }

  void _updateWhaleShark(double dt) {
    final ws = whaleShark;
    if (!ws.active) return;
    ws.tailPhase = (ws.tailPhase + dt * 2.2) % _TWO_PI;
    ws.x += (ws.facingRight ? 0.055 : -0.055) * dt;
    ws.y += sin(timeSec * 0.7) * 0.008 * dt;
    if (ws.x < -0.6 || ws.x > 1.6) ws.active = false;
  }

  double _computeHardscapeAvoidZ(double x, double y, double z) {
    if (placedDecor.isEmpty || y < 0.5) return 0;
    final isMarine = biomeId == 'marine_reef';
    const marineCoords = {
      'back_left': [0.36, 0.796, 0.64],
      'back_center': [0.51, 0.788, 0.72],
      'back_right': [0.65, 0.794, 0.62],
      'front_left': [0.41, 0.81, 0.48],
      'front_right': [0.6, 0.808, 0.46],
    };
    const freshCoords = {
      'back_left': [0.36, 0.798, 0.6],
      'back_center': [0.51, 0.788, 0.7],
      'back_right': [0.65, 0.796, 0.62],
      'front_left': [0.41, 0.812, 0.48],
      'front_right': [0.6, 0.81, 0.48],
    };
    var pushZ = 0.0;
    placedDecor.forEach((slotId, decorId) {
      final decor = getDecor(decorId);
      if (decor == null) return;
      final c = (isMarine ? marineCoords : freshCoords)[slotId];
      if (c == null) return;
      final px = c[0];
      final pyBot = c[1];
      final pz = c[2];
      final halfW = decor.id.contains('driftwood') || decor.id.contains('arch')
          ? 0.068
          : 0.055;
      final topY = pyBot - 0.24;
      if ((x - px).abs() < halfW && y >= topY && y <= pyBot + 0.04) {
        final dz = z - pz;
        if (dz.abs() < 0.14) {
          final dir = dz < 0 || pz > 0.64 ? -1.0 : 1.0;
          final strength = (0.14 - dz.abs()) / 0.14;
          pushZ += dir * strength * 0.26;
        }
      }
    });
    return pushZ;
  }

  void _updateBenthic(double dt) {
    if (biomeId != 'marine_reef') return;
    for (final crab in crabs) {
      if (crab.scaredTimer > 0) crab.scaredTimer = max(0, crab.scaredTimer - dt);
      if (shark.state != 'HIDDEN' && (shark.x - crab.x).abs() < 0.2) {
        crab.scaredTimer = 1.4;
        crab.targetX = crab.x < shark.x ? 0.47 : 0.78;
        crab.pauseTimer = 0;
      }
      if (crab.pauseTimer > 0) {
        crab.pauseTimer -= dt;
      } else {
        final dx = crab.targetX - crab.x;
        if (dx.abs() < 0.02) {
          crab.pauseTimer = 1.8 + _raf() * 3.0;
          crab.targetX = 0.48 + _raf() * 0.28;
        } else {
          final spd = crab.scaredTimer > 0 ? 0.08 : 0.02;
          final stepX = dx.sign * spd * dt;
          crab.x = _clamp(crab.x + stepX, 0.47, 0.78);
          crab.y = 0.816 - (crab.x - 0.58).abs() * 0.022;
          crab.legPhase = (crab.legPhase + stepX.abs() * 115) % _TWO_PI;
        }
      }
    }
    for (final clam in clams) {
      clam.phaseTimer -= dt;
      if (clam.phaseTimer <= 0) {
        clam.opening = !clam.opening;
        clam.phaseTimer =
            clam.opening ? 2.2 + _raf() * 1.5 : 3.5 + _raf() * 3.0;
        if (clam.opening) {
          for (var i = 0; i < 2; i++) {
            bubbles.add(Bubble(
              clam.x + (_raf() - 0.5) * 0.015,
              clam.y - 0.018,
              0.42,
              0.085 + _raf() * 0.04,
              0.0035 + _raf() * 0.003,
              _raf() * _TWO_PI,
              0.72,
              false,
              true,
            ));
          }
        }
      }
      final targetOpen = clam.opening ? 1.0 : 0.0;
      clam.openAmount += (targetOpen - clam.openAmount) * min(1, dt * 3.2);
    }
  }

  void _spawnDecorAmbientBubbles(double dt) {
    final hasOxygenDecor = hasDecor('decor_marine_volcano') ||
        hasDecor('decor_fresh_airstone') ||
        hasDecor('decor_marine_pearl_clam');
    final rate = hasOxygenDecor ? 5.5 : 1.5;
    if (_raf() < dt * rate) {
      final bx = hasDecor('decor_fresh_airstone')
          ? 0.8 + (_raf() - 0.5) * 0.05
          : hasDecor('decor_marine_volcano')
              ? 0.5 + (_raf() - 0.5) * 0.05
              : 0.14 + _raf() * 0.72;
      bubbles.add(Bubble(
        bx,
        0.86,
        0.35 + _raf() * 0.4,
        0.09 + _raf() * 0.07,
        0.0028 + _raf() * 0.0045,
        _raf() * _TWO_PI,
        0.72,
        false,
        true,
      ));
    }
  }

  /* ─────────────────────────── 中式锦鲤池仿真 ─────────────────────────── */

  void _stepKoiPond(double dt) {
    // 睡莲荷叶阻尼回弹
    for (final lotus in lotuses) {
      const springK = 14.0;
      const damping = 4.2;
      lotus.velX += (-springK * lotus.offsetX - damping * lotus.velX) * dt;
      lotus.velY += (-springK * lotus.offsetY - damping * lotus.velY) * dt;
      lotus.offsetX = _clamp(lotus.offsetX + lotus.velX * dt, -0.045, 0.045);
      lotus.offsetY = _clamp(lotus.offsetY + lotus.velY * dt, -0.045, 0.045);
      lotus.x = lotus.baseX +
          lotus.offsetX +
          cos(timeSec * 0.55 + lotus.phase) * 0.005;
      lotus.y = lotus.baseY +
          lotus.offsetY +
          sin(timeSec * 0.45 + lotus.phase) * 0.004;
    }

    // 漂浮红枫叶
    for (final leaf in mapleLeaves) {
      leaf.age += dt;
      leaf.x += (leaf.vx + sin(timeSec * 0.8 + leaf.rotation) * 0.006) * dt;
      leaf.y += leaf.vy * dt;
      leaf.rotation += leaf.vRot * dt;
      if (leaf.age > leaf.maxAge ||
          leaf.x < -0.1 ||
          leaf.x > 1.1 ||
          leaf.y < -0.1 ||
          leaf.y > 1.1) {
        leaf.active = false;
      }
    }
    mapleLeaves.removeWhere((l) => !l.active);
    if (hasDecor('decor_koi_maple_branch') &&
        mapleLeaves.length < 3 &&
        _raf() < dt * 0.12) {
      _spawnMapleLeaf();
    }

    final aspect = max(0.4, lastViewportAspect);
    final fishesList = fishes;
    for (var i = 0; i < fishesList.length; i++) {
      final fish = fishesList[i];
      final sickFactor = fish.entity.illnessId != 'none' ? 0.55 : 1.0;
      if (fish.courtshipTimer > 0) {
        fish.courtshipTimer = max(0, fish.courtshipTimer - dt);
        fish.heartTimer -= dt;
        if (fish.heartTimer <= 0) {
          fish.heartTimer = 0.9;
          _emitHeartBubble(fish.x, fish.y, 0.3);
        }
      }

      FoodPellet? targetPellet;
      var minPelletDist = 0.65;
      for (final p in pellets) {
        if (!p.active) continue;
        final d = _hypot((p.x - fish.x) * aspect, p.y - fish.y);
        if (d < minPelletDist) {
          minPelletDist = d;
          targetPellet = p;
        }
      }

      if (targetPellet != null && fish.entity.illnessId == 'none') {
        fish.koiTargetX = targetPellet.x;
        fish.koiTargetY = targetPellet.y;
        fish.koiTargetDepth = 0.04;
        fish.koiPropelling = true;
        fish.koiRhythmTimer = 1.6;
        if (minPelletDist < 0.045) {
          targetPellet.active = false;
          fish.eatingTimer = 0.6;
          emitRipple(fish.x, fish.y, 0.11, 0.13, true);
        }
      } else {
        fish.koiRhythmTimer -= dt;
        if (fish.koiRhythmTimer <= 0) {
          fish.koiPropelling = !fish.koiPropelling;
          fish.koiRhythmTimer =
              fish.koiPropelling ? 1.4 + _raf() * 0.9 : 1.5 + _raf() * 1.1;
        }
        fish.koiWanderTimer -= dt;
        if (fish.koiWanderTimer <= 0 ||
            _hypot((fish.koiTargetX - fish.x) * aspect,
                    fish.koiTargetY - fish.y) <
                0.13) {
          fish.koiWanderTimer = 3.5 + _raf() * 4.5;
          fish.koiTargetX = 0.1 + _raf() * 0.8;
          fish.koiTargetY = 0.14 + _raf() * 0.72;
          fish.koiTargetDepth = 0.07 + _raf() * 0.36;
        }
      }

      final targetEffort =
          targetPellet != null ? 1.18 : fish.koiPropelling ? 1.0 : 0.35;
      fish.koiGlideEffort += (targetEffort - fish.koiGlideEffort) * min(1, dt * 2.2);

      final heading = _koiHeadingOf(fish);
      var desiredHeading =
          atan2(fish.koiTargetY - fish.y, (fish.koiTargetX - fish.x) * aspect);
      var avoidTurn = 0.0;
      final myMidX = fish.spineNodeX[4];
      final myMidY = fish.spineNodeY[4];
      for (var j = 0; j < fishesList.length; j++) {
        if (i == j) continue;
        final other = fishesList[j];
        final dx = (other.spineNodeX[4] - myMidX) * aspect;
        final dy = other.spineNodeY[4] - myMidY;
        final d = _hypot(dx, dy);
        if (d < 0.28 && d > 1e-4) {
          final angToOther = atan2(dy, dx);
          final rel = _wrapAngle(angToOther - heading);
          if (rel.abs() < 1.85) {
            avoidTurn += (rel >= 0 ? -1 : 1) * (1 - d / 0.28) * 2.2;
          }
          if (d < 0.22 && (fish.koiDepth - other.koiDepth).abs() < 0.26) {
            if (i < j) {
              fish.koiTargetDepth = 0.06;
              other.koiTargetDepth = 0.44;
            } else {
              fish.koiTargetDepth = 0.44;
              other.koiTargetDepth = 0.06;
            }
          }
        }
      }

      final marginX = _clamp(0.16 / aspect, 0.06, 0.16);
      const marginY = 0.14;
      if (fish.x < marginX ||
          fish.x > 1 - marginX ||
          fish.y < marginY ||
          fish.y > 1 - marginY) {
        desiredHeading = atan2(0.5 - fish.y, (0.5 - fish.x) * aspect);
      }

      final desiredSpd =
          targetPellet != null ? 0.135 : fish.koiPropelling ? 0.092 : 0.028;
      final targetSpeed = desiredSpd *
          sickFactor *
          (1 - min(0.22, fish.koiTurnRate.abs() * 0.12));
      final speedLerp = targetSpeed > fish.koiSpeed ? dt * 2.6 : dt * 1.15;
      fish.koiSpeed += (targetSpeed - fish.koiSpeed) * min(1, speedLerp);

      final segLen = _koiSegmentLength(fish);
      final speedBoundTurn =
          _clamp((fish.koiSpeed / max(0.005, segLen)) * 0.21, 0.18, 1.55);
      final maxTurn =
          targetPellet != null ? min(1.75, speedBoundTurn * 1.25) : speedBoundTurn;
      final headingErr = _wrapAngle(desiredHeading - heading);
      final targetTurnRate =
          _clamp(headingErr * 1.75 + avoidTurn, -maxTurn, maxTurn);
      fish.koiTurnRate += (targetTurnRate - fish.koiTurnRate) * min(1, dt * 3.4);

      _stepKoiSpine(fish, dt, aspect);

      for (final lotus in lotuses) {
        final dxIso = (lotus.x - fish.x) * aspect;
        final dyIso = lotus.y - fish.y;
        final d = _hypot(dxIso, dyIso);
        if (d < lotus.radiusRatio + 0.035 && d > 1e-4) {
          final push = (lotus.radiusRatio + 0.035 - d) * 0.45;
          lotus.velX += (dxIso / d) * push / aspect;
          lotus.velY += (dyIso / d) * push;
        }
      }
    }
  }

  void _stepKoiSpine(FishActor fish, double dt, double aspect) {
    fish.koiDepth += (fish.koiTargetDepth - fish.koiDepth) * min(1, dt * 0.65);
    final segLen = _koiSegmentLength(fish);
    final yaw = fish.koiTurnRate * dt;
    final midHeading = _koiHeadingOf(fish) + 0.5 * yaw;
    final ca = cos(midHeading);
    final sa = sin(midHeading);
    _setKoiHeading(fish, _koiHeadingOf(fish) + yaw);
    fish.spineNodeX[0] = _clamp(
        fish.spineNodeX[0] + (ca * fish.koiSpeed * dt) / aspect, 0.04, 0.96);
    fish.spineNodeY[0] =
        _clamp(fish.spineNodeY[0] + sa * fish.koiSpeed * dt, 0.06, 0.94);

    final baseAng = List<double>.filled(KOI_SPINE_NODES, 0);
    baseAng[0] = _koiHeadingOf(fish);
    var meanAbsBend = 0.0;
    for (var i = 1; i < KOI_SPINE_NODES; i++) {
      final dx = (fish.spineNodeX[i - 1] - fish.spineNodeX[i]) * aspect;
      final dy = fish.spineNodeY[i - 1] - fish.spineNodeY[i];
      final rawSegAng =
          dx * dx + dy * dy > 1e-8 ? atan2(dy, dx) : baseAng[i - 1];
      final maxBend = i <= 2 ? 0.16 : _KOI_MAX_JOINT_RAD;
      final diff = _clamp(_wrapAngle(rawSegAng - baseAng[i - 1]), -maxBend, maxBend);
      baseAng[i] = _wrapAngle(baseAng[i - 1] + diff);
      fish.spineNodeX[i] = fish.spineNodeX[i - 1] - (cos(baseAng[i]) * segLen) / aspect;
      fish.spineNodeY[i] = fish.spineNodeY[i - 1] - sin(baseAng[i]) * segLen;
      meanAbsBend += diff.abs();
    }
    meanAbsBend /= (KOI_SPINE_NODES - 1);

    final effort = _clamp(fish.koiGlideEffort, 0.32, 1.2);
    final spdRatio = _clamp(fish.koiSpeed / 0.078, 0.32, 1.85);
    final targetAmp = (0.45 + 0.58 * effort) * (0.72 + 0.34 * spdRatio);
    final targetHz = _clamp(0.58 + 10.2 * fish.koiSpeed, 0.62, 2.25);
    fish.koiBeatAmp += (targetAmp - fish.koiBeatAmp) * min(1, dt * 3.0);
    fish.koiBeatHz += (targetHz - fish.koiBeatHz) * min(1, dt * 3.2);
    fish.tailPhase =
        (fish.tailPhase + dt * _TWO_PI * fish.koiBeatHz) % _TWO_PI;
    fish.pectoralPhase =
        (fish.pectoralPhase + dt * _TWO_PI * (0.52 + 0.26 * fish.koiBeatHz)) %
            _TWO_PI;

    final turnWaveScale = 1 / (1 + 1.65 * (meanAbsBend / _KOI_MAX_JOINT_RAD));
    final ampRad = _KOI_BASE_ANG_AMP * fish.koiBeatAmp * turnWaveScale;

    fish.spineRenderX[0] = fish.spineNodeX[0];
    fish.spineRenderY[0] = fish.spineNodeY[0];
    var prevRenderAng = _koiHeadingOf(fish);
    for (var i = 1; i < KOI_SPINE_NODES; i++) {
      final s = (i - 0.5) / (KOI_SPINE_NODES - 1);
      final env = max(0.06, 0.13 - 0.32 * s + 1.19 * s * s);
      final extraLag = s > 0.78 ? 0.45 : 0.0;
      final tailGain = s > 0.78 ? 1.24 : 1.0;
      final phi = ampRad *
          env *
          tailGain *
          sin(fish.tailPhase - _KOI_WAVE_NUMBER * s - extraLag);
      final rawAng = _wrapAngle(baseAng[i] + phi);
      final limit = i <= 2 ? 0.19 : _KOI_MAX_RENDER_JOINT_RAD;
      final relAng = _clamp(_wrapAngle(rawAng - prevRenderAng), -limit, limit);
      final segAng = _wrapAngle(prevRenderAng + relAng);
      prevRenderAng = segAng;
      fish.spineRenderX[i] =
          fish.spineRenderX[i - 1] - (cos(segAng) * segLen) / aspect;
      fish.spineRenderY[i] = fish.spineRenderY[i - 1] - sin(segAng) * segLen;
    }

    final pivRx = fish.spineRenderX[2] * 0.3 + fish.spineRenderX[3] * 0.7;
    final pivRy = fish.spineRenderY[2] * 0.3 + fish.spineRenderY[3] * 0.7;
    final pivNx = fish.spineNodeX[2] * 0.3 + fish.spineNodeX[3] * 0.7;
    final pivNy = fish.spineNodeY[2] * 0.3 + fish.spineNodeY[3] * 0.7;
    final corrX = pivNx - pivRx;
    final corrY = pivNy - pivRy;
    for (var i = 0; i < KOI_SPINE_NODES; i++) {
      fish.spineRenderX[i] += corrX;
      fish.spineRenderY[i] += corrY;
    }
    fish.x = fish.spineRenderX[2];
    fish.y = fish.spineRenderY[2];
  }

  void _updatePellets(double dt) {
    for (final p in pellets) {
      p.age += dt;
      p.x = _clamp(p.x + p.vx * dt, 0.05, 0.95);
      if (isTopDown) {
        p.vx *= 0.96;
        p.vy *= 0.96;
        p.y = _clamp(p.y + p.vy * dt, 0.05, 0.95);
      } else {
        p.x += sin(timeSec * 3.2 + p.age * 4) * 0.008 * dt;
        p.y = min(0.9, p.y + p.vy * dt);
        if (p.y >= 0.89) p.vy = 0;
      }
      if (!p.active || p.age > p.maxAge) p.active = false;
    }
    pellets.removeWhere((p) => !p.active);
  }

  void _updateBubbles(double dt) {
    for (final b in bubbles) {
      b.y -= b.vy * dt;
      b.x += sin(timeSec * 4.0 + b.wobblePhase) * 0.012 * dt;
      b.radiusRatio *= 1 + 0.1 * dt;
      if (b.isHeart) b.alpha -= dt * 0.36;
      if (b.y < 0.06 || b.alpha <= 0.02) b.active = false;
    }
    bubbles.removeWhere((b) => !b.active);
  }

  void _updateRipples(double dt) {
    for (final r in ripples) {
      r.radius += r.speed * dt;
      r.alpha = _clamp(1 - r.radius / r.maxRadius, 0, 1) * 0.78;
      if (r.radius >= r.maxRadius) r.active = false;
    }
    ripples.removeWhere((r) => !r.active);
  }

  void emitRipple(
      double x, double y, double maxRadius, double speed, bool doubleRing) {
    if (ripples.length > 24) ripples.removeAt(0);
    ripples.add(WaterRipple(x, y, 0.008, maxRadius, speed, 0.75, doubleRing, true));
  }

  void _emitHeartBubble(double x, double y, double z) {
    bubbles.add(Bubble(
      x,
      y,
      z,
      0.065,
      0.01,
      _raf() * _TWO_PI,
      0.95,
      true,
      true,
    ));
  }

  void _disturbLotuses(double cx, double cy, double impulse) {
    for (final lotus in lotuses) {
      final dx = lotus.x - cx;
      final dy = lotus.y - cy;
      final d = _hypot(dx, dy);
      if (d < 0.24 && d > 1e-4) {
        final factor = (1 - d / 0.24) * impulse;
        lotus.velX += (dx / d) * factor;
        lotus.velY += (dy / d) * factor;
      }
    }
  }

  void _spawnMapleLeaf() {
    final fromLeft = _raf() < 0.5;
    final leaf = DriftingMapleLeaf(
      fromLeft ? 0.05 + _raf() * 0.35 : 0.6 + _raf() * 0.35,
      0.08 + _raf() * 0.25,
      fromLeft ? 0.014 + _raf() * 0.012 : -0.014 - _raf() * 0.012,
      0.01 + _raf() * 0.01,
      _raf() * _TWO_PI,
      (_raf() - 0.5) * 0.7,
      0.85 + _raf() * 0.45,
      0,
      22,
      _raf() < 0.5 ? '#DC2626' : '#EA580C',
      true,
    );
    mapleLeaves.add(leaf);
    emitRipple(leaf.x, leaf.y, 0.085, 0.09, false);
  }
}
