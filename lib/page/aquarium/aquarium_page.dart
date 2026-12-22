import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:android_tool/page/aquarium/aquarium_assets.dart';
import 'package:android_tool/page/aquarium/aquarium_catalog.dart';
import 'package:android_tool/page/aquarium/aquarium_ecology.dart';
import 'package:android_tool/page/aquarium/aquarium_models.dart';
import 'package:android_tool/page/aquarium/aquarium_renderer.dart';
import 'package:android_tool/page/aquarium/aquarium_sim.dart';
import 'package:android_tool/page/aquarium/aquarium_store.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

const Color _oceanBg = Color(0xFF03111F);
const Color _oceanSky = Color(0xFF7DD3FC);
const Color _oceanText = Color(0xFFE0F2FE);

/// 浮光鱼缸 · 完整观赏与养成页面。
class AquariumPage extends StatefulWidget {
  /// 点击返回按钮时回调（由外层主页面切回原页面）
  final VoidCallback? onExit;

  const AquariumPage({Key? key, this.onExit}) : super(key: key);

  @override
  State<AquariumPage> createState() => _AquariumPageState();
}

class _AquariumPageState extends State<AquariumPage>
    with SingleTickerProviderStateMixin {
  final AquariumWorldStore store = AquariumWorldStore.instance;
  final AquariumSimEngine engine = AquariumSimEngine();
  final _AquariumFrameNotifier _frame = _AquariumFrameNotifier();

  Ticker? _ticker;
  Duration? _lastElapsed;
  Timer? _clockTimer;
  Timer? _toastTimer;

  double _viewW = 1280;
  double _viewH = 720;
  double _panProgress = 0.5;
  double _panVelocity = 0;

  String? _selectedFishId;
  String? _sheet;
  String _dexTab = 'species';
  bool _pureView = false;
  String _toast = '';
  bool _assetsReady = false;
  bool _storeReady = false;

  // 指针拖动状态
  DateTime _lastPanTime = DateTime.now();
  double _dragMoved = 0;
  DateTime _lastTapTime = DateTime.fromMillisecondsSinceEpoch(0);

  final TextEditingController _renameController = TextEditingController();
  final TextEditingController _quoteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    store.addListener(_onStoreChanged);
    _init();
    _ticker = createTicker(_onTick)..start();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  Future<void> _init() async {
    await store.init();
    if (!mounted) return;
    engine.syncFromTank(store.currentTank(),
        DateTime.now().millisecondsSinceEpoch);
    _storeReady = true;
    setState(() {});
    await AquariumAssets.preload();
    if (!mounted) return;
    _assetsReady = true;
    setState(() {});
  }

  @override
  void dispose() {
    store.removeListener(_onStoreChanged);
    _ticker?.dispose();
    _clockTimer?.cancel();
    _toastTimer?.cancel();
    _renameController.dispose();
    _quoteController.dispose();
    super.dispose();
  }

  void _onStoreChanged() {
    engine.syncFromTank(store.currentTank(),
        DateTime.now().millisecondsSinceEpoch);
    final id = _selectedFishId;
    if (id != null &&
        !store.currentTank().fishes.any((f) => f.id == id)) {
      _selectedFishId = null;
      if (_sheet == 'fish') _sheet = null;
    }
    if (mounted) setState(() {});
  }

  void _onTick(Duration elapsed) {
    final last = _lastElapsed ?? elapsed;
    final dt = ((elapsed - last).inMicroseconds / 1000000);
    _lastElapsed = elapsed;
    if (_viewW > 1 && _viewH > 1) {
      final clampedDt = dt.clamp(0.001, 0.05);
      final panRange = max(1.0, _viewW * (WORLD_WIDTH_MULT - 1));
      if (_panVelocity.abs() > 0.0001) {
        _panProgress = (_panProgress + (_panVelocity * clampedDt) / panRange)
            .clamp(0.0, 1.0);
        _panVelocity *= exp(-5.5 * clampedDt);
      }
      if (_assetsReady && _storeReady) {
        engine.step(clampedDt, _viewW * WORLD_WIDTH_MULT, _viewH,
            DateTime.now().millisecondsSinceEpoch);
      }
      _frame.tick();
    }
  }

  /* ───────────── 工具 ───────────── */

  String _speciesName(String id) => getSpecies(id).name;

  String _foodStock(FoodSpec food) {
    if (food.shopItemId == null) return '∞';
    return '${store.preloadItemCount(food.shopItemId!)}';
  }

  String _remainingHatchText(double hours) {
    if (hours <= 0.2) return '即将孵化';
    final mins = max(1, (hours * 60).round());
    if (mins >= 60) return '约 ${mins ~/ 60} 小时 ${mins % 60} 分';
    return '约 $mins 分钟';
  }

  void _showToast(String msg, [int ms = 2400]) {
    _toastTimer?.cancel();
    setState(() {
      _toast = msg;
    });
    _toastTimer = Timer(Duration(milliseconds: ms), () {
      if (mounted) setState(() => _toast = '');
    });
  }

  bool _handleResult(ActionResult res, [int ms = 2400]) {
    _showToast(res.message, ms);
    return res.success;
  }

  void _switchBiome(String id) {
    if (store.state.activeBiomeId == id) return;
    store.selectBiome(id);
    setState(() {
      _selectedFishId = null;
      _panProgress = 0.5;
      _panVelocity = 0;
      _sheet = null;
    });
    _showToast('切换到「${biomeFromId(id).title}」', 1800);
  }

  void _nextLighting() {
    final next = store.cycleLightingMode();
    final label = LIGHTING_MODES
        .firstWhere((m) => m.id == next, orElse: () => LIGHTING_MODES[0])
        .label;
    _showToast('灯光：$label', 1800);
  }

  void _toggleSkin() {
    final next = store.toggleVisualSkin();
    _showToast('皮肤：${SKIN_LABELS[next]?['label'] ?? ''}', 1800);
  }

  void _chooseFood(String id) {
    store.selectFood(id);
    _showToast('已选择「${foodFromId(id).label}」', 1500);
  }

  void _doClean(bool usePurifier) {
    final res = store.cleanActiveTank(usePurifier);
    if (_handleResult(res)) {
      engine.triggerCleanWave();
    }
  }

  void _quickCure() {
    final res = store.cureActiveTank();
    _handleResult(res);
  }

  void _hatch(String eggId) {
    final res = store.hatchEggNow(eggId);
    _handleResult(res, 3000);
  }

  void _triggerWonder(WonderSpec w) {
    final res = store.recordWonderEvent(w);
    if (res.success) {
      engine.triggerWonderEvent(w.id);
      if (w.id == 'wonder_courtyard_rain') {
        for (var i = 0; i < 4; i++) {
          engine.emitRipple(
            0.15 + Random().nextDouble() * 0.7,
            0.15 + Random().nextDouble() * 0.7,
            0.085,
            0.11,
            true,
          );
        }
      }
    }
    _handleResult(res, 3200);
  }

  void _exitPage() {
    final callback = widget.onExit;
    if (callback != null) {
      callback();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  void _openFishSheet(FishEntity fish) {
    _selectedFishId = fish.id;
    _renameController.text = fish.name;
    _quoteController.text = fish.favoriteQuote;
    setState(() => _sheet = 'fish');
  }

  void _openSheet(String id) {
    if (id == 'fish') {
      final fish = _selectedFish;
      if (fish == null) return;
      _renameController.text = fish.name;
      _quoteController.text = fish.favoriteQuote;
    }
    setState(() => _sheet = id);
  }

  FishEntity? get _selectedFish {
    final id = _selectedFishId;
    if (id == null) return null;
    final list = store.currentTank().fishes.where((f) => f.id == id).toList();
    return list.isEmpty ? null : list.first;
  }

  /* ───────────── 画布交互 ───────────── */

  double get _panRange => max(1.0, _viewW * (WORLD_WIDTH_MULT - 1));

  void _handlePanStart(DragStartDetails d) {
    _dragMoved = 0;
    _panVelocity = 0;
    _lastPanTime = DateTime.now();
  }

  void _handlePanUpdate(DragUpdateDetails d) {
    final dx = d.delta.dx;
    final now = DateTime.now();
    final dtMs = max(1, now.difference(_lastPanTime).inMilliseconds);
    _dragMoved += dx.abs() + d.delta.dy.abs() * 0.5;
    setState(() {
      _panProgress = (_panProgress - dx / _panRange).clamp(0.0, 1.0);
    });
    _panVelocity = (-dx / _panRange) * (1000 / dtMs) * _panRange * 0.85;
    _lastPanTime = now;
  }

  void _handlePanEnd(DragEndDetails d) {
    if (_dragMoved < 8) {
      // 轻触在 onTapUp 处理
    }
  }

  void _handleTapUp(TapUpDetails d) {
    final now = DateTime.now();
    final isDoubleTap = now.difference(_lastTapTime).inMilliseconds < 320;
    final px = _panProgress * _viewW * (WORLD_WIDTH_MULT - 1);
    final normX = (d.localPosition.dx + px) / (_viewW * WORLD_WIDTH_MULT);
    final normY = d.localPosition.dy / _viewH;

    if (isDoubleTap) {
      _lastTapTime = DateTime.fromMillisecondsSinceEpoch(0);
      engine.tapGlass(normX, normY);
      return;
    }
    _lastTapTime = now;

    final hit = engine.hitTestFish(d.localPosition.dx, d.localPosition.dy);
    if (hit != null) {
      final id = hit.entity.id;
      if (_selectedFishId == id) {
        _openSheet('fish');
      } else {
        setState(() => _selectedFishId = id);
        _showToast('选中了「${hit.entity.name}」· 再点一次查看档案', 1800);
      }
      return;
    }

    final food = FOOD_MAP[store.state.selectedFoodId] ?? FOODS[0];
    final res = store.feedActiveTank(food);
    if (res.success) {
      engine.dropFood(normX, normY, food.color, count: 5);
      _showToast(res.message, 1800);
    } else {
      _showToast(res.message, 2400);
    }
  }

  void _handleScroll(PointerSignalEvent event) {
    if (event is PointerScrollEvent) {
      final delta = event.scrollDelta.dx.abs() > event.scrollDelta.dy.abs()
          ? event.scrollDelta.dx
          : event.scrollDelta.dy * 0.6;
      setState(() {
        _panProgress = (_panProgress + delta / _panRange).clamp(0.0, 1.0);
        _panVelocity = 0;
      });
    }
  }

  /* ───────────── 构建 ───────────── */

  @override
  Widget build(BuildContext context) {
    final state = store.state;
    final tank = store.currentTank();
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final timePhase = resolveTimePhase(state.lightingModeId, nowMs);
    final phaseLabel = TIME_PHASE_LABELS[timePhase] ?? '';
    final selected = _selectedFish;
    final sickFish = tank.fishes.where((f) => f.illnessId != 'none').toList();
    final canCheckIn = state.lastDailyCheckInDay != dayKey(nowMs);

    return Container(
      color: _oceanBg,
      child: LayoutBuilder(
        builder: (context, constraints) {
          _viewW = max(1, constraints.maxWidth);
          _viewH = max(1, constraints.maxHeight);
          return Stack(
            children: [
              Positioned.fill(
                child: Listener(
                  onPointerSignal: _handleScroll,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onPanStart: _handlePanStart,
                    onPanUpdate: _handlePanUpdate,
                    onPanEnd: _handlePanEnd,
                    onTapUp: _handleTapUp,
                    child: CustomPaint(
                      painter: _AquariumPainter(
                        state: this,
                        engine: engine,
                        store: store,
                        frame: _frame,
                        timePhase: timePhase,
                        visualSkin: state.visualSkinId,
                        panProgress: _panProgress,
                        eggs: tank.eggs,
                        selectedFishId: _selectedFishId,
                      ),
                      size: Size.infinite,
                    ),
                  ),
                ),
              ),
              if (!_assetsReady) _loadingOverlay(),
              if (_toast.isNotEmpty) _toastView(),
              if (_pureView) _pureViewExitButton(),
              if (!_pureView && _storeReady) ..._hudViews(
                state: state,
                tank: tank,
                phaseLabel: phaseLabel,
                selected: selected,
                sickFish: sickFish,
                canCheckIn: canCheckIn,
              ),
              if (_sheet != null) _sheetOverlay(state, tank),
            ],
          );
        },
      ),
    );
  }

  Widget _loadingOverlay() {
    return Positioned.fill(
      child: Container(
        color: _oceanBg.withOpacity(0.9),
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 52,
              height: 52,
              child: CircularProgressIndicator(strokeWidth: 2, color: _oceanSky),
            ),
            const SizedBox(height: 18),
            const Text('正在注水布景…',
                style: TextStyle(
                    color: Color(0xFFE0F2FE),
                    fontSize: 14,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text(
              '${AquariumAssets.loadedCount} / ${AquariumAssets.totalCount}',
              style: TextStyle(
                  color: _oceanSky.withOpacity(0.7),
                  fontSize: 11,
                  fontFamily: 'Menlo'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _toastView() {
    return Positioned(
      top: 16,
      left: 0,
      right: 0,
      child: IgnorePointer(
        child: Center(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 24),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xCC020817),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: _oceanSky.withOpacity(0.25)),
            ),
            child: Text(
              _toast,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Color(0xFFF0F9FF),
                  fontSize: 12,
                  fontWeight: FontWeight.w500),
            ),
          ),
        ),
      ),
    );
  }

  Widget _pureViewExitButton() {
    return Positioned(
      top: 14,
      right: 16,
      child: _glassPill(
        onTap: () => setState(() => _pureView = false),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.visibility_off_outlined, size: 15, color: _oceanSky),
            SizedBox(width: 6),
            Text('退出纯赏鱼',
                style: TextStyle(color: _oceanText, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _glassPill({
    required Widget child,
    VoidCallback? onTap,
    Color? borderColor,
    EdgeInsetsGeometry? padding,
  }) {
    final content = Container(
      padding: padding ??
          const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0x88101F33),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borderColor ?? Colors.white.withOpacity(0.15)),
      ),
      child: child,
    );
    if (onTap == null) return content;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(onTap: onTap, child: content),
    );
  }

  List<Widget> _hudViews({
    required AquariumWorldState state,
    required TankBiomeState tank,
    required String phaseLabel,
    required FishEntity? selected,
    required List<FishEntity> sickFish,
    required bool canCheckIn,
  }) {
    final biome = biomeFromId(tank.biomeId);
    final lightingLabel = LIGHTING_MODES
        .firstWhere((m) => m.id == state.lightingModeId,
            orElse: () => LIGHTING_MODES[0])
        .label;
    final skinShort = SKIN_LABELS[state.visualSkinId]?['short'] ?? '拟真';
    final sickNames = sickFish.take(3).map((f) => f.name).join('、');

    return [
      // 顶部 HUD
      Positioned(
        top: 0,
        left: 0,
        right: 0,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _glassPill(
                      padding: const EdgeInsets.all(9),
                      onTap: _exitPage,
                      child: const Tooltip(
                        message: '返回上一页',
                        child: Icon(Icons.arrow_back_rounded,
                            size: 17, color: _oceanText),
                      ),
                    ),
                    _glassPill(
                      onTap: () => _openSheet('ledger'),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _safeColor(biome.accentColor),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(biome.title,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600)),
                          const SizedBox(width: 6),
                          Text(phaseLabel,
                              style: TextStyle(
                                  color: _oceanSky.withOpacity(0.6),
                                  fontSize: 10,
                                  fontFamily: 'Menlo')),
                          if (tank.waterQuality < 72) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0x33FBBF24),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '水质 ${tank.waterQuality.floor()}%',
                                style: const TextStyle(
                                    color: Color(0xFFFDE68A), fontSize: 10),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: const Color(0x66101F33),
                        borderRadius: BorderRadius.circular(999),
                        border:
                            Border.all(color: Colors.white.withOpacity(0.1)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final b in BIOMES)
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 1),
                              child: MouseRegion(
                                cursor: SystemMouseCursors.click,
                                child: GestureDetector(
                                  onTap: () => _switchBiome(b.id),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: b.id == tank.biomeId
                                          ? _oceanSky.withOpacity(0.2)
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      b.title,
                                      style: TextStyle(
                                        color: b.id == tank.biomeId
                                            ? const Color(0xFFF0F9FF)
                                            : _oceanSky.withOpacity(0.6),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _glassPill(
                onTap: () => _openSheet('shop'),
                borderColor: const Color(0x40FCD34D),
                child: Text('🐚 ${state.shells}',
                    style: const TextStyle(
                        color: Color(0xFFFDE68A),
                        fontSize: 12,
                        fontWeight: FontWeight.w600)),
              ),
              const SizedBox(width: 8),
              Stack(
                clipBehavior: Clip.none,
                children: [
                  _glassPill(
                    padding: const EdgeInsets.all(9),
                    onTap: () => _openSheet('settings'),
                    child: const Icon(Icons.settings_outlined,
                        size: 17, color: _oceanText),
                  ),
                  if (canCheckIn)
                    Positioned(
                      right: 2,
                      top: 2,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xFFFBBF24),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),

      // 鱼卵 / 病鱼提示条
      Positioned(
        top: 62,
        left: 0,
        right: 0,
        child: Column(
          children: [
            if (tank.eggs.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0x99020517),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0x40F9A8D4)),
                ),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('🥚 孵化中的鱼卵 × ${tank.eggs.length}',
                        style: const TextStyle(
                            color: Color(0xFFFDF2F8), fontSize: 11)),
                    for (final egg in tank.eggs)
                      _glassPill(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        onTap: () => _hatch(egg.id),
                        child: Text(
                          '${_speciesName(egg.speciesId)} · ${_remainingHatchText(egg.hatchHoursRemaining)}',
                          style: const TextStyle(
                              color: Color(0xFFFBCFE8),
                              fontSize: 11,
                              fontWeight: FontWeight.w500),
                        ),
                      ),
                  ],
                ),
              ),
            if (sickFish.isNotEmpty)
              _glassPill(
                onTap: _quickCure,
                borderColor: const Color(0x40FDA4AF),
                child: Text(
                  '🩺 ${sickFish.length} 条鱼不太舒服（$sickNames）· 一键下药',
                  style: const TextStyle(color: Color(0xFFFFE4E6), fontSize: 11),
                ),
              ),
          ],
        ),
      ),

      // 底部控制坞
      Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xCC07182B),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.white.withOpacity(0.1)),
                  boxShadow: const [
                    BoxShadow(
                        color: Color(0x6602182B),
                        blurRadius: 24,
                        offset: Offset(0, 8)),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 食物选择
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(left: 4, right: 4),
                            child: Text('FEED',
                                style: TextStyle(
                                    color: _oceanSky.withOpacity(0.5),
                                    fontSize: 10,
                                    fontFamily: 'Menlo')),
                          ),
                          for (final f in FOODS)
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: _dockChip(
                                selected: state.selectedFoodId == f.id,
                                onTap: () => _chooseFood(f.id),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: _safeColor(f.color),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(f.label,
                                        style: TextStyle(
                                            color: state.selectedFoodId == f.id
                                                ? const Color(0xFFF0F9FF)
                                                : _oceanText.withOpacity(0.72),
                                            fontSize: 11,
                                            fontWeight: FontWeight.w500)),
                                    const SizedBox(width: 4),
                                    Text('×${_foodStock(f)}',
                                        style: TextStyle(
                                            color: _oceanSky.withOpacity(0.6),
                                            fontSize: 10,
                                            fontFamily: 'Menlo')),
                                  ],
                                ),
                              ),
                            ),
                          const SizedBox(width: 6),
                          Text('点水面投喂 · 敲两下玻璃逗鱼 · 左右拖动赏全景',
                              style: TextStyle(
                                  color: _oceanSky.withOpacity(0.4),
                                  fontSize: 10)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    // 操作按钮
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _dockAction(Icons.water_drop_outlined, '换水',
                              const Color(0xFF7DD3FC), () => _doClean(false)),
                          _dockAction(Icons.auto_awesome, '净水',
                              const Color(0xFF67E8F9), () => _doClean(true),
                              badge:
                                  '×${store.preloadItemCount('item_purifier')}'),
                          _dockAction(Icons.medication_outlined, '鱼药',
                              const Color(0xFFFDA4AF), _quickCure,
                              badge:
                                  '×${store.preloadItemCount('item_medicine')}'),
                          const _DockDivider(),
                          _dockAction(Icons.storefront_outlined, '商店',
                              const Color(0xFFFCD34D), () => _openSheet('shop')),
                          _dockAction(Icons.landscape_outlined, '造景',
                              const Color(0xFF6EE7B7), () => _openSheet('decor')),
                          _dockAction(Icons.menu_book_outlined, '图鉴',
                              const Color(0xFFC4B5FD), () => _openSheet('dex')),
                          _dockAction(Icons.star_outline, '奇遇',
                              const Color(0xFFFDE047), () => _openSheet('wonders')),
                          _dockAction(Icons.receipt_long_outlined, '手账',
                              const Color(0xFFFDBA74), () => _openSheet('ledger')),
                          _dockAction(Icons.settings_outlined, '设置',
                              const Color(0xFFCBD5E1), () => _openSheet('settings')),
                          const _DockDivider(),
                          _dockAction(Icons.sync_alt_rounded, '切换水景',
                              const Color(0xFF7DD3FC), () {
                            const order = [
                              'marine_reef',
                              'freshwater_planted',
                              'koi_pond'
                            ];
                            final idx = order.indexOf(tank.biomeId);
                            _switchBiome(order[(idx + 1) % order.length]);
                          }),
                          _dockAction(Icons.light_mode_outlined, lightingLabel,
                              const Color(0xFFFCD34D), _nextLighting),
                          _dockAction(Icons.palette_outlined, skinShort,
                              const Color(0xFFF0ABFC), _toggleSkin),
                          _dockAction(Icons.visibility_outlined, '纯赏鱼',
                              const Color(0xFFBAE6FD),
                              () => setState(() => _pureView = true)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    // 全景拖动滑条
                    Row(
                      children: [
                        Icon(Icons.chevron_left,
                            size: 15, color: _oceanSky.withOpacity(0.5)),
                        Expanded(
                          child: SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              trackHeight: 3,
                              activeTrackColor: _oceanSky.withOpacity(0.7),
                              inactiveTrackColor: Colors.white.withOpacity(0.1),
                              thumbColor: _oceanSky,
                              overlayShape: const RoundSliderOverlayShape(
                                  overlayRadius: 10),
                              thumbShape: const RoundSliderThumbShape(
                                  enabledThumbRadius: 5),
                            ),
                            child: Slider(
                              value: _panProgress.clamp(0.0, 1.0),
                              onChanged: (v) => setState(() {
                                _panProgress = v;
                                _panVelocity = 0;
                              }),
                            ),
                          ),
                        ),
                        Icon(Icons.chevron_right,
                            size: 15, color: _oceanSky.withOpacity(0.5)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),

      // 选中鱼胶囊
      if (selected != null)
        Positioned(
          left: 0,
          right: 0,
          bottom: 176,
          child: Center(
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
              decoration: BoxDecoration(
                color: const Color(0xCC020817),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: _oceanSky.withOpacity(0.25)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(selected.name,
                      style: const TextStyle(
                          color: Color(0xFFF0F9FF),
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(width: 8),
                  Text(_speciesName(selected.speciesId),
                      style: TextStyle(
                          color: _oceanSky.withOpacity(0.6), fontSize: 12)),
                  if (selected.isVariant) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0x3338BDF8),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text('变异',
                          style:
                              TextStyle(color: Color(0xFFBAE6FD), fontSize: 10)),
                    ),
                  ],
                  if (selected.illnessId != 'none') ...[
                    const SizedBox(width: 6),
                    const Text('生病',
                        style: TextStyle(color: Color(0xFFFDA4AF), fontSize: 12)),
                  ],
                  const SizedBox(width: 8),
                  _glassPill(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 5),
                    onTap: () => _openSheet('fish'),
                    child: const Text('详情',
                        style: TextStyle(
                            color: Color(0xFFF0F9FF), fontSize: 11)),
                  ),
                  IconButton(
                    onPressed: () => setState(() => _selectedFishId = null),
                    icon: const Icon(Icons.close, size: 14),
                    color: _oceanSky.withOpacity(0.7),
                    padding: EdgeInsets.zero,
                    constraints:
                        const BoxConstraints(minWidth: 26, minHeight: 26),
                  ),
                ],
              ),
            ),
          ),
        ),
    ];
  }

  Widget _dockChip({
    required Widget child,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: selected
                ? _oceanSky.withOpacity(0.2)
                : Colors.white.withOpacity(0.03),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
                color: selected
                    ? _oceanSky.withOpacity(0.5)
                    : Colors.white.withOpacity(0.1)),
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _dockAction(IconData icon, String label, Color color, VoidCallback onTap,
      {String? badge}) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.03),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: Colors.white.withOpacity(0.1)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 15, color: color),
                const SizedBox(width: 5),
                Text(label,
                    style: TextStyle(
                        color: _oceanText.withOpacity(0.86),
                        fontSize: 11,
                        fontWeight: FontWeight.w500)),
                if (badge != null) ...[
                  const SizedBox(width: 4),
                  Text(badge,
                      style: TextStyle(
                          color: _oceanSky.withOpacity(0.5),
                          fontSize: 10,
                          fontFamily: 'Menlo')),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color _safeColor(String hex) {
    try {
      return Color(hexToArgb(hex));
    } catch (_) {
      return _oceanSky;
    }
  }

  /* ───────────── 弹层 ───────────── */

  String _sheetTitle(String id) {
    switch (id) {
      case 'shop':
        return '珍珠小卖部';
      case 'decor':
        return '水景造景';
      case 'dex':
        return '鱼类图鉴与纪念堂';
      case 'wonders':
        return '奇遇手账';
      case 'fish':
        return '小鱼档案';
      case 'ledger':
        return '鱼缸手账';
      case 'settings':
        return '观赏设置';
      default:
        return '';
    }
  }

  Widget _sheetOverlay(AquariumWorldState state, TankBiomeState tank) {
    final sheet = _sheet!;
    final biome = biomeFromId(tank.biomeId);
    final showBiomeTag = ['dex', 'shop', 'decor', 'wonders'].contains(sheet);
    return Positioned.fill(
      child: GestureDetector(
        onTap: () => setState(() => _sheet = null),
        child: Container(
          color: const Color(0x8C020817),
          alignment: Alignment.center,
          padding: const EdgeInsets.all(24),
          child: GestureDetector(
            onTap: () {},
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760, maxHeight: 660),
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xF207182B),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.white.withOpacity(0.1)),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 12, 14),
                      child: Row(
                        children: [
                          Text(_sheetTitle(sheet),
                              style: const TextStyle(
                                  color: Color(0xFFF0F9FF),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800)),
                          if (showBiomeTag) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: _oceanSky.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(biome.title,
                                  style: TextStyle(
                                      color: _oceanSky.withOpacity(0.85),
                                      fontSize: 10)),
                            ),
                          ],
                          const Spacer(),
                          IconButton(
                            onPressed: () => setState(() => _sheet = null),
                            icon: const Icon(Icons.close, size: 17),
                            color: _oceanSky.withOpacity(0.7),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: Color(0x1AFFFFFF)),
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                        child: _sheetBody(sheet, state, tank, biome),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _sheetBody(
      String sheet, AquariumWorldState state, TankBiomeState tank, BiomeSpec biome) {
    switch (sheet) {
      case 'shop':
        return _shopSheet(state, tank, biome);
      case 'decor':
        return _decorSheet(state, tank, biome);
      case 'dex':
        return _dexSheet(state);
      case 'wonders':
        return _wondersSheet(state, biome);
      case 'fish':
        return _fishSheet(state);
      case 'ledger':
        return _ledgerSheet(state, tank);
      case 'settings':
        return _settingsSheet(state, tank);
      default:
        return const SizedBox();
    }
  }

  Widget _sheetCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: child,
    );
  }

  Widget _thumb(String speciesId, {double width = 56, double height = 48}) {
    final img = AquariumAssets.fishSprite(speciesId);
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0x99102032),
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      child: img == null
          ? const Icon(Icons.set_meal_outlined, color: _oceanSky, size: 22)
          : RawImage(image: img, fit: BoxFit.contain),
    );
  }

  Widget _primaryButton(String label, VoidCallback? onTap, {Color? tint}) {
    final enabled = onTap != null;
    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: enabled
                ? (tint ?? _oceanSky).withOpacity(0.2)
                : Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: enabled
                  ? (tint ?? const Color(0xFFF0F9FF)).withOpacity(0.95)
                  : Colors.white38,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  /* ── 商店 ── */
  Widget _shopSheet(
      AquariumWorldState state, TankBiomeState tank, BiomeSpec biome) {
    final species = speciesForBiome(tank.biomeId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0x14FBBF24),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0x33FCD34D)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('贝壳币余额',
                        style: TextStyle(
                            color: const Color(0xFFFDE68A).withOpacity(0.7),
                            fontSize: 11)),
                    const SizedBox(height: 2),
                    Text('🐚 ${state.shells}',
                        style: const TextStyle(
                            color: Color(0xFFFDE68A),
                            fontSize: 20,
                            fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
              Text('投喂、换水、孵化与每日赏鱼都能收获贝壳币',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                      color: const Color(0xFFFDE68A).withOpacity(0.6),
                      fontSize: 11)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
            '当前水景鱼苗 · ${biome.title}（${tank.fishes.length}/$MAX_FISH_PER_TANK）',
            style: TextStyle(
                color: _oceanSky.withOpacity(0.8),
                fontSize: 12,
                fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final sp in species)
              SizedBox(
                width: 348,
                child: _sheetCard(
                  child: Row(
                    children: [
                      _thumb(sp.id),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(sp.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          color: Color(0xFFF0F9FF),
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600)),
                                ),
                                _rarityChip(sp.rarity),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(sp.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    color: _oceanSky.withOpacity(0.55),
                                    fontSize: 10,
                                    height: 1.4)),
                            const SizedBox(height: 2),
                            Text('变异：${sp.variantName}',
                                style: TextStyle(
                                    color: _oceanSky.withOpacity(0.5),
                                    fontSize: 10)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      _primaryButton(
                        '🐚 ${sp.price}',
                        state.shells >= sp.price
                            ? () {
                                final res = store.buyFish(sp);
                                _handleResult(res, 3200);
                              }
                            : null,
                        tint: const Color(0xFFFDE68A),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 18),
        Text('鱼粮与照料道具',
            style: TextStyle(
                color: _oceanSky.withOpacity(0.8),
                fontSize: 12,
                fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final item in SHOP_ITEMS)
              SizedBox(
                width: 348,
                child: _sheetCard(
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: const Color(0x99102032),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(item.icon,
                            style: const TextStyle(fontSize: 20)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(item.label,
                                      style: const TextStyle(
                                          color: Color(0xFFF0F9FF),
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600)),
                                ),
                                Text(
                                    '持有 ${state.itemCounts[item.id] ?? 0}',
                                    style: TextStyle(
                                        color: _oceanSky.withOpacity(0.6),
                                        fontSize: 10,
                                        fontFamily: 'Menlo')),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(item.description,
                                style: TextStyle(
                                    color: _oceanSky.withOpacity(0.55),
                                    fontSize: 10,
                                    height: 1.4)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      _primaryButton(
                        '🐚 ${item.price}',
                        state.shells >= item.price
                            ? () {
                                final res = store.buyShopItem(item);
                                _handleResult(res);
                              }
                            : null,
                        tint: _oceanSky,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _rarityChip(String rarity) {
    final info = RARITY[rarity] ?? RARITY['COMMON']!;
    final color = _safeColor(info['color']!);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(info['label'] ?? rarity,
          style: TextStyle(color: color, fontSize: 9)),
    );
  }

  /* ── 造景 ── */
  Widget _decorSheet(
      AquariumWorldState state, TankBiomeState tank, BiomeSpec biome) {
    final decorList = decorForBiome(tank.biomeId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.03),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
          ),
          child: Text(
            '选择鱼缸里的位置摆放或收起造景。造景会随水流轻摆，并与鱼群按景深前后遮挡；海葵、水草、石灯笼等还会带来水质、繁殖与贝壳加成。',
            style: TextStyle(
                color: _oceanSky.withOpacity(0.65),
                fontSize: 11,
                height: 1.5),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final d in decorList)
              SizedBox(
                width: 348,
                child: _decorCard(state, tank, d),
              ),
          ],
        ),
      ],
    );
  }

  Widget _decorCard(
      AquariumWorldState state, TankBiomeState tank, DecorSpec d) {
    final owned = state.ownedDecorIds.contains(d.id);
    final placed = tank.placedDecor.values.contains(d.id);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: placed
            ? const Color(0x126EE7B7)
            : Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: placed
                ? const Color(0x596EE7B7)
                : Colors.white.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(d.name,
                            style: const TextStyle(
                                color: Color(0xFFF0F9FF),
                                fontSize: 12,
                                fontWeight: FontWeight.w600)),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0x1A38BDF8),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                              '${DECOR_BONUS_LABELS[d.bonusType] ?? ''} +${d.bonusPercent}%',
                              style: TextStyle(
                                  color: _oceanSky.withOpacity(0.85),
                                  fontSize: 9)),
                        ),
                        if (owned)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text('已拥有',
                                style: TextStyle(
                                    color: _oceanText.withOpacity(0.8),
                                    fontSize: 9)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(d.description,
                        style: TextStyle(
                            color: _oceanSky.withOpacity(0.55),
                            fontSize: 10,
                            height: 1.4)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (placed)
                _primaryButton('收起', () {
                  final res = store.buyOrToggleDecor(d, d.preferredSlot);
                  _handleResult(res);
                }, tint: const Color(0xFFFDA4AF))
              else if (!owned)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0x26FBBF24),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text('🐚 ${d.price}',
                      style: const TextStyle(
                          color: Color(0xFFFDE68A),
                          fontSize: 10,
                          fontWeight: FontWeight.w600)),
                ),
            ],
          ),
          if (!placed) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('摆放到',
                    style: TextStyle(
                        color: _oceanSky.withOpacity(0.5), fontSize: 10)),
                for (final slot in DECOR_SLOTS)
                  MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      onTap: () {
                        final res = store.buyOrToggleDecor(d, slot['id']);
                        _handleResult(res);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.04),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                              color: Colors.white.withOpacity(0.1)),
                        ),
                        child: Text(
                          '${slot['label']}${d.preferredSlot == slot['id'] ? ' · 推荐' : ''}',
                          style: TextStyle(
                              color: _oceanText.withOpacity(0.8), fontSize: 10),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /* ── 图鉴 ── */
  bool _isDiscovered(AquariumWorldState state, String speciesId) {
    final d = state.dexEntries[speciesId];
    return d != null && (d.discoveredNormal || d.discoveredVariant);
  }

  Widget _dexSheet(AquariumWorldState state) {
    final discoveredCount =
        FISH_SPECIES.where((s) => _isDiscovered(state, s.id)).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _dexTabButton('物种图鉴 $discoveredCount/${FISH_SPECIES.length}',
                _dexTab == 'species', () => setState(() => _dexTab = 'species')),
            const SizedBox(width: 6),
            _dexTabButton('纪念堂 ${state.memorials.length}',
                _dexTab == 'memorial', () => setState(() => _dexTab = 'memorial')),
          ],
        ),
        const SizedBox(height: 14),
        if (_dexTab == 'species')
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final b in BIOMES) ...[
                Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                          shape: BoxShape.circle, color: _safeColor(b.accentColor)),
                    ),
                    const SizedBox(width: 6),
                    Text(b.title,
                        style: TextStyle(
                            color: _oceanSky.withOpacity(0.75),
                            fontSize: 11,
                            fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final sp in speciesForBiome(b.id))
                      SizedBox(width: 348, child: _dexCard(state, sp)),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ],
          )
        else if (state.memorials.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 36),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: Colors.white.withOpacity(0.15),
                  style: BorderStyle.solid),
            ),
            child: Text('纪念堂还空着。每一条陪伴过你的小鱼，都会被温柔记住。',
                textAlign: TextAlign.center,
                style:
                    TextStyle(color: _oceanSky.withOpacity(0.5), fontSize: 12)),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in state.memorials.reversed)
                SizedBox(
                  width: 348,
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0x0DC4B5FD),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0x33C4B5FD)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.star,
                                size: 14, color: Color(0xFFFCD34D)),
                            const SizedBox(width: 6),
                            Text(m.name,
                                style: const TextStyle(
                                    color: Color(0xFFF0F9FF),
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold)),
                            const SizedBox(width: 6),
                            Text(m.speciesName,
                                style: TextStyle(
                                    color: _oceanSky.withOpacity(0.6),
                                    fontSize: 10)),
                            const Spacer(),
                            Text(m.departedDayKey,
                                style: TextStyle(
                                    color: _oceanSky.withOpacity(0.5),
                                    fontSize: 9,
                                    fontFamily: 'Menlo')),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text('“${m.farewellQuote}”',
                            style: TextStyle(
                                color: const Color(0xFFEDE9FE).withOpacity(0.8),
                                fontSize: 11,
                                height: 1.5)),
                        const SizedBox(height: 8),
                        Text(
                          '陪伴 ${m.companionDays} 天 · 第 ${m.generation} 代 · 孕育 ${m.offspringCount} 条后代${m.isVariant ? ' · 稀有变异' : ''}',
                          style: TextStyle(
                              color: _oceanSky.withOpacity(0.45),
                              fontSize: 9,
                              fontFamily: 'Menlo'),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }

  Widget _dexTabButton(String label, bool active, VoidCallback onTap) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: active
                ? _oceanSky.withOpacity(0.2)
                : Colors.white.withOpacity(0.04),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(label,
              style: TextStyle(
                  color: active
                      ? const Color(0xFFF0F9FF)
                      : _oceanSky.withOpacity(0.6),
                  fontSize: 11,
                  fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }

  Widget _dexCard(AquariumWorldState state, FishSpeciesSpec sp) {
    final discovered = _isDiscovered(state, sp.id);
    final dex = state.dexEntries[sp.id];
    return Opacity(
      opacity: discovered ? 1 : 0.7,
      child: _sheetCard(
        child: Row(
          children: [
            _thumb(sp.id, width: 56, height: 44),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(discovered ? sp.name : '？？？',
                          style: const TextStyle(
                              color: Color(0xFFF0F9FF),
                              fontSize: 12,
                              fontWeight: FontWeight.w600)),
                      _rarityChip(sp.rarity),
                      if (dex?.discoveredVariant == true)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0x2638BDF8),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text('变异已收录',
                              style: TextStyle(
                                  color: Color(0xFFBAE6FD), fontSize: 9)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                      discovered
                          ? sp.description
                          : '尚未在缸中遇见，去商店或孵化鱼卵解锁吧',
                      style: TextStyle(
                          color: _oceanSky.withOpacity(0.55),
                          fontSize: 10,
                          height: 1.4)),
                  if (discovered)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        '最高第 ${dex?.maxGeneration ?? 1} 代 · 累计养育 ${dex?.totalRaised ?? 0} 条',
                        style: TextStyle(
                            color: _oceanSky.withOpacity(0.45),
                            fontSize: 9,
                            fontFamily: 'Menlo'),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /* ── 奇遇 ── */
  Widget _wondersSheet(AquariumWorldState state, BiomeSpec biome) {
    final wonders = wondersForBiome(biome.id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('每个水景都有专属的随机奇遇时刻。手动触发可记录进奇遇手账；首次发现还能解锁额外贝壳币。',
            style: TextStyle(
                color: _oceanSky.withOpacity(0.6), fontSize: 11, height: 1.5)),
        const SizedBox(height: 12),
        for (final w in wonders)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _sheetCard(
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0x99102032),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(w.icon, style: const TextStyle(fontSize: 22)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(w.title,
                                style: const TextStyle(
                                    color: Color(0xFFF0F9FF),
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold)),
                            const SizedBox(width: 6),
                            if (state.discoveredWonderIds.contains(w.id))
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0x266EE7B7),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Text('已收录',
                                    style: TextStyle(
                                        color: Color(0xFFA7F3D0), fontSize: 9)),
                              )
                            else
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0x26FBBF24),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text('首次 +${w.rewardShells} 🐚',
                                    style: const TextStyle(
                                        color: Color(0xFFFDE68A), fontSize: 9)),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(w.subtitle,
                            style: TextStyle(
                                color: _oceanSky.withOpacity(0.55),
                                fontSize: 10,
                                height: 1.4)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  _primaryButton('触发', () => _triggerWonder(w)),
                ],
              ),
            ),
          ),
      ],
    );
  }

  /* ── 小鱼档案 ── */
  Widget _fishSheet(AquariumWorldState state) {
    final fish = _selectedFish;
    if (fish == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 36),
        child: Text('这条小鱼已经不在缸里了',
            textAlign: TextAlign.center,
            style: TextStyle(color: _oceanSky.withOpacity(0.5), fontSize: 12)),
      );
    }
    final spec = getSpecies(fish.speciesId);
    final personality = PERSONALITIES[fish.personalityId] ?? PERSONALITIES['philosopher']!;
    final stage = lifeStageOf(fish);
    final stageLabel = stage == 'PRIME' && fish.hasStarlightCharm
        ? '壮年 · 永恒'
        : LIFE_STAGES[stage]!.label;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _thumb(fish.speciesId, width: 80, height: 64),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      SizedBox(
                        width: 140,
                        height: 34,
                        child: TextField(
                          controller: _renameController,
                          maxLength: 10,
                          style: const TextStyle(
                              color: Color(0xFFF0F9FF),
                              fontSize: 14,
                              fontWeight: FontWeight.bold),
                          decoration: InputDecoration(
                            counterText: '',
                            filled: true,
                            fillColor: Colors.white.withOpacity(0.06),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 8),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                  color: Colors.white.withOpacity(0.15)),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                  color: Colors.white.withOpacity(0.15)),
                            ),
                          ),
                          onSubmitted: (_) => _applyRename(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _primaryButton('改名', _applyRename),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${spec.name} · ${spec.englishName}${fish.isVariant ? '  ${spec.variantName}' : ''}',
                    style: TextStyle(
                        color: _oceanSky.withOpacity(0.6), fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
                child: _statBox('成长阶段', stageLabel,
                    color: const Color(0xFFF0F9FF))),
            const SizedBox(width: 8),
            Expanded(
                child: _statBox('性格', personality.label,
                    color: const Color(0xFFF0F9FF))),
            const SizedBox(width: 8),
            Expanded(
                child: _statBox(
                    '健康',
                    ILLNESSES[fish.illnessId]?.label ?? '健康',
                    color: fish.illnessId == 'none'
                        ? const Color(0xFF6EE7B7)
                        : const Color(0xFFFDA4AF))),
          ],
        ),
        const SizedBox(height: 12),
        Text('${personality.tagline}。${spec.description}',
            style: TextStyle(
                color: _oceanSky.withOpacity(0.6), fontSize: 11, height: 1.5)),
        const SizedBox(height: 12),
        _sheetCard(
          child: Column(
            children: [
              _meterRow('饱腹', fish.satiety, const Color(0xFFFBBF24)),
              const SizedBox(height: 8),
              _meterRow('健康', fish.health, const Color(0xFF34D399)),
              const SizedBox(height: 8),
              _meterRow('心情', fish.mood, const Color(0xFFF472B6)),
              const SizedBox(height: 8),
              _meterRow(
                  '成长',
                  min(100.0, (fish.growthHours / 48) * 100),
                  const Color(0xFF38BDF8)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _miniStat('陪伴天数', '${companionDaysOf(fish)} 天')),
            const SizedBox(width: 8),
            Expanded(
                child: _miniStat('剩余陪伴',
                    fish.hasStarlightCharm ? '永恒' : '约 ${remainingDaysOf(fish)} 天')),
            const SizedBox(width: 8),
            Expanded(child: _miniStat('世代', '第 ${fish.generation} 代')),
            const SizedBox(width: 8),
            Expanded(child: _miniStat('孕育后代', '${fish.offspringCount} 条')),
          ],
        ),
        if (fish.parentNames.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text('父母：${fish.parentNames}',
              style:
                  TextStyle(color: _oceanSky.withOpacity(0.55), fontSize: 11)),
        ],
        const SizedBox(height: 12),
        _sheetCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('它的专属小传 / 口头禅',
                  style: TextStyle(
                      color: _oceanText.withOpacity(0.8),
                      fontSize: 11,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 32,
                      child: TextField(
                        controller: _quoteController,
                        maxLength: 80,
                        style: const TextStyle(
                            color: Color(0xFFF0F9FF), fontSize: 12),
                        decoration: InputDecoration(
                          counterText: '',
                          hintText: '写给这条小鱼的一句话…',
                          hintStyle: TextStyle(
                              color: _oceanSky.withOpacity(0.3), fontSize: 12),
                          filled: true,
                          fillColor: Colors.white.withOpacity(0.06),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide:
                                BorderSide(color: Colors.white.withOpacity(0.15)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide:
                                BorderSide(color: Colors.white.withOpacity(0.15)),
                          ),
                        ),
                        onSubmitted: (_) => _applyQuote(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _primaryButton('记下', _applyQuote),
                ],
              ),
              if (fish.favoriteQuote.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text('“${fish.favoriteQuote}”',
                      style: TextStyle(
                          color: _oceanSky.withOpacity(0.6),
                          fontSize: 11,
                          fontStyle: FontStyle.italic)),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _primaryButton(
              fish.hasStarlightCharm
                  ? '已佩戴星光守护符 · 永恒定格壮年'
                  : '佩戴星光守护符（持有 ${store.preloadItemCount('item_starlight_charm')}）',
              fish.hasStarlightCharm ? null : _applyCharm,
              tint: const Color(0xFFFDE047),
            ),
            _primaryButton('温柔放归', _applyRelease, tint: const Color(0xFFFDA4AF)),
          ],
        ),
      ],
    );
  }

  Widget _statBox(String label, String value, {required Color color}) {
    return _sheetCard(
      child: Column(
        children: [
          Text(label,
              style: TextStyle(color: _oceanSky.withOpacity(0.55), fontSize: 10)),
          const SizedBox(height: 2),
          Text(value,
              style: TextStyle(
                  color: color, fontSize: 12, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _miniStat(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(color: _oceanSky.withOpacity(0.5), fontSize: 10)),
          const SizedBox(height: 2),
          Text(value,
              style: const TextStyle(
                  color: Color(0xFFF0F9FF),
                  fontSize: 11,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _meterRow(String label, double value, Color color) {
    return Row(
      children: [
        SizedBox(
          width: 40,
          child: Text(label,
              style:
                  TextStyle(color: _oceanSky.withOpacity(0.7), fontSize: 11)),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: (value.clamp(0.0, 100.0)) / 100,
              minHeight: 6,
              backgroundColor: Colors.white.withOpacity(0.1),
              valueColor: AlwaysStoppedAnimation<Color>(color.withOpacity(0.8)),
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 30,
          child: Text('${value.round()}',
              textAlign: TextAlign.right,
              style: TextStyle(
                  color: _oceanSky.withOpacity(0.6),
                  fontSize: 10,
                  fontFamily: 'Menlo')),
        ),
      ],
    );
  }

  void _applyRename() {
    final fish = _selectedFish;
    if (fish == null) return;
    final res = store.renameFish(fish.id, _renameController.text);
    if (res.success) {
      final trimmed = _renameController.text.trim();
      _renameController.text =
          trimmed.length > 10 ? trimmed.substring(0, 10) : trimmed;
    }
    _handleResult(res);
  }

  void _applyQuote() {
    final fish = _selectedFish;
    if (fish == null) return;
    if (_quoteController.text.trim().isEmpty) {
      _showToast('先写一句话再记下吧', 1600);
      return;
    }
    store.recordFishQuote(fish.id, _quoteController.text);
    _showToast('已经记进它的小传里了', 1800);
  }

  void _applyCharm() {
    final fish = _selectedFish;
    if (fish == null) return;
    final res = store.equipStarlightCharm(fish.id);
    _handleResult(res, 2800);
  }

  void _applyRelease() {
    final fish = _selectedFish;
    if (fish == null) return;
    showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0B1D33),
        title: const Text('温柔放归',
            style: TextStyle(color: _oceanText, fontSize: 15)),
        content: Text(
          '确定要温柔放归「${fish.name}」吗？它会游向更远的水域，并获得一笔回礼贝壳币。',
          style: const TextStyle(color: _oceanText, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('再想想'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('确定放归'),
          ),
        ],
      ),
    ).then((ok) {
      if (ok != true || !mounted) return;
      final res = store.releaseFish(fish.id);
      if (res.success) {
        setState(() {
          _selectedFishId = null;
          _sheet = null;
        });
      }
      _handleResult(res, 2800);
    });
  }

  /* ── 手账 ── */
  Widget _ledgerSheet(AquariumWorldState state, TankBiomeState tank) {
    final timePhase = resolveTimePhase(
        state.lightingModeId, DateTime.now().millisecondsSinceEpoch);
    final phaseLabel = TIME_PHASE_LABELS[timePhase] ?? '';
    final lightingLabel = LIGHTING_MODES
        .firstWhere((m) => m.id == state.lightingModeId,
            orElse: () => LIGHTING_MODES[0])
        .label;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _ledgerStat(
                '水质',
                '${tank.waterQuality.floor()}%',
                color: tank.waterQuality >= 80
                    ? const Color(0xFF6EE7B7)
                    : tank.waterQuality >= 60
                        ? const Color(0xFFFCD34D)
                        : const Color(0xFFFDA4AF),
                child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: (tank.waterQuality / 100).clamp(0.0, 1.0),
                      minHeight: 4,
                      backgroundColor: Colors.white.withOpacity(0.1),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                          Color(0xFF38BDF8)),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _ledgerStat(
                '水温 · 光照',
                '${tank.temperatureC.toStringAsFixed(1)}°C',
                color: const Color(0xFFF0F9FF),
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('$phaseLabel · $lightingLabel',
                      style: TextStyle(
                          color: _oceanSky.withOpacity(0.55), fontSize: 10)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _ledgerStat(
                '鱼群 / 鱼卵',
                '${tank.fishes.length} / $MAX_FISH_PER_TANK',
                color: const Color(0xFFF0F9FF),
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('鱼卵 ${tank.eggs.length} 枚',
                      style: TextStyle(
                          color: _oceanSky.withOpacity(0.55), fontSize: 10)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _ledgerStat(
                '陪伴记录',
                '投喂 ${state.totalFeeds} 次',
                color: const Color(0xFFF0F9FF),
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                      '换水 ${state.totalCleanings} 次 · 孵化 ${state.totalHatched} 条',
                      style: TextStyle(
                          color: _oceanSky.withOpacity(0.55), fontSize: 10)),
                ),
              ),
            ),
          ],
        ),
        if (tank.eggs.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('孵化中的鱼卵',
              style: TextStyle(
                  color: _oceanSky.withOpacity(0.8),
                  fontSize: 12,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          for (final egg in tank.eggs)
            Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0x0FF472B6),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0x33F472B6)),
              ),
              child: Row(
                children: [
                  const Text('🥚', style: TextStyle(fontSize: 13)),
                  const SizedBox(width: 8),
                  Text(_speciesName(egg.speciesId),
                      style: const TextStyle(
                          color: Color(0xFFFDF2F8),
                          fontSize: 11,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('第 ${egg.generation} 代 · ${egg.parentNames}',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: const Color(0xFFFBCFE8).withOpacity(0.6),
                            fontSize: 11)),
                  ),
                  Text(_remainingHatchText(egg.hatchHoursRemaining),
                      style: TextStyle(
                          color: const Color(0xFFFBCFE8).withOpacity(0.6),
                          fontSize: 10,
                          fontFamily: 'Menlo')),
                  const SizedBox(width: 8),
                  _primaryButton('立即孵化', () => _hatch(egg.id),
                      tint: const Color(0xFFF9A8D4)),
                ],
              ),
            ),
        ],
        const SizedBox(height: 16),
        Text('缸中鱼群（${tank.fishes.length}）',
            style: TextStyle(
                color: _oceanSky.withOpacity(0.8),
                fontSize: 12,
                fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final f in tank.fishes)
              SizedBox(
                width: 348,
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    onTap: () => _openFishSheet(f),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.03),
                        borderRadius: BorderRadius.circular(12),
                        border:
                            Border.all(color: Colors.white.withOpacity(0.1)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _safeColor(f.primaryColor)),
                          ),
                          const SizedBox(width: 8),
                          Text(f.name,
                              style: const TextStyle(
                                  color: Color(0xFFF0F9FF),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600)),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(_speciesName(f.speciesId),
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    color: _oceanSky.withOpacity(0.55),
                                    fontSize: 10)),
                          ),
                          if (f.hasStarlightCharm)
                            const Padding(
                              padding: EdgeInsets.only(right: 4),
                              child: Text('🌟',
                                  style: TextStyle(fontSize: 10)),
                            ),
                          if (f.isVariant)
                            Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 1),
                                decoration: BoxDecoration(
                                  color: const Color(0x2638BDF8),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Text('变异',
                                    style: TextStyle(
                                        color: Color(0xFFBAE6FD), fontSize: 9)),
                              ),
                            ),
                          if (f.illnessId != 'none')
                            Text(ILLNESSES[f.illnessId]?.label ?? '生病',
                                style: const TextStyle(
                                    color: Color(0xFFFDA4AF), fontSize: 10))
                          else
                            Text('${f.satiety.round()}%',
                                style: TextStyle(
                                    color: _oceanSky.withOpacity(0.45),
                                    fontSize: 10,
                                    fontFamily: 'Menlo')),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Text('最近手账',
            style: TextStyle(
                color: _oceanSky.withOpacity(0.8),
                fontSize: 12,
                fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        if (state.recentLog.isEmpty)
          Text('还没有记录，投喂或换水试试吧。',
              style: TextStyle(color: _oceanSky.withOpacity(0.45), fontSize: 11))
        else
          for (final line in state.recentLog.reversed)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.03),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(line,
                  style: TextStyle(
                      color: _oceanText.withOpacity(0.75),
                      fontSize: 11,
                      height: 1.5)),
            ),
      ],
    );
  }

  Widget _ledgerStat(String label, String value,
      {required Color color, Widget? child}) {
    return _sheetCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(color: _oceanSky.withOpacity(0.55), fontSize: 10)),
          const SizedBox(height: 4),
          Text(value,
              style: TextStyle(
                  color: color, fontSize: 17, fontWeight: FontWeight.w800)),
          if (child != null) child,
        ],
      ),
    );
  }

  /* ── 设置 ── */
  Widget _settingsSheet(AquariumWorldState state, TankBiomeState tank) {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final canCheckIn = state.lastDailyCheckInDay != dayKey(nowMs);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('水族灯光',
            style: TextStyle(
                color: _oceanSky.withOpacity(0.8),
                fontSize: 12,
                fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final m in LIGHTING_MODES)
              _choiceButton(
                m.label,
                state.lightingModeId == m.id,
                () => store.setLightingMode(m.id),
                activeColor: const Color(0xFFFCD34D),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Text('画面皮肤',
            style: TextStyle(
                color: _oceanSky.withOpacity(0.8),
                fontSize: 12,
                fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final entry in SKIN_LABELS.entries)
              SizedBox(
                width: 180,
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    onTap: () => store.setVisualSkin(entry.key),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: state.visualSkinId == entry.key
                            ? const Color(0x26F0ABFC)
                            : Colors.white.withOpacity(0.03),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: state.visualSkinId == entry.key
                              ? const Color(0x80F0ABFC)
                              : Colors.white.withOpacity(0.1),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(entry.value['label'] ?? '',
                              style: TextStyle(
                                  color: state.visualSkinId == entry.key
                                      ? const Color(0xFFF5D0FE)
                                      : _oceanText.withOpacity(0.75),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600)),
                          const SizedBox(height: 2),
                          Text(
                            entry.key == 'realistic'
                                ? '实景底图与高清柔性网格'
                                : '清透矢量手绘风',
                            style: TextStyle(
                                color: _oceanSky.withOpacity(0.5),
                                fontSize: 10),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        _settingsRow(
          title: '慢时光 · 悠长陪伴',
          subtitle: '开启后鱼儿的寿命流逝减半，可以更久地陪着你',
          trailing: Switch(
            value: state.slowLifespanMode,
            onChanged: (_) {
              store.toggleSlowLifespanMode();
              _showToast(
                  store.state.slowLifespanMode ? '已开启慢时光模式' : '已关闭慢时光模式');
            },
            activeColor: const Color(0xFF6EE7B7),
          ),
        ),
        const SizedBox(height: 10),
        _settingsRow(
          title: '每日赏鱼打卡',
          subtitle: '每天来看看鱼儿，可领取一份贝壳币回礼',
          tint: const Color(0xFFFDE68A),
          trailing: _primaryButton(
            canCheckIn ? '领取今日回礼' : '今日已领取',
            canCheckIn
                ? () {
                    final res = store.claimDailyVisitReward(nowMs);
                    _handleResult(res, 2800);
                  }
                : null,
            tint: const Color(0xFFFDE68A),
          ),
        ),
        const SizedBox(height: 10),
        _settingsRow(
          title: '重新养一缸',
          subtitle: '清空本地存档并恢复初始鱼群，此操作不可恢复',
          tint: const Color(0xFFFDA4AF),
          trailing: _primaryButton(
            '重置鱼缸',
            () => _confirmReset(),
            tint: const Color(0xFFFDA4AF),
          ),
        ),
        const SizedBox(height: 14),
        Center(
          child: Text(
            '存档保存在本机，每 20 秒与真实时间同步一次，离线期间最多推演 72 小时；离开页面时会立即保存。',
            textAlign: TextAlign.center,
            style: TextStyle(color: _oceanSky.withOpacity(0.4), fontSize: 10),
          ),
        ),
      ],
    );
  }

  Widget _choiceButton(String label, bool active, VoidCallback onTap,
      {Color? activeColor}) {
    final tint = activeColor ?? _oceanSky;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: active ? tint.withOpacity(0.15) : Colors.white.withOpacity(0.03),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
                color: active
                    ? tint.withOpacity(0.5)
                    : Colors.white.withOpacity(0.1)),
          ),
          child: Text(label,
              style: TextStyle(
                  color: active
                      ? tint.withOpacity(0.95)
                      : _oceanText.withOpacity(0.75),
                  fontSize: 11,
                  fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }

  Widget _settingsRow({
    required String title,
    required String subtitle,
    required Widget trailing,
    Color? tint,
  }) {
    final t = tint ?? _oceanSky;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: t.withOpacity(0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: t.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        color: t.withOpacity(0.9),
                        fontSize: 12,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: TextStyle(color: t.withOpacity(0.55), fontSize: 10)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          trailing,
        ],
      ),
    );
  }

  void _confirmReset() {
    showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0B1D33),
        title: const Text('重置鱼缸',
            style: TextStyle(color: _oceanText, fontSize: 15)),
        content: const Text(
          '确定要重置鱼缸吗？当前所有鱼群、图鉴、造景与贝壳币都会清空。',
          style: TextStyle(color: _oceanText, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('确定重置'),
          ),
        ],
      ),
    ).then((ok) {
      if (ok != true || !mounted) return;
      store.resetAquarium();
      engine.syncFromTank(store.currentTank(),
          DateTime.now().millisecondsSinceEpoch);
      setState(() {
        _selectedFishId = null;
        _panProgress = 0.5;
        _panVelocity = 0;
        _sheet = null;
      });
      _showToast('已注入一缸崭新的活水', 2200);
    });
  }
}

class _DockDivider extends StatelessWidget {
  const _DockDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 20,
      margin: const EdgeInsets.symmetric(horizontal: 6),
      color: Colors.white.withOpacity(0.1),
    );
  }
}

class _AquariumFrameNotifier extends ChangeNotifier {
  void tick() => notifyListeners();
}

class _AquariumPainter extends CustomPainter {
  final _AquariumPageState state;
  final AquariumSimEngine engine;
  final AquariumWorldStore store;
  final _AquariumFrameNotifier frame;
  final String timePhase;
  final String visualSkin;
  final double panProgress;
  final List<FishEggEntity> eggs;
  final String? selectedFishId;

  _AquariumPainter({
    required this.state,
    required this.engine,
    required this.store,
    required this.frame,
    required this.timePhase,
    required this.visualSkin,
    required this.panProgress,
    required this.eggs,
    required this.selectedFishId,
  }) : super(repaint: frame);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 1 || size.height <= 1) return;
    if (!AquariumAssets.ready) {
      final paint = Paint()
        ..shader = ui.Gradient.linear(
          const Offset(0, 0),
          Offset(0, size.height),
          [const Color(0xFF082A48), const Color(0xFF03111F)],
        );
      canvas.drawRect(Offset.zero & size, paint);
      return;
    }
    final currentEngine = state.engine;
    final livePhase = resolveTimePhase(store.state.lightingModeId,
        DateTime.now().millisecondsSinceEpoch);
    renderAquarium(
      canvas,
      currentEngine,
      AquariumRenderOptions(
        viewW: size.width,
        viewH: size.height,
        timePhase: livePhase,
        eggs: store.currentTank().eggs,
        selectedFishId: state._selectedFishId,
        visualSkin: store.state.visualSkinId,
        panProgress: state._panProgress,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant _AquariumPainter oldDelegate) => false;
}
