import 'dart:async';
import 'dart:math';

import 'package:android_tool/page/aquarium/aquarium_assets.dart';
import 'package:android_tool/page/aquarium/aquarium_catalog.dart';
import 'package:android_tool/page/aquarium/aquarium_renderer.dart';
import 'package:android_tool/page/aquarium/aquarium_sim.dart';
import 'package:android_tool/page/aquarium/aquarium_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// 侧边栏迷你鱼缸挂件：常驻实时游动的浮光鱼缸入口。
class AquariumMiniTank extends StatefulWidget {
  final VoidCallback onTap;
  final bool paused;

  const AquariumMiniTank({Key? key, required this.onTap, this.paused = false})
      : super(key: key);

  @override
  State<AquariumMiniTank> createState() => _AquariumMiniTankState();
}

class _AquariumMiniTankState extends State<AquariumMiniTank>
    with SingleTickerProviderStateMixin {
  final AquariumWorldStore store = AquariumWorldStore.instance;
  final AquariumSimEngine engine = AquariumSimEngine();
  final _MiniFrameNotifier _frame = _MiniFrameNotifier();

  Ticker? _ticker;
  Duration? _lastElapsed;
  Timer? _clockTimer;
  double _lastPaintMs = 0;
  bool _hover = false;

  @override
  void initState() {
    super.initState();
    store.addListener(_onStoreChanged);
    store.init().then((_) {
      if (!mounted) return;
      engine.syncFromTank(store.currentTank(),
          DateTime.now().millisecondsSinceEpoch);
      setState(() {});
    });
    AquariumAssets.preload().then((_) {
      if (mounted) setState(() {});
    });
    _ticker = createTicker(_onTick)..start();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && !widget.paused) setState(() {});
    });
  }

  @override
  void didUpdateWidget(covariant AquariumMiniTank oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.paused && oldWidget.paused) {
      _lastElapsed = null;
    }
  }

  @override
  void dispose() {
    store.removeListener(_onStoreChanged);
    _ticker?.dispose();
    _clockTimer?.cancel();
    super.dispose();
  }

  void _onStoreChanged() {
    if (!mounted) return;
    engine.syncFromTank(store.currentTank(),
        DateTime.now().millisecondsSinceEpoch);
    setState(() {});
  }

  void _onTick(Duration elapsed) {
    if (widget.paused) return;
    final last = _lastElapsed ?? elapsed;
    final dt = (elapsed - last).inMicroseconds / 1000000;
    _lastElapsed = elapsed;
    if (dt <= 0) return;
    // ~30fps，降低侧边栏常驻渲染开销
    final ms = elapsed.inMilliseconds.toDouble();
    if (ms - _lastPaintMs < 32) return;
    _lastPaintMs = ms;
    final clampedDt = dt.clamp(0.001, 0.06);
    if (!AquariumAssets.ready) {
      _frame.tick();
      return;
    }
    // 迷你缸逻辑尺寸约 200×118
    const w = 200.0;
    const ratio = 4.0 / 3.0;
    engine.step(clampedDt, w * WORLD_WIDTH_MULT, w / ratio,
        DateTime.now().millisecondsSinceEpoch);
    _frame.tick();
  }

  @override
  Widget build(BuildContext context) {
    final tank = store.currentTank();
    final biome = biomeFromId(tank.biomeId);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 128,
          decoration: BoxDecoration(
            color: const Color(0xFF04203A),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _hover
                  ? const Color(0xFF7DD3FC).withOpacity(0.65)
                  : const Color(0xFFE4E8F0),
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F172A).withOpacity(_hover ? 0.18 : 0.08),
                blurRadius: _hover ? 14 : 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(
                painter: _MiniAquariumPainter(
                  store: store,
                  engine: engine,
                  frame: _frame,
                  storeReady: true,
                ),
              ),
              Positioned(
                left: 8,
                top: 7,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0x99020817),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(hexToArgb(biome.accentColor)),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        biome.title,
                        style: const TextStyle(
                          color: Color(0xFFE0F2FE),
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                right: 8,
                top: 7,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0x99020817),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '浮光鱼缸',
                    style: TextStyle(
                      color: const Color(0xFFBAE6FD).withOpacity(0.9),
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              if (!AquariumAssets.ready)
                const Center(
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFF7DD3FC),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniFrameNotifier extends ChangeNotifier {
  void tick() => notifyListeners();
}

class _MiniAquariumPainter extends CustomPainter {
  final AquariumWorldStore store;
  final AquariumSimEngine engine;
  final _MiniFrameNotifier frame;
  final bool storeReady;

  _MiniAquariumPainter({
    required this.store,
    required this.engine,
    required this.frame,
    required this.storeReady,
  }) : super(repaint: frame);

  @override
  void paint(Canvas canvas, Size size) {
    final isTopDown = engine.biomeId == 'koi_pond';
    // 迷你缸使用略高于卡片的逻辑高度，避免鱼太小
    final logicalH = isTopDown ? size.height : max(size.height, size.width / 1.5);
    final scale = size.height / logicalH;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(0, (size.height - logicalH * scale) / 2);
    canvas.scale(scale, scale);
    if (!AquariumAssets.ready) {
      final paint = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF082A48), Color(0xFF03111F)],
        ).createShader(Rect.fromLTWH(0, 0, size.width, logicalH));
      canvas.drawRect(Rect.fromLTWH(0, 0, size.width, logicalH), paint);
      canvas.restore();
      return;
    }
    final phase = resolveTimePhase(store.state.lightingModeId,
        DateTime.now().millisecondsSinceEpoch);
    renderAquarium(
      canvas,
      engine,
      AquariumRenderOptions(
        viewW: size.width,
        viewH: logicalH,
        timePhase: phase,
        eggs: store.currentTank().eggs,
        selectedFishId: null,
        visualSkin: store.state.visualSkinId,
        panProgress: 0.5,
      ),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MiniAquariumPainter oldDelegate) => false;
}
