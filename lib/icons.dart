import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Line drawings on a 24x24 grid (SVG path syntax).
const Map<String, List<String>> _icons = {
  'home': ['M3 11.5 12 4l9 7.5', 'M5.5 10v9.5h13V10', 'M10 19.5v-5h4v5'],
  'todo': ['M4 6.5l1.6 1.6L8.5 5', 'M11.5 7h8.5', 'M4 12.5l1.6 1.6 2.9-3.1', 'M11.5 13h8.5', 'M4.5 18.5h3', 'M11.5 19h8.5'],
  'exam': ['M6 3.5h9l3.5 3.5v13.5H6z', 'M15 3.5V7h3.5', 'M9 11h6', 'M9 14.5h6', 'M9 18h3'],
  'book': ['M4 5.5c2.8-1 5.5-.8 8 1 2.5-1.8 5.2-2 8-1v13c-2.8-1-5.5-.8-8 1-2.5-1.8-5.2-2-8-1z', 'M12 6.5v13'],
  'calendar': ['M4 6.5h16v13.5H4z', 'M4 10.5h16', 'M8.5 4v4', 'M15.5 4v4', 'M8 14.5h1', 'M11.5 14.5h1', 'M15 14.5h1', 'M8 17.5h1', 'M11.5 17.5h1'],
  'cap': ['M2.5 9 12 4.5 21.5 9 12 13.5z', 'M6.5 11v4.5c1.5 1.6 3.5 2.4 5.5 2.4s4-.8 5.5-2.4V11', 'M21.5 9v5'],
  'grade': ['M12 3.5a5.5 5.5 0 1 0 0 11 5.5 5.5 0 0 0 0-11z', 'M8.5 13.5 7 20.5l5-2.5 5 2.5-1.5-7', 'M10 9l1.5 1.5L14.5 7.5'],
  'download': ['M12 4v11', 'M7.5 10.5 12 15l4.5-4.5', 'M4.5 19.5h15'],
  'upload': ['M12 15V4', 'M7.5 8.5 12 4l4.5 4.5', 'M4.5 19.5h15'],
  'eraser': ['M4 16.5 13.5 7l5 5-7.5 7.5H7z', 'M9.5 11l5 5', 'M12 19.5h8'],
  'plus': ['M12 5v14', 'M5 12h14'],
  'pencil': ['M15.5 4.5l4 4L9 19l-5 1 1-5z', 'M13.5 6.5l4 4'],
  'trash': ['M4.5 7h15', 'M9.5 7V4.5h5V7', 'M6.5 7l1 13h9l1-13', 'M10 11v5.5', 'M14 11v5.5'],
  'x': ['M6 6l12 12', 'M18 6 6 18'],
  'clock': ['M12 3.5a8.5 8.5 0 1 0 0 17 8.5 8.5 0 0 0 0-17z', 'M12 7.5V12l3 2'],
  'pin': ['M12 21s-6.5-5.6-6.5-11a6.5 6.5 0 0 1 13 0c0 5.4-6.5 11-6.5 11z', 'M12 7.5a2.5 2.5 0 1 0 0 5 2.5 2.5 0 0 0 0-5z'],
  'file': ['M6.5 3.5h7.5l4 4v13h-11.5z', 'M14 3.5v4h4', 'M9 12.5h6', 'M9 16h4'],
  'image': ['M4 5h16v14H4z', 'M4 16l4.5-4.5 4 4 2.5-2.5L20 18', 'M15.5 7.2a1.2 1.2 0 1 0 0 2.4 1.2 1.2 0 0 0 0-2.4z'],
  'clip': ['M16.5 7.5 9 15a2 2 0 0 0 2.8 2.8l7.8-7.8a4 4 0 0 0-5.7-5.7L6 12.2a6 6 0 0 0 8.5 8.5L20 15'],
  'flag': ['M5.5 21V4', 'M5.5 4.5c4-2 7 2 13 0v9c-6 2-9-2-13 0'],
  'sun': ['M12 8a4 4 0 1 0 0 8 4 4 0 0 0 0-8z', 'M12 2.5v2', 'M12 19.5v2', 'M2.5 12h2', 'M19.5 12h2', 'M5.3 5.3l1.4 1.4', 'M17.3 17.3l1.4 1.4', 'M5.3 18.7l1.4-1.4', 'M17.3 6.7l1.4-1.4'],
  'gear': ['M12 9a3 3 0 1 0 0 6 3 3 0 0 0 0-6z', 'M12 4.5a7.5 7.5 0 1 0 0 15 7.5 7.5 0 0 0 0-15z', 'M12 2v2.5', 'M12 19.5V22', 'M2 12h2.5', 'M19.5 12H22', 'M4.9 4.9l1.8 1.8', 'M17.3 17.3l1.8 1.8', 'M4.9 19.1l1.8-1.8', 'M17.3 6.7l1.8-1.8'],
  'moon': ['M19.5 14.5A8 8 0 0 1 9.5 4.5a8 8 0 1 0 10 10z'],
  'chevL': ['M14.5 6 8.5 12l6 6'],
  'chevR': ['M9.5 6l6 6-6 6'],
  'user': ['M12 4a4 4 0 1 0 0 8 4 4 0 0 0 0-8z', 'M4.5 20.5c1-4 4-6 7.5-6s6.5 2 7.5 6'],
  'sprout': ['M12 20.5v-8', 'M12 12.5c0-4 3-6.5 7-6.5 0 4-3 6.5-7 6.5z', 'M12 14.5c0-3.2-2.5-5.5-6-5.5 0 3.2 2.5 5.5 6 5.5z', 'M8 20.5h8'],
  'bell': ['M12 4.5a6 6 0 0 0-6 6v4l-1.5 2.5h15L18 14.5v-4a6 6 0 0 0-6-6z', 'M10 20a2 2 0 0 0 4 0'],
  'star': ['M12 3.5l1.8 5.2 5.2 1.8-5.2 1.8L12 17.5l-1.8-5.2L5 10.5l5.2-1.8z'],
  'check': ['M5 12.5l4.5 4.5L19 7'],
};

final Map<String, List<Path>> _cache = {};

List<Path> _pathsFor(String name) => _cache.putIfAbsent(name, () {
      final src = _icons[name] ?? _icons['star']!;
      return src.map((d) => _wobble(_parseSvg(d), name.hashCode)).toList();
    });

/// A small SVG path parser (M L H V C S A Z, absolute and relative).
Path _parseSvg(String d) {
  final toks = RegExp(r'[MmLlHhVvCcSsAaZz]|-?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?').allMatches(d).map((m) => m.group(0)!).toList();
  final p = Path();
  double x = 0, y = 0, sx = 0, sy = 0, lcx = 0, lcy = 0;
  var cmd = '';
  var i = 0;
  bool isCmd(String t) => RegExp(r'^[A-Za-z]$').hasMatch(t);
  double n() => double.parse(toks[i++]);
  while (i < toks.length) {
    if (isCmd(toks[i])) {
      cmd = toks[i++];
    } else if (cmd.toUpperCase() == 'Z' || cmd.isEmpty) {
      i++;
      continue;
    }
    final rel = cmd == cmd.toLowerCase();
    switch (cmd.toUpperCase()) {
      case 'M':
        var nx = n(), ny = n();
        if (rel) {
          nx += x;
          ny += y;
        }
        x = sx = nx;
        y = sy = ny;
        p.moveTo(x, y);
        cmd = rel ? 'l' : 'L';
        lcx = x;
        lcy = y;
      case 'L':
        var nx = n(), ny = n();
        if (rel) {
          nx += x;
          ny += y;
        }
        x = nx;
        y = ny;
        p.lineTo(x, y);
        lcx = x;
        lcy = y;
      case 'H':
        var nx = n();
        if (rel) nx += x;
        x = nx;
        p.lineTo(x, y);
        lcx = x;
        lcy = y;
      case 'V':
        var ny = n();
        if (rel) ny += y;
        y = ny;
        p.lineTo(x, y);
        lcx = x;
        lcy = y;
      case 'C':
        var x1 = n(), y1 = n(), x2 = n(), y2 = n(), ex = n(), ey = n();
        if (rel) {
          x1 += x;
          y1 += y;
          x2 += x;
          y2 += y;
          ex += x;
          ey += y;
        }
        p.cubicTo(x1, y1, x2, y2, ex, ey);
        lcx = x2;
        lcy = y2;
        x = ex;
        y = ey;
      case 'S':
        var x2 = n(), y2 = n(), ex = n(), ey = n();
        if (rel) {
          x2 += x;
          y2 += y;
          ex += x;
          ey += y;
        }
        final x1 = 2 * x - lcx, y1 = 2 * y - lcy;
        p.cubicTo(x1, y1, x2, y2, ex, ey);
        lcx = x2;
        lcy = y2;
        x = ex;
        y = ey;
      case 'A':
        final rx = n(), ry = n(), rot = n(), large = n(), sweep = n();
        var ex = n(), ey = n();
        if (rel) {
          ex += x;
          ey += y;
        }
        p.arcToPoint(Offset(ex, ey), radius: Radius.elliptical(rx, ry), rotation: rot, largeArc: large != 0, clockwise: sweep != 0);
        x = ex;
        y = ey;
        lcx = x;
        lcy = y;
      case 'Z':
        p.close();
        x = sx;
        y = sy;
        lcx = x;
        lcy = y;
      default:
        i++;
    }
  }
  return p;
}

/// Re-draws a path with a tiny hand-made wobble, like a pencil line.
Path _wobble(Path src, int seed) {
  final out = Path();
  final ph = (seed % 100) / 17.0;
  for (final ui.PathMetric m in src.computeMetrics()) {
    const step = 0.6;
    final len = m.length;
    if (len < 0.5) {
      out.addPath(m.extractPath(0, len), Offset.zero);
      continue;
    }
    var first = true;
    for (double t = 0; t <= len + 0.001; t += step) {
      final tt = math.min(t, len);
      final tan = m.getTangentForOffset(tt);
      if (tan == null) continue;
      final nrm = Offset(-tan.vector.dy, tan.vector.dx);
      final amp = 0.22 * math.sin(tt * 0.9 + ph) + 0.12 * math.sin(tt * 2.3 + ph * 2);
      final pt = tan.position + nrm * amp;
      if (first) {
        out.moveTo(pt.dx, pt.dy);
        first = false;
      } else {
        out.lineTo(pt.dx, pt.dy);
      }
      if (tt >= len) break;
    }
    if (m.isClosed) out.close();
  }
  return out;
}

class SketchIcon extends StatelessWidget {
  final String name;
  final double size;
  final Color? color;
  const SketchIcon(this.name, {super.key, this.size = 22, this.color});

  @override
  Widget build(BuildContext context) {
    final c = color ?? IconTheme.of(context).color ?? DefaultTextStyle.of(context).style.color ?? Colors.white;
    return SizedBox.square(dimension: size, child: CustomPaint(painter: _SketchPainter(_pathsFor(name), c)));
  }
}

class _SketchPainter extends CustomPainter {
  final List<Path> paths;
  final Color color;
  _SketchPainter(this.paths, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final main = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final ghost = Paint()
      ..color = color.withValues(alpha: color.a * 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.save();
    canvas.translate(0.9, 0.7);
    canvas.rotate(0.02);
    for (final p in paths) {
      canvas.drawPath(p, ghost);
    }
    canvas.restore();
    for (final p in paths) {
      canvas.drawPath(p, main);
    }
  }

  @override
  bool shouldRepaint(_SketchPainter old) => old.color != color || old.paths != paths;
}
