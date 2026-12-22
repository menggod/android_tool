import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:android_tool/page/aquarium/aquarium_assets.dart';
import 'package:android_tool/page/aquarium/aquarium_catalog.dart';
import 'package:android_tool/page/aquarium/aquarium_models.dart';
import 'package:android_tool/page/aquarium/aquarium_sim.dart';
import 'package:flutter/material.dart';

/// 3.0× 全景宽幅
const double WORLD_WIDTH_MULT = 3.0;
const double _PI = pi;
const double _DEG = pi / 180;

class AquariumRenderOptions {
  final double viewW;
  final double viewH;
  final String timePhase;
  final List<FishEggEntity> eggs;
  final String? selectedFishId;
  final String visualSkin;
  final double panProgress;

  const AquariumRenderOptions({
    required this.viewW,
    required this.viewH,
    required this.timePhase,
    required this.eggs,
    required this.selectedFishId,
    required this.visualSkin,
    required this.panProgress,
  });
}

Color _c(String hex, [double alpha = 1]) => Color(hexToArgb(hex, alpha));

double _clamp(double v, double lo, double hi) => max(lo, min(hi, v));

Paint _fill(Color c) => Paint()..color = c;
Paint _stroke(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w;

Paint _vGradientPaint(double y, double h, List<Color> colors, List<double> stops) {
  return Paint()
    ..shader = ui.Gradient.linear(Offset(0, y), Offset(0, y + h), colors, stops);
}

Paint _imagePaint(String hazeColor, double hazeRatio, bool desat, [double alpha = 1]) {
  final paint = Paint()..filterQuality = FilterQuality.medium;
  if (desat) {
    // saturation ~0.42 去饱和近似（病鱼）
    const s = 0.42;
    final inv = 1 - s;
    final r = 0.2126 * inv;
    final g = 0.7152 * inv;
    final b = 0.0722 * inv;
    paint.colorFilter = ColorFilter.matrix([
      r + s, g, b, 0, 0,
      r, g + s, b, 0, 0,
      r, g, b + s, 0, 0,
      0, 0, 0, alpha, 0,
    ]);
  } else if (hazeRatio > 0.01) {
    paint.colorFilter = ColorFilter.mode(
      _c(hazeColor, _clamp(hazeRatio, 0, 1) * alpha),
      BlendMode.srcATop,
    );
  } else if (alpha < 0.99) {
    paint.colorFilter = ColorFilter.mode(
      Color.fromRGBO(255, 255, 255, alpha),
      BlendMode.dstIn,
    );
  }
  return paint;
}

class _Palette {
  final String top;
  final String mid;
  final String deep;
  const _Palette(this.top, this.mid, this.deep);
}

_Palette _sideWaterPalette(bool isMarine, String phase) {
  if (isMarine) {
    switch (phase) {
      case 'DAWN':
        return const _Palette('#38A3D1', '#135E96', '#0A2E52');
      case 'DAY':
        return const _Palette('#1995D8', '#0A5CA8', '#062A56');
      case 'DUSK':
        return const _Palette('#3B7AA8', '#1A4578', '#0B2142');
      default:
        return const _Palette('#0E3868', '#082048', '#041028');
    }
  }
  switch (phase) {
    case 'DAWN':
      return const _Palette('#7CD4C4', '#2E8B7A', '#14423A');
    case 'DAY':
      return const _Palette('#72D2D0', '#288B8C', '#12464B');
    case 'DUSK':
      return const _Palette('#6DA69C', '#2B625D', '#143133');
    default:
      return const _Palette('#154752', '#0B2C38', '#061822');
  }
}

/* ─────────────────────────── 通用绘制辅助 ─────────────────────────── */

void _drawBitmapCover(Canvas canvas, ui.Image img, double w, double h) {
  final bw = img.width.toDouble();
  final bh = img.height.toDouble();
  if (bw <= 0 || bh <= 0) return;
  final scale = max(w / bw, h / bh);
  final srcW = _clamp(w / scale, 1, bw);
  final srcH = _clamp(h / scale, 1, bh);
  final x0 = max(0.0, (bw - srcW) / 2);
  final y0 = max(0.0, (bh - srcH) / 2);
  canvas.drawImageRect(
    img,
    Rect.fromLTWH(x0, y0, srcW, srcH),
    Rect.fromLTWH(0, 0, w, h),
    Paint()..filterQuality = FilterQuality.medium,
  );
}

void _drawBitmapPanorama(Canvas canvas, ui.Image img, double w, double h) {
  final bw = img.width.toDouble();
  final bh = img.height.toDouble();
  if (bw <= 0 || bh <= 0) return;
  final tileW = (bw * h) / bh;
  if (tileW >= w) {
    _drawBitmapCover(canvas, img, w, h);
    return;
  }
  final tiles = (w / tileW).ceil();
  final paint = Paint()..filterQuality = FilterQuality.medium;
  for (var i = 0; i < tiles; i++) {
    final x = i * tileW;
    if (i % 2 == 0) {
      canvas.drawImageRect(
        img,
        Rect.fromLTWH(0, 0, bw, bh),
        Rect.fromLTWH(x, 0, tileW + 0.5, h),
        paint,
      );
    } else {
      canvas.save();
      canvas.translate(x + tileW, 0);
      canvas.scale(-1, 1);
      canvas.drawImageRect(
        img,
        Rect.fromLTWH(0, 0, bw, bh),
        Rect.fromLTWH(0, 0, tileW + 0.5, h),
        paint,
      );
      canvas.restore();
    }
  }
}

void _ellipseRadial(Canvas canvas, double x, double y, double rx, double ry,
    List<Color> colors, List<double> stops) {
  if (rx <= 0.001) return;
  canvas.save();
  canvas.translate(x, y);
  canvas.scale(1, ry / max(0.001, rx));
  final paint = Paint()
    ..shader = ui.Gradient.radial(Offset.zero, rx, colors, stops);
  canvas.drawCircle(Offset.zero, rx, paint);
  canvas.restore();
}

/* ─────────────────────────── 光照 / 水体背景 ─────────────────────────── */

void _drawRealisticLightingOverlay(
    Canvas canvas, double w, double h, bool isMarine, String phase) {
  if (phase == 'DAY') return;
  List<Color> colors;
  if (phase == 'DAWN') {
    colors = [_c('#FFE4B5', 0x1c / 255), _c('#0EA5E9', 0x18 / 255)];
  } else if (phase == 'DUSK') {
    colors = [_c('#F59E0B', 0x28 / 255), _c('#1E3A8A', 0x26 / 255)];
  } else if (isMarine) {
    colors = [_c('#051D3E', 0x32 / 255), _c('#03122A', 0x4a / 255)];
  } else {
    colors = [_c('#06222B', 0x36 / 255), _c('#04151C', 0x4e / 255)];
  }
  canvas.drawRect(
    Rect.fromLTWH(0, 0, w, h),
    _vGradientPaint(0, h, colors, const [0, 1]),
  );
}

void _drawSideWaterSurface(Canvas canvas, double w, double h, double t,
    bool isMarine, String phase, bool subtle) {
  final surfaceH = h * 0.11;
  final mult = subtle ? 0.45 : 1.0;
  final glintAlpha = (phase == 'NIGHT' ? 0.14 : 0.34) * mult;
  canvas.drawRect(
    Rect.fromLTWH(0, 0, w, surfaceH),
    _vGradientPaint(0, surfaceH, [
      _c('#FFFFFF', glintAlpha),
      _c(isMarine ? '#7DD3FC' : '#A7F3D0', glintAlpha * 0.45),
      _c('#FFFFFF', 0),
    ], const [0, 0.45, 1]),
  );

  final baseY = h * 0.055;
  final path = Path()..moveTo(0, 0)..lineTo(0, baseY);
  const steps = 28;
  for (var i = 0; i <= steps; i++) {
    final fx = i / steps;
    final wy = baseY +
        sin(fx * 10 + t * 2.2) * h * 0.008 +
        cos(fx * 17 - t * 1.5) * h * 0.004;
    path.lineTo(fx * w, wy);
  }
  path
    ..lineTo(w, 0)
    ..close();
  canvas.drawPath(
    path,
    _vGradientPaint(0, baseY + h * 0.02, [
      _c('#FFFFFF', glintAlpha * 0.85),
      _c('#FFFFFF', glintAlpha * 0.12),
    ], const [0, 1]),
  );
}

void _drawVolumetricRays(Canvas canvas, double w, double h, double t,
    bool isMarine, String phase, bool subtle) {
  final mult = subtle ? 0.52 : 1.0;
  final baseAlpha = phase == 'DAY'
      ? 0.13
      : phase == 'DAWN'
          ? 0.11
          : phase == 'DUSK'
              ? 0.1
              : 0.06;
  final rayAlpha = baseAlpha * mult;
  final rayColor = phase == 'DUSK'
      ? '#FDE68A'
      : phase == 'NIGHT'
          ? '#7DD3FC'
          : isMarine
              ? '#BAE6FD'
              : '#D1FAE5';
  const centers = [0.18, 0.42, 0.64, 0.85];
  for (var idx = 0; idx < centers.length; idx++) {
    final sway = sin(t * 0.45 + idx * 1.6) * 0.03;
    final topX = (centers[idx] + sway) * w;
    final topHalf = w * (0.045 + (idx % 2) * 0.02);
    final botX = topX + w * 0.1;
    final botHalf = topHalf * 2.4;
    final pulse = 0.72 + 0.28 * sin(t * 0.8 + idx * 2.1);
    final path = Path()
      ..moveTo(topX - topHalf, 0)
      ..lineTo(topX + topHalf, 0)
      ..lineTo(botX + botHalf, h * 0.88)
      ..lineTo(botX - botHalf, h * 0.88)
      ..close();
    canvas.drawPath(
      path,
      _vGradientPaint(0, h * 0.88, [
        _c(rayColor, rayAlpha * pulse),
        _c(rayColor, rayAlpha * 0.35 * pulse),
        _c(rayColor, 0),
      ], const [0, 0.4, 1]),
    );
  }
}

void _drawDistantSilhouette(
    Canvas canvas, double w, double h, bool isMarine, String deepColor) {
  final path = Path()
    ..moveTo(0, h * 0.84)
    ..cubicTo(w * 0.14, h * 0.66, w * 0.28, h * 0.72, w * 0.42, h * 0.81)
    ..cubicTo(w * 0.58, h * 0.85, w * 0.74, h * 0.62, w * 0.88, h * 0.7)
    ..lineTo(w, h * 0.78)
    ..lineTo(w, h)
    ..lineTo(0, h)
    ..close();
  canvas.drawPath(path, _fill(_c(isMarine ? '#0C3B66' : '#114B44', 0.55)));
}

void _drawSandBedAndCaustics(Canvas canvas, double w, double h, double t,
    bool isMarine, String phase) {
  final sandTop = h * 0.745;
  final path = Path()
    ..moveTo(0, sandTop + h * 0.015)
    ..cubicTo(w * 0.25, sandTop - h * 0.015, w * 0.62, sandTop + h * 0.025, w, sandTop)
    ..lineTo(w, h)
    ..lineTo(0, h)
    ..close();
  final colors = phase == 'NIGHT' && isMarine
      ? ['#284D6E', '#142A42']
      : phase == 'NIGHT'
          ? ['#294947', '#122626']
          : isMarine
              ? ['#BFDDF0', '#7DA9C9', '#4C779A']
              : ['#D9D2BE', '#A9A28E', '#6B6A5A'];
  final stops = List<double>.generate(
      colors.length, (i) => i / (colors.length - 1));
  canvas.drawPath(
    path,
    _vGradientPaint(sandTop, h - sandTop, colors.map(_c).toList(), stops),
  );

  final causticAlpha = phase == 'NIGHT' ? 0.07 : 0.2;
  for (var i = 0; i < 8; i++) {
    final cx = (((i * 0.145 + sin(t * 0.7 + i) * 0.025) % 1) + 1) % 1 * w;
    final cy = sandTop + h * (0.04 + (i % 3) * 0.032);
    final rx = w * (0.06 + (i % 2) * 0.035);
    final ry = h * 0.012;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, cy), width: rx * 2, height: ry * 2),
      _fill(_c('#FFFFFF', causticAlpha * (0.6 + 0.4 * sin(t * 1.8 + i * 1.3)))),
    );
  }
}

void _drawRealisticSandCaustics(
    Canvas canvas, double w, double h, double t, String phase) {
  final alpha = phase == 'NIGHT' ? 0.05 : 0.14;
  for (var i = 0; i < 6; i++) {
    final cx = (((i * 0.18 + 0.08 + sin(t * 0.7 + i * 1.4) * 0.03) % 1) + 1) % 1 * w;
    final cy = h * (0.76 + (i % 3) * 0.028);
    final rx = w * (0.065 + (i % 2) * 0.03);
    final ry = h * 0.01;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, cy), width: rx * 2, height: ry * 2),
      _fill(_c('#E0F2FE', alpha * (0.55 + 0.45 * sin(t * 1.9 + i)))),
    );
  }
}

void _drawMarineSnowParticles(
    Canvas canvas, double w, double h, double t, String phase) {
  final baseAlpha = phase == 'NIGHT' ? 0.22 : 0.34;
  for (var i = 0; i < 26; i++) {
    final seed = i * 1.618034;
    final px = ((((seed * 0.73 +
                        t * (0.004 + (i % 4) * 0.0018) +
                        sin(t * 0.45 + seed) * 0.008) %
                    1) +
                1) %
            1) *
        w;
    final py = ((((seed * 0.41 +
                        0.12 +
                        cos(t * 0.32 + seed * 1.7) * 0.015) %
                    0.76) +
                0.76) %
            0.76 +
        0.08) *
        h;
    final r = 1.1 + (i % 3) * 0.75;
    final twinkle = 0.45 + 0.55 * sin(t * 1.3 + seed * 3.1);
    canvas.drawCircle(
        Offset(px, py), r, _fill(_c('#DFF6FF', baseAlpha * twinkle)));
  }
}

/* ─────────────────────────── 摆件 3D 层 ─────────────────────────── */

class _ScapeProp {
  final ui.Image img;
  final double xRatio;
  final double bottomYRatio;
  final double z;
  final double widthUnit;
  final double swayAmp;
  final double swaySpeed;
  final bool isAnemone;
  final bool flipX;
  final bool groundShadow;
  final double hazeBoost;

  _ScapeProp({
    required this.img,
    required this.xRatio,
    required this.bottomYRatio,
    required this.z,
    required this.widthUnit,
    this.swayAmp = 0,
    this.swaySpeed = 0.72,
    this.isAnemone = false,
    this.flipX = false,
    this.groundShadow = true,
    this.hazeBoost = 0,
  });
}

List<_ScapeProp> _buildPlacedProps(AquariumSimEngine engine) {
  final list = <_ScapeProp>[];
  final isMarine = engine.biomeId == 'marine_reef';
  void push(String file, double xRatio, double bottomY, double z,
      double widthUnit,
      {double swayAmp = 0,
      double swaySpeed = 0.72,
      bool isAnemone = false,
      bool flipX = false,
      bool groundShadow = true,
      double hazeBoost = 0}) {
    final img = AquariumAssets.getImage(file);
    if (img == null) return;
    list.add(_ScapeProp(
      img: img,
      xRatio: xRatio,
      bottomYRatio: bottomY,
      z: z,
      widthUnit: widthUnit,
      swayAmp: swayAmp,
      swaySpeed: swaySpeed,
      isAnemone: isAnemone,
      flipX: flipX,
      groundShadow: groundShadow,
      hazeBoost: hazeBoost,
    ));
  }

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

  engine.placedDecor.forEach((slotId, decorId) {
    final decor = getDecor(decorId);
    if (decor == null) return;
    final c = (isMarine ? marineCoords : freshCoords)[slotId];
    if (c == null) return;
    final xRatio = c[0];
    final bottomY = c[1];
    final zDepth = c[2];
    if (isMarine) {
      switch (decor.id) {
        case 'decor_marine_acropora':
          push('scape_live_rock.png', xRatio, bottomY + 0.01, zDepth + 0.025, 0.28);
          push('scape_coral_acropora.png', xRatio, bottomY - 0.046,
              zDepth - 0.005, 0.24,
              groundShadow: false);
          break;
        case 'decor_marine_seafan':
          push('scape_live_rock.png', xRatio, bottomY + 0.01, zDepth + 0.025,
              0.25, flipX: true);
          push('scape_coral_seafan.png', xRatio, bottomY - 0.044,
              zDepth - 0.005, 0.22,
              swayAmp: 0.02, swaySpeed: 0.58, flipX: true, groundShadow: false);
          break;
        case 'decor_marine_anemone':
          push('scape_anemone.png', xRatio, bottomY + 0.008, zDepth, 0.165,
              isAnemone: true);
          break;
        case 'decor_marine_volcano':
          push('scape_dragon_rock.png', xRatio, bottomY + 0.008, zDepth, 0.26);
          break;
        case 'decor_marine_shipwreck':
          push('scape_live_rock.png', xRatio, bottomY + 0.01, zDepth, 0.28);
          break;
      }
    } else if (engine.biomeId == 'freshwater_planted') {
      switch (decor.id) {
        case 'decor_fresh_driftwood':
          push('scape_driftwood.png', xRatio, bottomY + 0.008, zDepth, 0.36);
          break;
        case 'decor_fresh_valisneria':
          push('scape_plant_valis.png', xRatio, bottomY + 0.006, zDepth, 0.22,
              swayAmp: 0.032, swaySpeed: 0.72, groundShadow: false);
          break;
        case 'decor_fresh_red_rotala':
          push('scape_plant_rotala.png', xRatio, bottomY + 0.006, zDepth, 0.23,
              swayAmp: 0.028, swaySpeed: 0.7, groundShadow: false);
          break;
        case 'decor_fresh_moss_stone':
          push('scape_moss_pebbles.png', xRatio, bottomY + 0.008, zDepth, 0.24);
          break;
        case 'decor_fresh_shrine_arch':
          push('scape_stone_arch.png', xRatio, bottomY + 0.01, zDepth, 0.32);
          break;
      }
    }
  });
  if (isMarine && !list.any((p) => p.isAnemone)) {
    push('scape_anemone.png', 0.382, 0.796, 0.56, 0.145, isAnemone: true);
  }
  return list;
}

void _drawProp(Canvas canvas, _ScapeProp prop, double worldW, double viewH,
    double unit, double t, String hazeColor, String phase) {
  final iw = prop.img.width.toDouble();
  final ih = prop.img.height.toDouble();
  final drawW = unit * prop.widthUnit;
  final drawH = drawW * (ih / max(1.0, iw));
  final cx = prop.xRatio * worldW;
  final bottomY = prop.bottomYRatio * viewH;
  final centerY = bottomY - drawH * 0.5;

  if (prop.groundShadow) {
    _ellipseRadial(canvas, cx, bottomY - drawH * 0.03, drawW * 0.52,
        drawH * 0.22, [
      const Color(0x7A06192B),
      const Color(0x2906192B),
      const Color(0x0006192B),
    ], const [0, 0.45, 1]);
  }

  final nightBoost = phase == 'NIGHT' ? 0.18 : 0.0;
  final hazeRatio = _clamp((prop.z - 0.16) * 0.46 + prop.hazeBoost + nightBoost, 0.16, 0.56);
  final paint = _imagePaint(hazeColor, hazeRatio, false);

  if (prop.swayAmp > 0.001 && iw > 0 && ih > 0) {
    const rows = 8;
    final phase0 = t * prop.swaySpeed + prop.xRatio * 3.5;
    final slowBreath = sin(phase0 * 0.55);
    canvas.save();
    canvas.translate(cx, centerY);
    if (prop.flipX) canvas.scale(-1, 1);
    for (var r = 0; r < rows; r++) {
      final v = r / rows;
      final activeV = _clamp((0.74 - v) / 0.74, 0, 1);
      final flex = activeV * activeV;
      final swayX = sin(phase0 - activeV * 0.6) * drawW * prop.swayAmp * flex;
      final scaleX = prop.isAnemone ? 1 + 0.024 * slowBreath * activeV : 1.0;
      final dy = prop.isAnemone ? -slowBreath * drawH * 0.01 * flex : 0.0;
      final sy = (r / rows) * ih;
      final sh = ih / rows;
      final destH = drawH / rows;
      final destW = drawW * scaleX;
      canvas.drawImageRect(
        prop.img,
        Rect.fromLTWH(0, sy, iw, sh),
        Rect.fromLTWH(-destW / 2 + swayX, -drawH / 2 + v * drawH + dy, destW, destH + 0.6),
        paint,
      );
    }
    canvas.restore();
  } else {
    canvas.save();
    canvas.translate(cx, centerY);
    if (prop.flipX) canvas.scale(-1, 1);
    canvas.drawImageRect(
      prop.img,
      Rect.fromLTWH(0, 0, iw, ih),
      Rect.fromLTWH(-drawW / 2, -drawH / 2, drawW, drawH),
      paint,
    );
    canvas.restore();
    if (prop.isAnemone) {
      final glow = (phase == 'NIGHT' ? 0.16 : 0.08) *
          (0.75 + 0.25 * sin(t * 0.9 + prop.xRatio * 4));
      canvas.save();
      canvas.saveLayer(Rect.fromLTWH(cx - drawW, centerY - drawH, drawW * 2, drawH * 2),
          Paint()..blendMode = BlendMode.plus);
      _ellipseRadial(canvas, cx, centerY - drawH * 0.06, drawW * 0.62, drawW * 0.62, [
        _c('#FDA4AF', glow),
        _c('#FDA4AF', 0),
      ], const [0, 1]);
      canvas.restore();
      canvas.restore();
    }
  }
}

/* ─────────────────────────── 平视鱼体网格 ─────────────────────────── */

void _drawFishMeshStrips(Canvas canvas, ui.Image img, double drawW, double drawH,
    double tailPhase, double waveAmpPx, double turnBend, Paint paint) {
  const cols = 18;
  final iw = img.width.toDouble();
  final ih = img.height.toDouble();
  if (iw <= 0 || ih <= 0) return;

  double sidePersp(double u) {
    final s = 1 - u;
    if (s > 42 / 100) {
      final tailRatio = (s - 0.42) / 0.58;
      return 1 -
          0.14 *
              tailRatio *
              tailRatio *
              (0.5 - 0.5 * cos(2 * tailPhase - s * 4.2));
    }
    return 1 + 0.015 * sin(tailPhase);
  }

  double asyncSquash(double u) {
    if (turnBend <= 0.01) return 1;
    final s = 1 - u;
    return 1 - turnBend * 0.14 * (1 - s) + turnBend * 0.08 * s;
  }

  for (var c = 0; c < cols; c++) {
    final u0 = c / cols;
    final u1 = (c + 1) / cols;
    final um = (u0 + u1) / 2;
    final sMid = 1 - um;
    final env = max(0.055, 0.12 - 0.3 * sMid + 1.18 * sMid * sMid);
    final wave = sin(tailPhase - sMid * 5.2);
    final turnArcY = turnBend * drawH * 0.06 * sin(sMid * _PI);
    final dy = wave * waveAmpPx * env + turnArcY;

    final bx0 = (u0 - 0.5) * drawW * sidePersp(u0) * asyncSquash(u0);
    final bx1 = (u1 - 0.5) * drawW * sidePersp(u1) * asyncSquash(u1);
    final sx = u0 * iw;
    final sw = max(0.5, (u1 - u0) * iw);
    canvas.drawImageRect(
      img,
      Rect.fromLTWH(sx, 0, sw, ih),
      Rect.fromLTWH(bx0, -drawH / 2 + dy, bx1 - bx0 + 0.4, drawH),
      paint,
    );
  }
}

void _drawMeshedFishBitmap(
  Canvas canvas,
  ui.Image img,
  double cx,
  double cy,
  double drawW,
  double drawH,
  double dirSign,
  double yawSquash,
  double pitchDeg,
  double tailPhase,
  double waveAmpPx,
  String hazeColor,
  double hazeRatio,
  bool desaturate,
  double alpha, [
  double turnBend = 0,
]) {
  final paint = _imagePaint(hazeColor, hazeRatio, desaturate, _clamp(alpha / 255, 0, 1));
  canvas.save();
  final needLayer = alpha < 250;
  if (needLayer) {
    canvas.saveLayer(
      Rect.fromCenter(center: Offset(cx, cy), width: drawW * 2.2 + 40, height: drawH * 2.2 + 40),
      Paint()..color = Color.fromRGBO(255, 255, 255, _clamp(alpha / 255, 0, 1)),
    );
  }
  canvas.translate(cx, cy);
  if (pitchDeg != 0) canvas.rotate(pitchDeg * _DEG);
  canvas.scale(dirSign * yawSquash, 1);
  _drawFishMeshStrips(canvas, img, drawW, drawH, tailPhase, waveAmpPx, turnBend, paint);
  if (needLayer) canvas.restore();
  canvas.restore();
}

void _drawRealisticFishActor(
  Canvas canvas,
  FishActor actor,
  ui.Image img,
  double w,
  double h,
  double t,
  String hazeColor,
  String phase,
  bool isSelected,
  double panOffsetPx,
  double unit,
) {
  final entity = actor.entity;
  final spec = getSpecies(entity.speciesId);
  final depthScale = 0.58 + (1 - actor.z) * 0.62;
  final stageScale = LIFE_STAGES[lifeStageOf(entity)]!.sizeMultiplier;
  final drawW = unit * 0.165 * spec.baseSize * stageScale * depthScale;
  final drawH = drawW * (img.height / max(1, img.width));

  final cx = actor.x * w;
  final cy = actor.y * h;
  actor.screenX = cx - panOffsetPx;
  actor.screenY = cy;
  actor.screenRadius = max(drawW, drawH) * 0.45;

  if (isSelected) {
    canvas.drawCircle(Offset(cx, cy), actor.screenRadius * 1.2,
        _stroke(_c('#FEF08A', 0.65), 3));
  }
  if (entity.hasStarlightCharm ||
      lifeStageOf(entity) == 'ELDER' ||
      entity.isVariant) {
    final haloColor =
        entity.isVariant && !entity.hasStarlightCharm ? '#7DD3FC' : '#FEF08A';
    final haloAlpha = 0.18 + 0.1 * sin(t * 3.0 + actor.bobPhase);
    _ellipseRadial(canvas, cx, cy, actor.screenRadius * 1.45,
        actor.screenRadius * 1.45, [
      _c(haloColor, haloAlpha),
      _c(haloColor, 0),
    ], const [0, 1]);
  }

  if (spec.isJelly) {
    _drawRealisticJellyfish(canvas, img, cx, cy, drawW * 0.92,
        actor.tailPhase, t, hazeColor, phase);
    return;
  }
  if (spec.shape == 'CRAB') {
    final moving = !actor.gliding || actor.panicTimer > 0;
    _drawGroundedCrab(canvas, img, cx, cy, drawW * 0.88,
        actor.tailPhase, moving, t);
    return;
  }
  if (spec.shape == 'SHRIMP') {
    final dirSign = actor.facingRight ? 1.0 : -1.0;
    final pitchDeg = _clamp(
            atan2(actor.vy, max(0.03, actor.vx.abs())) / _DEG, -16, 16) *
        dirSign;
    final nightBoost = phase == 'NIGHT' ? 0.14 : 0.0;
    final hazeRatio = _clamp((actor.z - 0.22) * 0.42 + nightBoost, 0, 0.42);
    _drawMeshedFishBitmap(
      canvas,
      img,
      cx,
      cy + sin(actor.tailPhase) * 1.8,
      drawW * 0.88,
      drawH * 0.88,
      dirSign,
      actor.yawSquash,
      pitchDeg,
      actor.tailPhase,
      drawH * 0.035,
      hazeColor,
      hazeRatio,
      entity.illnessId != 'none',
      252,
    );
    return;
  }

  final dirSign = actor.facingRight ? 1.0 : -1.0;
  final isTallGraceful =
      spec.shape == 'ANGELFISH' || spec.shape == 'DISCUS';
  final isHighBody = spec.shape == 'TANG' || spec.id == 'marine_emperor_angel';
  final maxPitch = isTallGraceful ? 5.5 : isHighBody ? 11.0 : 18.0;
  final pitchDeg = _clamp(
          atan2(actor.vy, max(0.035, actor.vx.abs())) / _DEG,
          -maxPitch,
          maxPitch) *
      dirSign *
      (1 - actor.turnBend * 0.65);
  final nightBoost = phase == 'NIGHT' ? 0.14 : 0.0;
  final hazeRatio = _clamp((actor.z - 0.22) * 0.48 + nightBoost, 0, 0.48);
  final sizeRef = min(drawW, drawH);
  final baseWaveRatio = isTallGraceful
      ? (actor.gliding ? 0.025 : 0.055)
      : isHighBody
          ? (actor.gliding ? 0.045 : 0.095)
          : (actor.gliding ? 0.055 : 0.135);
  final turnDamp = 1 - actor.turnBend * 0.65;
  final effW = spec.shape == 'ANGELFISH' ? drawW * 0.86 : drawW;
  final effH = spec.shape == 'ANGELFISH' ? drawH * 0.86 : drawH;

  _drawMeshedFishBitmap(
    canvas,
    img,
    cx,
    cy,
    effW,
    effH,
    dirSign,
    actor.yawSquash,
    pitchDeg,
    actor.tailPhase,
    sizeRef * baseWaveRatio * turnDamp,
    hazeColor,
    hazeRatio,
    entity.illnessId != 'none',
    255,
    actor.turnBend,
  );

  if (entity.illnessId != 'none') {
    final badgeY = cy - drawH * 0.56;
    canvas.drawCircle(Offset(cx, badgeY), 10, _fill(_c('#FB7185', 0.9)));
    final p = _stroke(const Color(0xFFFFFFFF), 2.4);
    canvas.drawLine(Offset(cx - 5, badgeY), Offset(cx + 5, badgeY), p);
    canvas.drawLine(Offset(cx, badgeY - 5), Offset(cx, badgeY + 5), p);
  }
}

void _drawRealisticJellyfish(Canvas canvas, ui.Image img, double cx,
    double cy, double drawW, double phaseVal, double timeSec, String hazeColor,
    String timePhase) {
  final drawH = drawW * (img.height / max(1, img.width));
  final glowAlpha = timePhase == 'NIGHT' ? 0.3 : 0.16;
  _ellipseRadial(canvas, cx, cy - drawH * 0.12, max(drawW, drawH) * 0.72,
      max(drawW, drawH) * 0.72, [
    _c('#7DD3FC', glowAlpha),
    _c('#7DD3FC', 0),
  ], const [0, 1]);
  final pulse = sin(phaseVal);
  final iw = img.width.toDouble();
  final ih = img.height.toDouble();
  final paint = _imagePaint(hazeColor, 28 / 255, false);
  canvas.save();
  canvas.translate(cx, cy);
  canvas.rotate(sin(timeSec * 0.65) * 5.5 * _DEG);
  const rows = 16;
  for (var r = 0; r < rows; r++) {
    final vMid = (r + 0.5) / rows;
    final v0 = r / rows;
    final v1 = (r + 1) / rows;
    double sampleRadial(double v) {
      final bellWeight = 1 - _clamp(v / 0.52, 0, 1);
      return 1 + pulse * 0.13 * sin(bellWeight * _PI);
    }

    double sampleSquash(double v) {
      final bellWeight = 1 - _clamp(v / 0.52, 0, 1);
      return 1 - pulse * 0.08 * bellWeight;
    }

    double sampleDrift(double v) {
      final tf = _clamp((v - 0.38) / 0.62, 0, 1);
      return sin(phaseVal - v * 4.4 + timeSec * 0.4) * drawW * 0.14 * tf * tf;
    }

    final y0 = (v0 - 0.5) * drawH * sampleSquash(v0);
    final y1 = (v1 - 0.5) * drawH * sampleSquash(v1);
    final scaleX = sampleRadial(vMid);
    final drift = sampleDrift(vMid);
    final destW = drawW * scaleX;
    canvas.drawImageRect(
      img,
      Rect.fromLTWH(0, v0 * ih, iw, (v1 - v0) * ih),
      Rect.fromLTWH(-destW / 2 + drift, y0, destW, y1 - y0 + 0.5),
      paint,
    );
  }
  canvas.restore();
}

/// 通用四边形网格单元绘制（裁剪 + 仿射近似）。
void _drawMeshCells(Canvas canvas, ui.Image img, int cols, int rows,
    List<double> verts, Paint paint) {
  final iw = img.width.toDouble();
  final ih = img.height.toDouble();
  final stride = cols + 1;
  for (var r = 0; r < rows; r++) {
    for (var c = 0; c < cols; c++) {
      final i00 = (r * stride + c) * 2;
      final i10 = (r * stride + c + 1) * 2;
      final i01 = ((r + 1) * stride + c) * 2;
      final i11 = ((r + 1) * stride + c + 1) * 2;
      final p00x = verts[i00], p00y = verts[i00 + 1];
      final p10x = verts[i10], p10y = verts[i10 + 1];
      final p01x = verts[i01], p01y = verts[i01 + 1];
      final p11x = verts[i11], p11y = verts[i11 + 1];
      final sx = (c / cols) * iw;
      final sy = (r / rows) * ih;
      final sw = iw / cols;
      final sh = ih / rows;
      canvas.save();
      final path = Path()
        ..moveTo(p00x, p00y)
        ..lineTo(p10x, p10y)
        ..lineTo(p11x, p11y)
        ..lineTo(p01x, p01y)
        ..close();
      canvas.clipPath(path);
      final a = (p10x - p00x) / sw;
      final b = (p10y - p00y) / sw;
      final cc = (p01x - p00x) / sh;
      final d = (p01y - p00y) / sh;
      final e = p00x - a * sx - cc * sy;
      final f = p00y - b * sx - d * sy;
      final m = Float64List.fromList([
        a, b, 0, 0,
        cc, d, 0, 0,
        0, 0, 1, 0,
        e, f, 0, 1,
      ]);
      canvas.transform(m);
      canvas.drawImage(img, Offset.zero, paint);
      canvas.restore();
    }
  }
}

void _drawGroundedCrab(Canvas canvas, ui.Image img, double cx, double cy,
    double targetW, double legPhase, bool isMoving, double timeSec) {
  final targetH = targetW * (img.height / max(1, img.width));
  final bodyBob = isMoving
      ? sin(legPhase * 2) * targetH * 0.022
      : sin(timeSec * 1.4) * targetH * 0.008;
  final bodyTilt = isMoving ? sin(legPhase) * 2.4 : 0.0;

  _ellipseRadial(canvas, cx, cy + targetH * 0.4, targetW * 0.56, targetH * 0.36, [
    const Color(0x78061B2E),
    const Color(0x29061B2E),
    const Color(0x00061B2E),
  ], const [0, 0.5, 1]);

  const crabCols = 8;
  const crabRows = 6;
  final verts = List<double>.filled((crabCols + 1) * (crabRows + 1) * 2, 0);
  final liftAmp = isMoving ? targetH * 0.105 : 0.0;
  final strideAmp = isMoving ? targetW * 0.055 : 0.0;
  final clawWave = sin(timeSec * 2.2 + legPhase * 0.25);
  var idx = 0;
  for (var row = 0; row <= crabRows; row++) {
    final v = row / crabRows;
    final baseY = (v - 0.5) * targetH;
    for (var col = 0; col <= crabCols; col++) {
      final u = col / crabCols;
      final baseX = (u - 0.5) * targetW;
      var dx = 0.0;
      var dy = 0.0;
      final sideWeight = _clamp(((u - 0.5).abs() - 0.18) / 0.32, 0, 1);
      final lowerWeight = _clamp((v - 0.44) / 0.56, 0, 1);
      final legWeight = max(
        lowerWeight * (0.45 + 0.55 * sideWeight),
        sideWeight * _clamp((v - 0.34) / 0.4, 0, 1),
      );
      if (isMoving && legWeight > 0.01) {
        final gaitPhase = legPhase * 1.35 + col * 2.25 + row * 0.65;
        final lift = max(0.0, sin(gaitPhase));
        final stride = cos(gaitPhase);
        dx += stride * strideAmp * legWeight;
        dy -= lift * liftAmp * legWeight;
      }
      final clawWeight = _clamp((0.34 - v) / 0.34, 0, 1) *
          _clamp(((u - 0.5).abs() - 0.06) / 0.38, 0, 1);
      if (clawWeight > 0.01) {
        final sideSign = u < 0.5 ? -1.0 : 1.0;
        final ph = u < 0.5
            ? clawWave
            : sin(timeSec * 2.2 + legPhase * 0.25 + 0.9);
        dy -= (0.5 + 0.5 * ph) * targetH * 0.048 * clawWeight;
        dx += sideSign * ph * targetW * 0.022 * clawWeight;
      }
      verts[idx++] = baseX + dx;
      verts[idx++] = baseY + dy;
    }
  }
  canvas.save();
  canvas.translate(cx, cy + bodyBob);
  if (bodyTilt != 0) canvas.rotate(bodyTilt * _DEG);
  _drawMeshCells(canvas, img, crabCols, crabRows, verts,
      Paint()..filterQuality = FilterQuality.medium);
  canvas.restore();
}

/* ─────────────────────────── 平视缸粒子 / 底栖 ─────────────────────────── */

void _drawFishEgg(Canvas canvas, FishEggEntity egg, double w, double h, double t) {
  final ex = egg.anchorXRatio * w;
  final ey = egg.anchorYRatio * h;
  final baseR = min(w, h) * 0.014;
  final pulse = 1 + 0.12 * sin(t * 3.5 + egg.anchorXRatio * 10);
  const offsets = [
    [0.0, 0.0],
    [-1.1, 0.6],
    [1.0, 0.5],
  ];
  for (final off in offsets) {
    final cx = ex + off[0] * baseR;
    final cy = ey + off[1] * baseR;
    final r = baseR * pulse;
    final paint = Paint()
      ..shader = ui.Gradient.radial(
        Offset(cx - r * 0.2, cy - r * 0.2),
        r * 1.4,
        [
          _c('#FFFFFF', 0.45),
          _c(egg.primaryColor, 0.88),
          _c(egg.primaryColor, 0.7),
        ],
        const [0, 0.4, 1],
      );
    canvas.drawCircle(Offset(cx, cy), r, paint);
    canvas.drawCircle(Offset(cx - baseR * 0.28, cy - baseR * 0.28),
        baseR * 0.28, _fill(_c('#FFFFFF', 0.9)));
  }
}

void _drawPellets(
    Canvas canvas, AquariumSimEngine engine, double w, double h, double unit) {
  final r = unit * 0.0085;
  for (final p in engine.pellets) {
    if (!p.active) continue;
    final cx = p.x * w;
    final cy = p.y * h;
    canvas.drawCircle(Offset(cx, cy), r, _fill(_c(p.color)));
    canvas.drawCircle(
        Offset(cx - r * 0.28, cy - r * 0.28), r * 0.35, _fill(_c('#FFFFFF', 0.65)));
  }
}

void _drawHeart(Canvas canvas, double cx, double cy, double r, Color color) {
  final path = Path()
    ..moveTo(cx, cy + r * 0.75)
    ..cubicTo(cx - r * 1.3, cy - r * 0.15, cx - r * 0.7, cy - r * 1.1, cx, cy - r * 0.35)
    ..cubicTo(cx + r * 0.7, cy - r * 1.1, cx + r * 1.3, cy - r * 0.15, cx, cy + r * 0.75)
    ..close();
  canvas.drawPath(path, _fill(color));
}

void _drawBubbles(
    Canvas canvas, AquariumSimEngine engine, double w, double h, double unit) {
  for (final b in engine.bubbles) {
    if (!b.active) continue;
    final cx = b.x * w;
    final cy = b.y * h;
    final r = unit * b.radiusRatio;
    if (b.isHeart) {
      _drawHeart(canvas, cx, cy, r * 1.3, _c('#FB7185', b.alpha));
    } else {
      canvas.drawCircle(Offset(cx, cy), r, _fill(_c('#E0F2FE', b.alpha * 0.24)));
      canvas.drawCircle(
          Offset(cx, cy), r, _stroke(_c('#FFFFFF', b.alpha * 0.78), max(1.2, r * 0.16)));
      canvas.drawCircle(
          Offset(cx - r * 0.32, cy - r * 0.32), r * 0.28, _fill(_c('#FFFFFF', b.alpha)));
    }
  }
}

void _drawRipples(
    Canvas canvas, AquariumSimEngine engine, double w, double h, double unit) {
  for (final r in engine.ripples) {
    if (!r.active) continue;
    final cx = r.x * w;
    final cy = r.y * h;
    final rad = r.radius * unit;
    canvas.drawCircle(
        Offset(cx, cy), rad, _stroke(_c('#FFFFFF', r.alpha * 0.75), 2.4));
    if (r.doubleRing && rad > 12) {
      canvas.drawCircle(
          Offset(cx, cy), rad * 0.68, _stroke(_c('#BAE6FD', r.alpha * 0.45), 1.6));
    }
  }
}

void _drawGroundedStarfish(
    Canvas canvas, ui.Image img, double cx, double cy, double targetW) {
  final targetH = targetW * (img.height / max(1, img.width));
  canvas.drawOval(
    Rect.fromCenter(center: Offset(cx, cy), width: targetW * 0.96, height: targetH * 0.56),
    _fill(_c('#061A2B', 0.4)),
  );
  canvas.save();
  canvas.translate(cx, cy);
  canvas.rotate(-8 * _DEG);
  canvas.scale(1, 0.76);
  canvas.drawImageRect(
    img,
    Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
    Rect.fromLTWH(-targetW / 2, -targetH / 2, targetW, targetH),
    _imagePaint('#000000', 0, false, 242 / 255),
  );
  canvas.restore();
}

void _drawSandBuriedClam(Canvas canvas, ui.Image img, double cx, double cy,
    double targetW, double tiltDeg, double openAmount) {
  final targetH = targetW * (img.height / max(1, img.width));
  final baseLineY = cy + targetH * 0.3;
  final smoothOpen = _clamp(openAmount, 0, 1);
  final breathScaleY = 0.8 + smoothOpen * 0.24;
  final breathScaleX = 1.03 - smoothOpen * 0.04;

  _ellipseRadial(canvas, cx, baseLineY + targetH * 0.04, targetW * 0.62,
      targetH * 0.24, [
    const Color(0x8A081E30),
    const Color(0x36081E30),
    const Color(0x00081E30),
  ], const [0, 0.5, 1]);

  final clipBottomY = cy + targetH * 0.31;
  canvas.save();
  canvas.clipRect(Rect.fromLTRB(cx - targetW, cy - targetH * 1.2,
      cx + targetW, clipBottomY));
  canvas.translate(cx, baseLineY);
  canvas.rotate(tiltDeg * _DEG);
  canvas.scale(breathScaleX, breathScaleY);
  canvas.drawImageRect(
    img,
    Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
    Rect.fromLTWH(-targetW * 0.5, -targetH * 0.76, targetW, targetH),
    _imagePaint('#000000', 0, false, 248 / 255),
  );
  canvas.restore();

  if (smoothOpen > 0.25) {
    _ellipseRadial(canvas, cx, cy - targetH * 0.02, targetW * 0.32,
        targetW * 0.32, [
      _c('#BAE6FD', (smoothOpen - 0.25) * 0.28),
      _c('#BAE6FD', 0),
    ], const [0, 1]);
  }
  _ellipseRadial(canvas, cx, baseLineY + targetH * 0.02, targetW * 0.54,
      targetH * 0.16, [
    const Color(0x66061A2C),
    const Color(0x21061A2C),
    const Color(0x00061A2C),
  ], const [0, 0.5, 1]);
}

void _drawCartoonFishActor(Canvas canvas, FishActor actor, double w, double h,
    double t, bool isSelected, double panOffsetPx, double unit) {
  final entity = actor.entity;
  final spec = getSpecies(entity.speciesId);
  final depthScale = 0.58 + (1 - actor.z) * 0.62;
  final drawW = unit *
      0.165 *
      spec.baseSize *
      LIFE_STAGES[lifeStageOf(entity)]!.sizeMultiplier *
      depthScale;
  final drawH = drawW * 0.62;
  final cx = actor.x * w;
  final cy = actor.y * h;
  actor.screenX = cx - panOffsetPx;
  actor.screenY = cy;
  actor.screenRadius = max(drawW, drawH) * 0.45;

  final c1 = entity.isVariant
      ? spec.variantPrimaryColor
      : (entity.primaryColor.isNotEmpty ? entity.primaryColor : spec.primaryColor);
  final c2 = entity.isVariant
      ? spec.variantSecondaryColor
      : (entity.secondaryColor.isNotEmpty
          ? entity.secondaryColor
          : spec.secondaryColor);
  final c3 = entity.isVariant
      ? spec.variantAccentColor
      : (entity.accentColor.isNotEmpty ? entity.accentColor : spec.accentColor);

  if (isSelected) {
    canvas.drawCircle(Offset(cx, cy), actor.screenRadius * 1.25,
        _stroke(_c('#FEF08A', 0.65), 3));
  }
  if (entity.hasStarlightCharm ||
      lifeStageOf(entity) == 'ELDER' ||
      entity.isVariant) {
    final haloColor =
        entity.isVariant && !entity.hasStarlightCharm ? '#7DD3FC' : '#FEF08A';
    _ellipseRadial(canvas, cx, cy, actor.screenRadius * 1.5,
        actor.screenRadius * 1.5, [
      _c(haloColor, 0.2),
      _c(haloColor, 0),
    ], const [0, 1]);
  }

  canvas.save();
  canvas.translate(cx, cy);
  canvas.scale(actor.facingRight ? 1 : -1, 1);
  canvas.rotate(_clamp(-actor.pitchRad * 0.8, -0.25, 0.25));
  final layerAlpha = 0.55 + (1 - actor.z) * 0.45;
  if (layerAlpha < 0.99) {
    canvas.saveLayer(
      Rect.fromCenter(center: Offset.zero, width: drawW * 2 + 60, height: drawH * 2 + 60),
      Paint()..color = Color.fromRGBO(255, 255, 255, layerAlpha),
    );
  }

  if (spec.isJelly) {
    final pulse = 0.85 + 0.15 * sin(actor.tailPhase);
    final r = drawW * 0.36;
    final g = Paint()
      ..shader = ui.Gradient.radial(Offset(0, -r * 0.3), r * 1.7, [
        _c('#E0F2FE', 0.85),
        _c(c1, 0.6),
        _c(c1, 0),
      ], const [0, 0.6, 1]);
    final path = Path()
      ..moveTo(r * pulse, -r * 0.2)
      ..arcTo(Rect.fromCenter(center: Offset(0, -r * 0.2), width: r * 2 * pulse, height: r * 1.7 * pulse), pi, pi, false)
      ..lineTo(-r * pulse, r * 0.1)
      ..quadraticBezierTo(0, r * 0.3, r * pulse, r * 0.1)
      ..close();
    canvas.drawPath(path, g);
    final p = _stroke(_c(c2, 0.75), 1.5);
    for (var i = -2; i <= 2; i++) {
      final sx = (i * r) / 3;
      final path2 = Path()
        ..moveTo(sx, 0)
        ..quadraticBezierTo(
          sx + sin(t * 2 + i + actor.tailPhase) * r * 0.18,
          r * 0.5,
          sx + sin(t * 2.4 + i * 1.3) * r * 0.25,
          r * 0.85,
        );
      canvas.drawPath(path2, p);
    }
    if (layerAlpha < 0.99) canvas.restore();
    canvas.restore();
    return;
  }

  if (spec.shape == 'CRAB' || spec.shape == 'SHRIMP') {
    final bw = spec.shape == 'CRAB' ? drawW * 0.5 : drawW * 0.62;
    final bh = spec.shape == 'CRAB' ? drawH * 0.36 : drawH * 0.26;
    final bob = sin(actor.tailPhase * 2) * bh * 0.08;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(0, bob), width: bw, height: bh),
      _fill(_c(c1)),
    );
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(bw * 0.12, bob - bh * 0.05),
          width: bw * 0.6,
          height: bh * 0.64),
      _fill(_c(c2)),
    );
    if (spec.shape == 'CRAB') {
      final p = _stroke(_c(c3), max(2, bh * 0.12));
      for (var k = -1; k <= 1; k++) {
        canvas.drawLine(
          Offset(k * bw * 0.26, bh * 0.3),
          Offset(k * bw * 0.36,
              bh * 0.72 + sin(actor.tailPhase * 2 + k) * bh * 0.1),
          p,
        );
      }
      for (final s in [-1.0, 1.0]) {
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(s * bw * 0.42, bh * 0.2 + sin(t * 2.2 + s) * bh * 0.06),
            width: bw * 0.32,
            height: bh * 0.2,
          ),
          _fill(_c(c1)),
        );
      }
    } else {
      final p = _stroke(_c(c3, 0.8), 1.4);
      for (var k = 0; k < 2; k++) {
        final path = Path()
          ..moveTo(bw * 0.38, bob)
          ..quadraticBezierTo(bw * 0.7, bob - bh * 0.5, bw * 0.9, bob - bh * 0.1);
        canvas.drawPath(path, p);
      }
    }
    canvas.drawCircle(Offset(bw * 0.28, bob - bh * 0.08),
        max(1.5, bh * 0.08), _fill(const Color(0xFF111827)));
    if (layerAlpha < 0.99) canvas.restore();
    canvas.restore();
    return;
  }

  // 通用鱼身
  final bodyW = drawW * 0.68;
  final bodyH = drawH * 0.78 * actor.yawSquash;
  final wag = sin(actor.tailPhase) * drawH * 0.14;
  final tailLen = drawW * 0.34;
  final tailPath = Path()
    ..moveTo(-bodyW * 0.42, 0)
    ..quadraticBezierTo(-bodyW * 0.72, -bodyH * 0.3 + wag,
        -bodyW * 0.42 - tailLen, -bodyH * 0.52 + wag * 1.5)
    ..quadraticBezierTo(-bodyW * 0.58 - tailLen * 0.2, wag,
        -bodyW * 0.42 - tailLen, bodyH * 0.52 + wag * 1.5)
    ..quadraticBezierTo(-bodyW * 0.72, bodyH * 0.3 + wag, -bodyW * 0.42, 0)
    ..close();
  canvas.drawPath(tailPath, _fill(_c(c2, 0.92)));

  final tall = spec.shape == 'ANGELFISH' || spec.shape == 'DISCUS';
  if (tall) {
    final fin = Path()
      ..moveTo(-bodyW * 0.2, -bodyH * 0.4)
      ..quadraticBezierTo(-bodyW * 0.05, -bodyH * 1.5, bodyW * 0.12, -bodyH * 0.4)
      ..close();
    canvas.drawPath(fin, _fill(_c(c2, 0.8)));
    final fin2 = Path()
      ..moveTo(-bodyW * 0.2, bodyH * 0.4)
      ..quadraticBezierTo(-bodyW * 0.05, bodyH * 1.5, bodyW * 0.12, bodyH * 0.4)
      ..close();
    canvas.drawPath(fin2, _fill(_c(c2, 0.8)));
  } else {
    final fin = Path()
      ..moveTo(-bodyW * 0.22, -bodyH * 0.4)
      ..quadraticBezierTo(-bodyW * 0.02,
          -bodyH * (spec.shape == 'TANG' ? 0.95 : 0.72), bodyW * 0.2, -bodyH * 0.36)
      ..close();
    canvas.drawPath(fin, _fill(_c(c2, 0.8)));
  }

  // 胸鳍
  canvas.save();
  canvas.translate(bodyW * 0.06, bodyH * 0.1);
  canvas.rotate(sin(actor.pectoralPhase) * 0.4);
  canvas.save();
  canvas.translate(-bodyW * 0.1, bodyH * 0.1);
  canvas.rotate(0.5);
  canvas.drawOval(
    Rect.fromCenter(center: Offset.zero, width: bodyW * 0.32, height: bodyH * 0.26),
    _fill(_c(c2, 0.7)),
  );
  canvas.restore();
  canvas.restore();

  // 身体渐变
  final bodyPaint = Paint()
    ..shader = ui.Gradient.linear(
      Offset(0, -bodyH / 2),
      Offset(0, bodyH / 2),
      [_c(c1), _c(c1), _c(c2)],
      const [0, 0.55, 1],
    );
  final bodyRect = Rect.fromCenter(center: Offset.zero, width: bodyW, height: bodyH);
  canvas.drawOval(bodyRect, bodyPaint);

  // 条纹
  canvas.save();
  canvas.clipPath(Path()..addOval(bodyRect));
  if (spec.shape == 'CLOWNFISH') {
    for (final fx in [-0.14, 0.16, 0.4]) {
      canvas.drawRect(
        Rect.fromLTWH(bodyW * fx, -bodyH, bodyW * 0.09, bodyH * 2),
        _fill(_c(c2, 0.9)),
      );
    }
  } else if (spec.shape == 'TANG' && spec.id == 'marine_blue_tang') {
    canvas.drawRect(
      Rect.fromLTWH(-bodyW * 0.5, bodyH * 0.05, bodyW, bodyH * 0.16),
      _fill(_c(c3, 0.95)),
    );
  } else if (spec.shape == 'DISCUS' || spec.shape == 'ANGELFISH') {
    for (final fx in [-0.2, -0.02, 0.16]) {
      canvas.drawRect(
        Rect.fromLTWH(bodyW * fx, -bodyH, bodyW * 0.045, bodyH * 2),
        _fill(_c(c2, 0.9)),
      );
    }
  } else if (spec.shape == 'TETRA') {
    canvas.drawRect(
      Rect.fromLTWH(-bodyW * 0.5, -bodyH * 0.12, bodyW, bodyH * 0.16),
      _fill(_c(c3, 0.85)),
    );
  }
  canvas.restore();

  // 眼睛
  canvas.drawCircle(Offset(bodyW * 0.28, -bodyH * 0.08),
      max(2.0, bodyH * 0.11), _fill(const Color(0xFFFFFFFF)));
  canvas.drawCircle(Offset(bodyW * 0.3, -bodyH * 0.08),
      max(1.0, bodyH * 0.065), _fill(const Color(0xFF111827)));

  if (layerAlpha < 0.99) canvas.restore();
  canvas.restore();

  if (entity.illnessId != 'none') {
    final badgeY = cy - drawH * 0.65;
    canvas.drawCircle(Offset(cx, badgeY), 10, _fill(_c('#FB7185', 0.9)));
    final p = _stroke(const Color(0xFFFFFFFF), 2.4);
    canvas.drawLine(Offset(cx - 5, badgeY), Offset(cx + 5, badgeY), p);
    canvas.drawLine(Offset(cx, badgeY - 5), Offset(cx, badgeY + 5), p);
  }
}

/* ─────────────────────────── 平视缸主渲染 ─────────────────────────── */

void _renderSideViewTank(Canvas canvas, AquariumSimEngine engine,
    AquariumRenderOptions opts, double worldW, double h, double unit, double panPx) {
  final t = engine.timeSec;
  final isMarine = engine.biomeId == 'marine_reef';
  final phase = opts.timePhase;
  final useRealistic = opts.visualSkin == 'realistic';
  final palette = _sideWaterPalette(isMarine, phase);
  final bg = useRealistic ? AquariumAssets.backgroundFor(engine.biomeId) : null;

  if (useRealistic && bg != null) {
    _drawBitmapPanorama(canvas, bg, worldW, h);
    _drawRealisticLightingOverlay(canvas, worldW, h, isMarine, phase);
    _drawSideWaterSurface(canvas, worldW, h, t, isMarine, phase, true);
    _drawVolumetricRays(canvas, worldW, h, t, isMarine, phase, true);
    _drawRealisticSandCaustics(canvas, worldW, h, t, phase);
    if (isMarine) _drawMarineSnowParticles(canvas, worldW, h, t, phase);
  } else {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, worldW, h),
      _vGradientPaint(0, h, [_c(palette.top), _c(palette.mid), _c(palette.deep)],
          const [0, 0.55, 1]),
    );
    _drawSideWaterSurface(canvas, worldW, h, t, isMarine, phase, false);
    _drawVolumetricRays(canvas, worldW, h, t, isMarine, phase, false);
    _drawDistantSilhouette(canvas, worldW, h, isMarine, palette.deep);
    _drawSandBedAndCaustics(canvas, worldW, h, t, isMarine, phase);
  }

  // 远海鲸鲨
  if (isMarine && engine.whaleShark.active) {
    final wsBmp = useRealistic ? AquariumAssets.getImage('whale_shark.png') : null;
    if (wsBmp != null) {
      final drawW = unit * 0.62;
      final drawH = drawW * (wsBmp.height / max(1, wsBmp.width));
      _drawMeshedFishBitmap(
        canvas,
        wsBmp,
        engine.whaleShark.x * worldW,
        engine.whaleShark.y * h,
        drawW,
        drawH,
        engine.whaleShark.facingRight ? 1 : -1,
        1,
        0,
        engine.whaleShark.tailPhase,
        drawH * 0.09,
        palette.mid,
        0.52,
        false,
        185,
      );
    }
  }

  // 鲨鱼底面投影
  if (isMarine && engine.shark.state != 'HIDDEN') {
    final sx = engine.shark.x * worldW;
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(sx, h * 0.78), width: worldW * 0.32, height: h * 0.042),
      _fill(_c('#000000', 0.24)),
    );
  }

  for (final egg in opts.eggs) {
    _drawFishEgg(canvas, egg, worldW, h, t);
  }

  final props = useRealistic ? _buildPlacedProps(engine) : <_ScapeProp>[];
  final sortedProps = [...props]..sort((a, b) => b.z.compareTo(a.z));
  final sortedFishes = [...engine.fishes]..sort((a, b) => b.z.compareTo(a.z));
  var propIdx = 0;
  var sharkDrawn = false;

  void drawShark() {
    final sh = engine.shark;
    final bmp = useRealistic
        ? AquariumAssets.getImage(sh.mouthOpen > 0.2 ? 'shark_bite.png' : 'shark_cruise.png')
        : null;
    if (bmp != null) {
      final drawW = unit * 0.56;
      final drawH = drawW * (bmp.height / max(1, bmp.width));
      _drawMeshedFishBitmap(canvas, bmp, sh.x * worldW, sh.y * h, drawW,
          drawH, sh.facingRight ? 1 : -1, 1, 0, sh.tailPhase, drawH * 0.14,
          palette.mid, 0.24, false, 250);
    } else {
      canvas.save();
      canvas.translate(sh.x * worldW, sh.y * h);
      canvas.scale(sh.facingRight ? 1 : -1, 1);
      final g = Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, -unit * 0.08),
          Offset(0, unit * 0.08),
          [const Color(0xFF64748B), const Color(0xFF94A3B8), const Color(0xFFE2E8F0)],
          const [0, 0.6, 1],
        );
      final path = Path()
        ..moveTo(unit * 0.28, 0)
        ..quadraticBezierTo(unit * 0.1, -unit * 0.09, -unit * 0.1, -unit * 0.05)
        ..lineTo(-unit * 0.28, -unit * 0.1 + sin(sh.tailPhase) * unit * 0.03)
        ..lineTo(-unit * 0.25, 0)
        ..lineTo(-unit * 0.28, unit * 0.06 + sin(sh.tailPhase) * unit * 0.03)
        ..lineTo(-unit * 0.1, unit * 0.04)
        ..quadraticBezierTo(unit * 0.1, unit * 0.07, unit * 0.28, 0)
        ..close();
      canvas.drawPath(path, g);
      final fin = Path()
        ..moveTo(unit * 0.02, -unit * 0.05)
        ..lineTo(-unit * 0.03, -unit * 0.14)
        ..lineTo(-unit * 0.09, -unit * 0.05)
        ..close();
      canvas.drawPath(fin, g);
      if (sh.mouthOpen > 0.2) {
        final mouth = Path()
          ..moveTo(unit * 0.28, 0)
          ..lineTo(unit * 0.17, unit * 0.05)
          ..lineTo(unit * 0.14, 0.005 * unit)
          ..close();
        canvas.drawPath(mouth, _fill(const Color(0xFF7F1D1D)));
      }
      canvas.restore();
    }
    sharkDrawn = true;
  }

  for (final actor in sortedFishes) {
    while (propIdx < sortedProps.length &&
        sortedProps[propIdx].z >= actor.z) {
      _drawProp(canvas, sortedProps[propIdx], worldW, h, unit, t, palette.mid, phase);
      propIdx++;
    }
    if (isMarine &&
        !sharkDrawn &&
        engine.shark.state != 'HIDDEN' &&
        actor.z < engine.shark.z) {
      drawShark();
    }
    final img =
        useRealistic ? AquariumAssets.fishSprite(actor.entity.speciesId) : null;
    if (useRealistic && img != null) {
      _drawRealisticFishActor(canvas, actor, img, worldW, h, t, palette.mid,
          phase, opts.selectedFishId == actor.entity.id, panPx, unit);
    } else {
      _drawCartoonFishActor(canvas, actor, worldW, h, t,
          opts.selectedFishId == actor.entity.id, panPx, unit);
    }
  }
  while (propIdx < sortedProps.length) {
    _drawProp(canvas, sortedProps[propIdx], worldW, h, unit, t, palette.mid, phase);
    propIdx++;
  }
  if (isMarine && !sharkDrawn && engine.shark.state != 'HIDDEN') drawShark();

  // 底栖生态
  if (isMarine) {
    final starBmp =
        useRealistic ? AquariumAssets.getImage('benthic_starfish.png') : null;
    if (starBmp != null) {
      _drawGroundedStarfish(canvas, starBmp, worldW * 0.44, h * 0.816, unit * 0.088);
    }
    for (var idx = 0; idx < engine.clams.length; idx++) {
      final clam = engine.clams[idx];
      final clamBmp =
          useRealistic ? AquariumAssets.getImage('benthic_clam_open.png') : null;
      if (clamBmp != null) {
        _drawSandBuriedClam(canvas, clamBmp, clam.x * worldW, clam.y * h,
            unit * (idx == 0 ? 0.105 : 0.095), idx == 0 ? -6 : 7, clam.openAmount);
      }
    }
    final hasPlayerCrab = engine.fishes
        .any((a) => getSpecies(a.entity.speciesId).shape == 'CRAB');
    if (!hasPlayerCrab) {
      for (final crab in engine.crabs) {
        final crabBmp =
            useRealistic ? AquariumAssets.getImage('benthic_crab.png') : null;
        if (crabBmp != null) {
          _drawGroundedCrab(canvas, crabBmp, crab.x * worldW, crab.y * h,
              unit * 0.105, crab.legPhase, crab.pauseTimer <= 0, t);
        }
      }
    }
  }

  _drawPellets(canvas, engine, worldW, h, unit);
  _drawBubbles(canvas, engine, worldW, h, unit);
  _drawRipples(canvas, engine, worldW, h, unit);

  if (engine.waterQuality < 72) {
    final murkAlpha = _clamp(((72 - engine.waterQuality) / 72) * 0.24, 0, 0.24);
    canvas.drawRect(
        Rect.fromLTWH(0, 0, worldW, h), _fill(_c('#4D6B4B', murkAlpha)));
  }

  if (engine.cleanWaveTimer > 0) {
    final p = 1 - engine.cleanWaveTimer / 2.4;
    final waveY = h * (1.1 - p * 1.25);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, worldW, h),
      _vGradientPaint(waveY - h * 0.14, h * 0.28, [
        _c('#BAE6FD', 0),
        _c('#BAE6FD', (1 - p) * 0.34),
        _c('#BAE6FD', 0),
      ], const [0, 0.5, 1]),
    );
  }
}

/* ─────────────────────────── 锦鲤池渲染 ─────────────────────────── */

void _drawRealisticKoiTopDown(
  Canvas canvas,
  ui.Image bmp,
  ui.Image? finBmp,
  FishActor koi,
  double w,
  double h,
  double t,
  bool isSelected,
  double panPx,
  double unit,
) {
  final entity = koi.entity;
  const n = KOI_SPINE_NODES;
  final stageScale = LIFE_STAGES[lifeStageOf(entity)]!.sizeMultiplier;
  final depthScale = 1 - koi.koiDepth * 0.055;

  final rawX = List<double>.generate(n, (i) => koi.spineRenderX[i] * w);
  final rawY = List<double>.generate(n, (i) => koi.spineRenderY[i] * h);

  const cols = (n - 1) * 2; // 22
  const subN = cols + 1; // 23
  final px = List<double>.filled(subN, 0);
  final py = List<double>.filled(subN, 0);
  for (var k = 0; k < subN; k++) {
    if (k % 2 == 0) {
      px[k] = rawX[k ~/ 2];
      py[k] = rawY[k ~/ 2];
    } else {
      final seg = min(k ~/ 2, n - 2);
      final i0 = max(0, seg - 1);
      final i1 = seg;
      final i2 = min(n - 1, seg + 1);
      final i3 = min(n - 1, seg + 2);
      px[k] = (-rawX[i0] + 9 * rawX[i1] + 9 * rawX[i2] - rawX[i3]) * 0.0625;
      py[k] = (-rawY[i0] + 9 * rawY[i1] + 9 * rawY[i2] - rawY[i3]) * 0.0625;
    }
  }

  var spineLenPx = 0.0;
  for (var i = 1; i < subN; i++) {
    spineLenPx += sqrt(pow(px[i] - px[i - 1], 2) + pow(py[i] - py[i - 1], 2));
  }
  final bodyAspect = max(bmp.height / max(1, bmp.width), 0.214);
  final halfStripW = max(spineLenPx * bodyAspect * 0.545,
      unit * 0.022 * stageScale * depthScale);

  const bodyAnchor = 6;
  koi.screenX = px[bodyAnchor] - panPx;
  koi.screenY = py[bodyAnchor];
  koi.screenRadius = halfStripW * 2.0;

  if (isSelected) {
    canvas.drawCircle(Offset(px[bodyAnchor], py[bodyAnchor]), halfStripW * 1.95,
        _stroke(_c('#FEF08A', 0.58), 3));
  }
  if (entity.hasStarlightCharm ||
      lifeStageOf(entity) == 'ELDER' ||
      entity.isVariant) {
    final haloCol =
        entity.isVariant && !entity.hasStarlightCharm ? '#7DD3FC' : '#FEF08A';
    _ellipseRadial(canvas, px[bodyAnchor], py[bodyAnchor], halfStripW * 2.5,
        halfStripW * 2.5, [
      _c(haloCol, 0.2 + 0.07 * sin(t * 3)),
      _c(haloCol, 0),
    ], const [0, 1]);
  }

  final tx = List<double>.filled(subN, 0);
  final ty = List<double>.filled(subN, 0);
  final nx = List<double>.filled(subN, 0);
  final ny = List<double>.filled(subN, 0);
  for (var i = 0; i < subN; i++) {
    double dx;
    double dy;
    if (i == 0) {
      dx = px[0] - px[1];
      dy = py[0] - py[1];
    } else if (i == subN - 1) {
      dx = px[subN - 2] - px[subN - 1];
      dy = py[subN - 2] - py[subN - 1];
    } else {
      dx = px[i - 1] - px[i + 1];
      dy = py[i - 1] - py[i + 1];
    }
    final len = max(0.001, sqrt(dx * dx + dy * dy));
    tx[i] = dx / len;
    ty[i] = dy / len;
    nx[i] = ty[i];
    ny[i] = -tx[i];
  }
  final smNx = List<double>.filled(subN, 0);
  final smNy = List<double>.filled(subN, 0);
  for (var i = 0; i < subN; i++) {
    final p = max(0, i - 1);
    final q = min(subN - 1, i + 1);
    final sx = nx[p] * 0.22 + nx[i] * 0.56 + nx[q] * 0.22;
    final sy = ny[p] * 0.22 + ny[i] * 0.56 + ny[q] * 0.22;
    final l = max(0.001, sqrt(sx * sx + sy * sy));
    smNx[i] = sx / l;
    smNy[i] = sy / l;
  }

  final shadowOff = unit * (0.012 + (1 - koi.koiDepth) * 0.028);
  final depthHaze = _clamp(koi.koiDepth * 0.88, 0, 0.44);
  final shadowAlpha = _clamp((84 * (1 - koi.koiDepth * 0.35)) / 255, 0.11, 0.36);
  final sick = entity.illnessId != 'none';

  // 同源柔纱胸鳍
  if (finBmp != null) {
    final isGroupA = entity.speciesId == 'koi_kohaku' ||
        entity.speciesId == 'koi_sanke' ||
        entity.speciesId == 'koi_showa';
    final jointNode = isGroupA ? 5.4 : 4.9;
    final j0 = _clamp(jointNode.truncateToDouble(), 1, (subN - 2).toDouble()).toInt();
    final jf = jointNode - j0;
    final jx = px[j0] * (1 - jf) + px[j0 + 1] * jf;
    final jy = py[j0] * (1 - jf) + py[j0 + 1] * jf;
    final jtx = tx[j0] * (1 - jf) + tx[j0 + 1] * jf;
    final jty = ty[j0] * (1 - jf) + ty[j0 + 1] * jf;
    final jnx = smNx[j0] * (1 - jf) + smNx[j0 + 1] * jf;
    final jny = smNy[j0] * (1 - jf) + smNy[j0 + 1] * jf;

    final finSpanAlongBody =
        spineLenPx * (finBmp.width / max(1, bmp.width)) * 1.26;
    final finReachOut =
        finSpanAlongBody * (finBmp.height / max(1, finBmp.width)) * 1.32;
    final bodyEdgeInset = halfStripW * 0.72;

    final glideSpread = (1 - _clamp(koi.koiGlideEffort, 0.32, 1.15)) * 0.28;
    final turnBrake = _clamp(koi.koiTurnRate * 0.2, -0.22, 0.22);
    final topSwing =
        0.08 + glideSpread + sin(koi.pectoralPhase) * 0.16 - turnBrake;
    final botSwing = 0.08 +
        glideSpread +
        sin(koi.pectoralPhase + 0.45) * 0.16 +
        turnBrake;

    void drawFin(double outSign, double swingRad, double flexWave) {
      final ox = jnx * outSign;
      final oy = jny * outSign;
      final hingeX = jx + ox * bodyEdgeInset;
      final hingeY = jy + oy * bodyEdgeInset;
      const fCols = 4;
      const fRows = 2;
      final verts = List<double>.filled((fCols + 1) * (fRows + 1) * 2, 0);
      final sVerts = List<double>.filled(verts.length, 0);
      var idx = 0;
      for (var r = 0; r <= fRows; r++) {
        final vFrac = r / fRows;
        final outFactor = 1 - vFrac;
        for (var c = 0; c <= fCols; c++) {
          final uFrac = c / fCols;
          final backDist = (1 - uFrac) * finSpanAlongBody;
          final outDist = outFactor * finReachOut;
          final localBend = swingRad +
              flexWave *
                  (0.45 * outFactor + 0.55 * (1 - uFrac)) *
                  outFactor;
          final cs = cos(localBend);
          final sn = sin(localBend);
          final rotBack = backDist * cs - outDist * sn;
          final rotOut = backDist * sn + outDist * cs;
          final vx = hingeX - jtx * rotBack + ox * (rotOut - finReachOut * 0.14);
          final vy = hingeY - jty * rotBack + oy * (rotOut - finReachOut * 0.14);
          verts[idx] = vx;
          verts[idx + 1] = vy;
          sVerts[idx] = vx + shadowOff;
          sVerts[idx + 1] = vy + shadowOff * 1.15;
          idx += 2;
        }
      }
      final finShadowPaint = _imagePaint('#031018', 0.92, false,
          _clamp(shadowAlpha * 0.85, 0.08, 0.32));
      _drawMeshCells(canvas, finBmp, fCols, fRows, sVerts, finShadowPaint);
      final finSrcPaint = _imagePaint('#082B36', depthHaze, sick, 248 / 255);
      _drawMeshCells(canvas, finBmp, fCols, fRows, verts, finSrcPaint);
    }

    drawFin(1, topSwing, cos(koi.pectoralPhase) * 0.12);
    drawFin(-1, botSwing, cos(koi.pectoralPhase + 0.45) * 0.12);
  }

  // 22×1 列网格
  final verts = List<double>.filled((cols + 1) * 2 * 2, 0);
  final shadowVerts = List<double>.filled(verts.length, 0);
  for (var row = 0; row <= 1; row++) {
    final sideFactor = row == 0 ? -1.0 : 1.0;
    for (var col = 0; col <= cols; col++) {
      final nodeIdx = subN - 1 - col;
      final vx = px[nodeIdx] - smNx[nodeIdx] * halfStripW * sideFactor;
      final vy = py[nodeIdx] - smNy[nodeIdx] * halfStripW * sideFactor;
      final idx = (row * (cols + 1) + col) * 2;
      verts[idx] = vx;
      verts[idx + 1] = vy;
      shadowVerts[idx] = vx + shadowOff;
      shadowVerts[idx + 1] = vy + shadowOff * 1.15;
    }
  }

  _drawMeshCells(canvas, bmp, cols, 1, shadowVerts,
      _imagePaint('#031018', 0.92, false, shadowAlpha));
  _drawMeshCells(canvas, bmp, cols, 1, verts,
      _imagePaint('#082B36', depthHaze, sick, 252 / 255));

  if (sick) {
    canvas.drawCircle(Offset(px[4], py[4] - halfStripW * 1.1), 9,
        _fill(_c('#FB7185', 0.88)));
  }
}

void _drawCartoonKoi(Canvas canvas, FishActor koi, double w, double h,
    double t, bool isSelected, double panPx, double unit) {
  final entity = koi.entity;
  final spec = getSpecies(entity.speciesId);
  final px = koi.spineRenderX.map((v) => v * w).toList();
  final py = koi.spineRenderY.map((v) => v * h).toList();
  final c1 = entity.isVariant
      ? spec.variantPrimaryColor
      : (entity.primaryColor.isNotEmpty ? entity.primaryColor : spec.primaryColor);
  final c2 = entity.isVariant
      ? spec.variantSecondaryColor
      : (entity.secondaryColor.isNotEmpty
          ? entity.secondaryColor
          : spec.secondaryColor);
  final c3 = entity.isVariant
      ? spec.variantAccentColor
      : (entity.accentColor.isNotEmpty ? entity.accentColor : spec.accentColor);
  final stageScale = LIFE_STAGES[lifeStageOf(entity)]!.sizeMultiplier;
  final depthScale = 1 - koi.koiDepth * 0.2;
  final len = unit * 0.16 * spec.baseSize * stageScale * depthScale;
  final halfW = len * 0.2;

  koi.screenX = px[2] - panPx;
  koi.screenY = py[2];
  koi.screenRadius = len * 0.42;

  if (isSelected) {
    canvas.drawCircle(
        Offset(px[2], py[2]), koi.screenRadius * 1.3, _stroke(_c('#FEF08A', 0.6), 3));
  }

  final left = <Offset>[];
  final right = <Offset>[];
  for (var i = 0; i < KOI_SPINE_NODES; i++) {
    final prev = max(0, i - 1);
    final next = min(KOI_SPINE_NODES - 1, i + 1);
    final dx = px[prev] - px[next];
    final dy = py[prev] - py[next];
    final l = max(0.001, sqrt(dx * dx + dy * dy));
    final nx = dy / l;
    final ny = -dx / l;
    final s = i / (KOI_SPINE_NODES - 1);
    final width = halfW *
        sin(min(1, s * 1.25) * _PI) *
        (s < 0.08 ? 0.3 + s * 8 : 1);
    left.add(Offset(px[i] - nx * width, py[i] - ny * width));
    right.add(Offset(px[i] + nx * width, py[i] + ny * width));
  }

  Path bodyPath() {
    final path = Path()..moveTo(left[0].dx, left[0].dy);
    for (var i = 1; i < KOI_SPINE_NODES; i++) {
      path.lineTo(left[i].dx, left[i].dy);
    }
    for (var i = KOI_SPINE_NODES - 1; i >= 0; i--) {
      path.lineTo(right[i].dx, right[i].dy);
    }
    path.close();
    return path;
  }

  // 池底软影
  canvas.save();
  canvas.translate(unit * 0.02, unit * 0.03);
  canvas.drawPath(bodyPath(), _fill(_c('#031018', 0.25 * (1 - koi.koiDepth * 0.4))));
  canvas.restore();

  final g = Paint()
    ..shader = ui.Gradient.linear(
      left[5],
      right[5],
      [_c(c2), _c(c1), _c(c1), _c(c2)],
      const [0, 0.4, 0.62, 1],
    );
  canvas.saveLayer(
      Rect.fromLTWH(0, 0, w, h), Paint()..color = Color.fromRGBO(255, 255, 255, 0.96 - koi.koiDepth * 0.35));
  canvas.drawPath(bodyPath(), g);
  canvas.restore();

  // 斑纹
  for (final i in [2, 4, 6]) {
    final mx = (left[i].dx + right[i].dx) / 2;
    final my = (left[i].dy + right[i].dy) / 2;
    canvas.drawCircle(
      Offset(mx + sin(t + i) * halfW * 0.1, my),
      halfW * 0.38,
      _fill(_c(c3, 0.8)),
    );
  }

  // 头部眼睛
  for (final s in [-1.0, 1.0]) {
    canvas.drawCircle(Offset(px[0] + s * 2, py[0] + s * 2),
        max(1.5, halfW * 0.09), _fill(const Color(0xFF111827)));
  }
}

void _drawFloatingLotus(Canvas canvas, FloatingLotus lotus, double w, double h,
    String phase, bool useRealistic, double unit) {
  final cx = lotus.x * w;
  final cy = lotus.y * h;
  final r = unit * lotus.radiusRatio;
  final night = phase == 'NIGHT';

  _ellipseRadial(canvas, cx + r * 0.14, cy + r * 0.18, r * 1.18, r * 1.18, [
    const Color(0x66021218),
    const Color(0x29021218),
    const Color(0x00021218),
  ], const [0, 0.45, 1]);
  canvas.drawCircle(
      Offset(cx, cy), r * 1.05, _stroke(_c('#BAE6FD', night ? 0.06 : 0.14), 1.4));

  if (useRealistic) {
    final padFile = lotus.radiusRatio >= 0.074
        ? 'pond_pad_large.png'
        : lotus.radiusRatio >= 0.06
            ? 'pond_pad_medium.png'
            : 'pond_pad_small.png';
    final padBmp = AquariumAssets.getImage(padFile);
    final nightColor = night ? '#04101E' : null;
    if (padBmp != null) {
      final paint = nightColor != null
          ? _imagePaint(nightColor, 0x55 / 255, false, 248 / 255)
          : _imagePaint('#000000', 0, false, 248 / 255);
      canvas.save();
      canvas.translate(cx, cy);
      canvas.rotate(lotus.rotation);
      final tw = r * 2.15;
      final th = tw * (padBmp.height / max(1, padBmp.width));
      canvas.drawImageRect(
        padBmp,
        Rect.fromLTWH(0, 0, padBmp.width.toDouble(), padBmp.height.toDouble()),
        Rect.fromLTWH(-tw / 2, -th / 2, tw, th),
        paint,
      );
      canvas.restore();
    }
    if (lotus.hasFlower) {
      final flowerBmp = AquariumAssets.getImage('pond_lotus.png');
      if (flowerBmp != null) {
        final paint = nightColor != null
            ? _imagePaint(nightColor, 0x55 / 255, false, 252 / 255)
            : _imagePaint('#000000', 0, false, 252 / 255);
        canvas.save();
        canvas.translate(cx, cy);
        canvas.rotate(lotus.rotation * 0.4);
        final tw = r * 1.48;
        final th = tw * (flowerBmp.height / max(1, flowerBmp.width));
        canvas.drawImageRect(
          flowerBmp,
          Rect.fromLTWH(0, 0, flowerBmp.width.toDouble(), flowerBmp.height.toDouble()),
          Rect.fromLTWH(-tw / 2, -th / 2, tw, th),
          paint,
        );
        canvas.restore();
      }
    }
    if (padBmp != null) return;
  }

  // 卡通程序化荷叶 + 莲花
  final dim = night ? 0.65 : 1.0;
  canvas.save();
  canvas.translate(cx, cy);
  canvas.rotate(lotus.rotation);
  final g = Paint()
    ..shader = ui.Gradient.radial(Offset.zero, r, [
      _c('#4ADE80', dim),
      _c('#15803D', 0.92 * dim + 0.08),
    ], const [0, 1]);
  final path = Path()
    ..moveTo(cos(16 * _DEG) * r, sin(16 * _DEG) * r)
    ..arcTo(Rect.fromCircle(center: Offset.zero, radius: r), 16 * _DEG,
        (344 - 16) * _DEG, false)
    ..lineTo(0, 0)
    ..close();
  canvas.drawPath(path, g);
  final p = _stroke(_c('#4ADE80', 0.45 * dim), 1.6);
  for (var v = 0; v < 8; v++) {
    final a = (35 + v * 41) * _DEG;
    canvas.drawLine(Offset.zero, Offset(cos(a) * r * 0.86, sin(a) * r * 0.86), p);
  }
  canvas.restore();

  if (lotus.hasFlower) {
    for (var p = 0; p < 10; p++) {
      canvas.save();
      canvas.translate(cx, cy);
      canvas.rotate(p * 36 * _DEG);
      canvas.drawOval(
        Rect.fromCenter(
            center: Offset(0, -r * 0.3), width: r * 0.32, height: r * 0.54),
        _fill(_c(lotus.flowerColor, 0.92 * (night ? 0.7 : 1))),
      );
      canvas.restore();
    }
    canvas.drawCircle(Offset(cx, cy), r * 0.18, _fill(_c('#FACC15')));
  }
}

void _drawMapleLeaves(Canvas canvas, AquariumSimEngine engine, double w,
    double h, bool useRealistic, double unit) {
  final baseSize = unit * 0.044;
  for (var idx = 0; idx < engine.mapleLeaves.length; idx++) {
    final leaf = engine.mapleLeaves[idx];
    final lx = leaf.x * w;
    final ly = leaf.y * h;
    final r = baseSize * leaf.scale;
    final alpha = _clamp(1 - leaf.age / leaf.maxAge, 0.15, 0.96);
    if (useRealistic) {
      final bmp = AquariumAssets.getImage(
          idx % 2 == 0 ? 'pond_maple_1.png' : 'pond_maple_2.png');
      if (bmp != null) {
        canvas.drawCircle(
            Offset(lx + r * 0.18, ly + r * 0.22), r * 0.45, _fill(_c('#000000', 0.16 * alpha)));
        final targetW = r * 1.55;
        final targetH = targetW * (bmp.height / max(1, bmp.width));
        canvas.save();
        canvas.translate(lx, ly);
        canvas.rotate(leaf.rotation);
        canvas.drawImageRect(
          bmp,
          Rect.fromLTWH(0, 0, bmp.width.toDouble(), bmp.height.toDouble()),
          Rect.fromLTWH(-targetW / 2, -targetH / 2, targetW, targetH),
          _imagePaint('#000000', 0, false, alpha),
        );
        canvas.restore();
        continue;
      }
    }
    canvas.save();
    canvas.translate(lx, ly);
    canvas.rotate(leaf.rotation);
    final paint = _fill(_c(leaf.color, alpha));
    for (var k = -2; k <= 2; k++) {
      final a = k * 0.52 - _PI / 2;
      final len = k == 0 ? r * 0.72 : r * 0.5;
      final path = Path()
        ..moveTo(0, 0)
        ..lineTo(cos(a - 0.18) * len * 0.5, sin(a - 0.18) * len * 0.5)
        ..lineTo(cos(a) * len, sin(a) * len)
        ..lineTo(cos(a + 0.18) * len * 0.5, sin(a + 0.18) * len * 0.5)
        ..close();
      canvas.drawPath(path, paint);
    }
    canvas.restore();
  }
}

void _drawKoiCornerDecor(Canvas canvas, AquariumSimEngine engine, double w,
    double h, double t, String phase, bool skipTaihuRock) {
  final u = min(w, h) * 0.16;
  if (!skipTaihuRock && engine.hasDecor('decor_koi_taihu_rock')) {
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(-u * 0.25 + u * 0.575, -u * 0.15 + u * 0.44),
          width: u * 1.15,
          height: u * 0.88),
      _fill(_c('#334155', 0.85)),
    );
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(u * 0.12 + u * 0.36, u * 0.1 + u * 0.26),
          width: u * 0.72,
          height: u * 0.52),
      _fill(_c('#64748B', 0.82)),
    );
    canvas.drawCircle(Offset(u * 0.35, u * 0.25), u * 0.22, _fill(_c('#22C55E', 0.55)));
  }
  if (engine.hasDecor('decor_koi_stone_lantern')) {
    final lx = w * 0.88;
    final ly = h * 0.88;
    if (phase == 'DUSK' || phase == 'NIGHT') {
      final glowR = u * (1.25 + 0.12 * sin(t * 2.5));
      _ellipseRadial(canvas, lx, ly, glowR, glowR, [
        _c('#FDE047', 0.42),
        _c('#FDE047', 0),
      ], const [0, 1]);
    }
    canvas.drawCircle(Offset(lx, ly), u * 0.36, _fill(_c('#57534E')));
    canvas.drawCircle(Offset(lx, ly), u * 0.15,
        _fill(_c('#FEF08A', phase == 'DAY' ? 0.35 : 0.92)));
  }
}

void _renderKoiPond(Canvas canvas, AquariumSimEngine engine,
    AquariumRenderOptions opts, double worldW, double h, double unit, double panPx) {
  final t = engine.timeSec;
  final phase = opts.timePhase;
  final useRealistic = opts.visualSkin == 'realistic';
  final bg = useRealistic ? AquariumAssets.backgroundFor('koi_pond') : null;

  if (useRealistic && bg != null) {
    _drawBitmapPanorama(canvas, bg, worldW, h);
    final overlay = phase == 'DAWN'
        ? _c('#38BDF8', 0x20 / 255)
        : phase == 'DUSK'
            ? _c('#92400E', 0x32 / 255)
            : phase == 'NIGHT'
                ? _c('#020B18', 0x72 / 255)
                : null;
    if (overlay != null) {
      canvas.drawRect(Rect.fromLTWH(0, 0, worldW, h), _fill(overlay));
    }
  } else {
    final palette = phase == 'DAWN'
        ? ['#1A5A63', '#0E3A44', '#07232A']
        : phase == 'DAY'
            ? ['#145966', '#0C3E4A', '#06252E']
            : phase == 'DUSK'
                ? ['#284D56', '#14313C', '#0A1D24']
                : ['#0C2636', '#061624', '#030B14'];
    final center = Offset(worldW * 0.5, h * 0.48);
    final paint = Paint()
      ..shader = ui.Gradient.radial(
          center, max(worldW, h) * 0.78, palette.map(_c).toList(), const [0, 0.5, 1]);
    canvas.drawRect(Rect.fromLTWH(0, 0, worldW, h), paint);

    for (var i = 0; i <= 10; i++) {
      final px = ((i * 0.19 + 0.08) % 0.92) * worldW;
      final py = ((i * 0.27 + 0.11) % 0.88) * h;
      final r = unit * (0.045 + (i % 3) * 0.022);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(px, py), width: r * 2, height: r * 1.4),
        _fill(_c('#000000', 0.12)),
      );
    }
  }

  // 天光树影波纹
  final glintAlpha = phase == 'NIGHT' ? 0.05 : 0.12;
  for (var i = 0; i < 5; i++) {
    final gx = (0.18 + i * 0.18 + sin(t * 0.4 + i) * 0.04) * worldW;
    final gy = (0.25 + (i % 2) * 0.35 + cos(t * 0.35 + i) * 0.03) * h;
    final radius = min(worldW, h) * 0.28;
    final paint = Paint()
      ..shader = ui.Gradient.radial(
          Offset(gx, gy), radius, [_c('#BAE6FD', glintAlpha), _c('#BAE6FD', 0)], const [0, 1]);
    canvas.drawCircle(Offset(gx, gy), radius, paint);
  }

  for (final egg in opts.eggs) {
    _drawFishEgg(canvas, egg, worldW, h, t);
  }

  final sortedKoi = [...engine.fishes]..sort((a, b) => b.koiDepth.compareTo(a.koiDepth));
  for (final koi in sortedKoi) {
    final koiBmp =
        useRealistic ? AquariumAssets.fishSprite(koi.entity.speciesId) : null;
    if (useRealistic && koiBmp != null) {
      _drawRealisticKoiTopDown(canvas, koiBmp,
          AquariumAssets.koiFin(koi.entity.speciesId), koi, worldW, h, t,
          opts.selectedFishId == koi.entity.id, panPx, unit);
    } else {
      _drawCartoonKoi(canvas, koi, worldW, h, t,
          opts.selectedFishId == koi.entity.id, panPx, unit);
    }
  }

  _drawPellets(canvas, engine, worldW, h, unit);
  _drawRipples(canvas, engine, worldW, h, unit);
  _drawMapleLeaves(canvas, engine, worldW, h, useRealistic, unit);
  for (final lotus in engine.lotuses) {
    _drawFloatingLotus(canvas, lotus, worldW, h, phase, useRealistic, unit);
  }
  _drawKoiCornerDecor(canvas, engine, worldW, h, t, phase, bg != null);

  if (engine.waterQuality < 72) {
    final murkAlpha = _clamp(((72 - engine.waterQuality) / 72) * 0.2, 0, 0.2);
    canvas.drawRect(
        Rect.fromLTWH(0, 0, worldW, h), _fill(_c('#365314', murkAlpha)));
  }
}

/// 渲染入口。
void renderAquarium(
    Canvas canvas, AquariumSimEngine engine, AquariumRenderOptions opts) {
  final viewW = opts.viewW;
  final viewH = opts.viewH;
  if (viewW <= 1 || viewH <= 1) return;
  final worldW = viewW * WORLD_WIDTH_MULT;
  final panPx = (worldW - viewW) * _clamp(opts.panProgress, 0, 1);
  final unit = min(viewW, viewH);
  canvas.save();
  canvas.translate(-panPx, 0);
  if (engine.isTopDown) {
    _renderKoiPond(canvas, engine, opts, worldW, viewH, unit, panPx);
  } else {
    _renderSideViewTank(canvas, engine, opts, worldW, viewH, unit, panPx);
  }
  canvas.restore();
}

/// 供 UI 画缩略图使用（物种贴图）
ui.Image? speciesSpriteImage(String speciesId) => AquariumAssets.fishSprite(speciesId);
