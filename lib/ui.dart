import 'dart:math' show min;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'dates.dart';
import 'icons.dart';
import 'models.dart';

/// One color theme. The other shades the app uses are mixed from these.
class Palette {
  final String id, name, tag;
  final bool light;
  final Color bg, surface, soft, soft2, line, text, body, muted, accent, accent2, btnA, btnB, heroA, heroB;
  const Palette(this.id, this.name, this.tag,
      {this.light = false,
      required this.bg,
      required this.surface,
      required this.soft,
      required this.soft2,
      required this.line,
      required this.text,
      required this.body,
      required this.muted,
      required this.accent,
      required this.accent2,
      required this.btnA,
      required this.btnB,
      required this.heroA,
      required this.heroB});
}

const palettes = <Palette>[
  Palette('p1', 'P1 · 16-Bit Fantasy RPG', 'Pixel · Gold & Navy',
      bg: Color(0xFF171A2E), surface: Color(0xFF1C2242), soft: Color(0xFF222A4D), soft2: Color(0xFF2B3563), line: Color(0xFF48548A),
      text: Color(0xFFF8F4E3), body: Color(0xFFD4D8F0), muted: Color(0xFFAEB7E0), accent: Color(0xFFF7D060), accent2: Color(0xFF6FC9CC),
      btnA: Color(0xFFD99B26), btnB: Color(0xFFF7D060), heroA: Color(0xFF222A4D), heroB: Color(0xFF2B3563)),
  Palette('p3', 'P3 · Cozy Valley Wood', 'Pixel · Wood & Parchment', light: true,
      bg: Color(0xFF4E3120), surface: Color(0xFFF8DFA9), soft: Color(0xFFFFF1CF), soft2: Color(0xFFE8C584), line: Color(0xFF8C4B23),
      text: Color(0xFF3D2214), body: Color(0xFF5C3721), muted: Color(0xFF7C4724), accent: Color(0xFF8C4B23), accent2: Color(0xFFD97706),
      btnA: Color(0xFF8C4B23), btnB: Color(0xFFB56F37), heroA: Color(0xFFFFF1CF), heroB: Color(0xFFF8DFA9)),
  Palette('p4', 'P4 · Neon Arcade Cabinet', 'Pixel · Cyan & Magenta',
      bg: Color(0xFF0A0814), surface: Color(0xFF130F26), soft: Color(0xFF1B1536), soft2: Color(0xFF2A2152), line: Color(0xFFFEE440),
      text: Color(0xFFF0F7FF), body: Color(0xFFD8D2F0), muted: Color(0xFF94A3B8), accent: Color(0xFF00F5D4), accent2: Color(0xFFF15BB5),
      btnA: Color(0xFF9B5DE5), btnB: Color(0xFFF15BB5), heroA: Color(0xFF1B1536), heroB: Color(0xFF2A2152)),
  Palette('p10', 'P10 · Pixel Castle Keep', 'Pixel · Stone & Torch',
      bg: Color(0xFF23202A), surface: Color(0xFF2B2733), soft: Color(0xFF352F3D), soft2: Color(0xFF4B4257), line: Color(0xFF756B82),
      text: Color(0xFFF3EAD8), body: Color(0xFFDDD2BE), muted: Color(0xFFA69B8A), accent: Color(0xFFFBBF24), accent2: Color(0xFFA3E635),
      btnA: Color(0xFFD97706), btnB: Color(0xFFFBBF24), heroA: Color(0xFF352F3D), heroB: Color(0xFF4B4257)),
  Palette('p13', 'P13 · Pixel Transit & Metro', 'Pixel · Crisp Slate',
      bg: Color(0xFF16181D), surface: Color(0xFF1E222B), soft: Color(0xFF222630), soft2: Color(0xFF2D3342), line: Color(0xFF394152),
      text: Color(0xFFF1F5F9), body: Color(0xFFCBD5E1), muted: Color(0xFF94A3B8), accent: Color(0xFF38BDF8), accent2: Color(0xFF4ADE80),
      btnA: Color(0xFF0284C7), btnB: Color(0xFF38BDF8), heroA: Color(0xFF222630), heroB: Color(0xFF2D3342)),
];

const defaultTheme = 'p1';
Palette paletteById(String id) => palettes.firstWhere((p) => p.id == id, orElse: () => palettes.firstWhere((p) => p.id == defaultTheme));

/// The current theme's colors. Changed at runtime by [C.apply].
/// (Names are historical: "red" = main accent, "orange" = second accent.)
class C {
  static String id = '';
  static bool light = false;
  static Color bg = const Color(0xFF000000), surface = bg, soft = bg, soft2 = bg, line = bg;
  static Color red = bg, redD = bg, redL = bg, orange = bg, orangeD = bg, orangeL = bg, peach = bg;
  static Color text = bg, muted = bg, body = bg, evExam = bg, evTask = bg;
  static LinearGradient btn = const LinearGradient(colors: [Color(0xFF000000), Color(0xFF000000)]);
  static LinearGradient hero = btn;

  static void apply(Palette p) {
    Color mix(Color a, Color b, double t) => Color.lerp(a, b, t)!;
    id = p.id;
    light = p.light;
    bg = p.bg;
    surface = p.surface;
    soft = p.soft;
    soft2 = p.soft2;
    line = p.line;
    text = p.text;
    body = p.body;
    muted = p.muted;
    redD = p.accent;
    red = mix(p.accent, p.accent2, .5);
    orange = p.accent2;
    orangeD = mix(p.accent, p.accent2, .25);
    redL = p.soft2;
    orangeL = mix(p.soft, p.soft2, .5);
    peach = mix(p.surface, p.accent2, .38);
    evExam = mix(p.surface, p.accent2, .30);
    evTask = mix(p.soft, p.soft2, .8);
    btn = LinearGradient(colors: [p.btnA, p.btnB]);
    hero = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [p.heroA, p.heroB]);
  }
}

Color hexColor(String h) {
  var s = h.replaceAll('#', '');
  if (s.length == 3) s = s.split('').map((c) => '$c$c').join();
  if (s.length == 6) s = 'FF$s';
  return Color(int.tryParse(s, radix: 16) ?? 0xFFC48AA0);
}

ThemeData buildTheme() {
  final base = C.light ? ColorScheme.light : ColorScheme.dark;
  final scheme = base(
    primary: C.orange,
    onPrimary: Colors.white,
    secondary: C.orange,
    surface: C.surface,
    onSurface: C.text,
    surfaceContainerHigh: C.surface,
    surfaceContainerHighest: C.soft2,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: C.light ? Brightness.light : Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: C.bg,
    fontFamily: currentFont,
    textTheme: const TextTheme().apply(bodyColor: C.text, displayColor: C.text, fontFamily: currentFont),
    iconTheme: IconThemeData(color: C.muted),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: C.soft2, borderRadius: BorderRadius.circular(8)),
      textStyle: TextStyle(color: C.text, fontSize: 12),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: C.redD,
      contentTextStyle: TextStyle(color: C.surface, fontWeight: FontWeight.w700, fontFamily: currentFont),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: C.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4), side: BorderSide(color: C.line, width: 2.5)),
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: C.surface,
      headerBackgroundColor: C.soft2,
      headerForegroundColor: C.text,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: C.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(2)),
      side: BorderSide(color: C.text, width: 2),
      fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? C.orange : Colors.transparent),
      checkColor: const WidgetStatePropertyAll(Colors.white),
    ),
    scrollbarTheme: ScrollbarThemeData(thumbColor: WidgetStatePropertyAll(C.peach.withValues(alpha: .6))),
  );
}

/* ---------- text ---------- */
const appFonts = kIsWeb ? _webFonts : _windowsFonts;

// a website can't use the fonts installed on the computer, only the bundled ones
const _webFonts = [
  ('Pixelify Sans', 'Pixel (Pixelify Sans)'),
  ('Silkscreen', 'Pixel (Silkscreen)'),
  ('Atkinson Hyperlegible Next', 'Clean (Atkinson)'),
  ('Gelasio', 'Classic (Gelasio)'),
];

const _windowsFonts = [
  ('Pixelify Sans', 'Pixelify Sans (F2)'),
  ('Silkscreen', 'Pixel (Silkscreen)'),
  ('Segoe UI', 'Clean (Segoe UI)'),
  ('Bahnschrift', 'Modern (Bahnschrift)'),
  ('Consolas', 'Mono (Consolas)'),
  ('Georgia', 'Classic (Georgia)'),
];

String currentFont = 'Pixelify Sans';

/// The closest font that exists here, e.g. for a backup made in the Windows app.
String usableFont(String f) {
  if (appFonts.any((x) => x.$1 == f)) return f;
  return switch (f) {
    'Georgia' => 'Gelasio',
    'Gelasio' => 'Georgia',
    'Atkinson Hyperlegible Next' => 'Segoe UI',
    _ => kIsWeb ? 'Atkinson Hyperlegible Next' : 'Pixelify Sans',
  };
}

TextStyle ts(double size, {FontWeight w = FontWeight.w600, Color? c, double? h, double? ls}) =>
    TextStyle(fontFamily: currentFont, fontSize: size, fontWeight: w, color: c ?? C.text, height: h, letterSpacing: ls);

const w8 = FontWeight.w800;
const w7 = FontWeight.w700;

/* ---------- building blocks ---------- */
class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  final Gradient? gradient;
  final Color? border;
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.fromLTRB(26, 24, 26, 24), this.color, this.gradient, this.border});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        // phones have no room for wide margins
        padding: MediaQuery.sizeOf(context).width < 600 ? EdgeInsets.fromLTRB(min(padding.left, 16), min(padding.top, 20), min(padding.right, 16), min(padding.bottom, 20)) : padding,
        decoration: BoxDecoration(
          color: gradient == null ? (color ?? C.surface) : null,
          gradient: gradient,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: border ?? C.line, width: 2.5),
          boxShadow: const [BoxShadow(color: Color(0xAA000000), blurRadius: 0, offset: Offset(4, 4))],
        ),
        child: child,
      );
}

class Hoverable extends StatefulWidget {
  final Widget Function(bool hover) builder;
  final VoidCallback? onTap;
  final String? tooltip;
  const Hoverable({super.key, required this.builder, this.onTap, this.tooltip});
  @override
  State<Hoverable> createState() => _HoverableState();
}

class _HoverableState extends State<Hoverable> {
  bool h = false;
  @override
  Widget build(BuildContext context) {
    Widget w = MouseRegion(
      cursor: widget.onTap == null ? MouseCursor.defer : SystemMouseCursors.click,
      onEnter: (_) => setState(() => h = true),
      onExit: (_) => setState(() => h = false),
      child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: widget.onTap, child: widget.builder(h)),
    );
    if (widget.tooltip != null) w = Tooltip(message: widget.tooltip!, waitDuration: const Duration(milliseconds: 500), child: w);
    return w;
  }
}

/// Main gradient button.
class GradButton extends StatelessWidget {
  final String label;
  final String? icon;
  final VoidCallback onTap;
  const GradButton(this.label, {super.key, this.icon, required this.onTap});
  @override
  Widget build(BuildContext context) => Hoverable(
        onTap: onTap,
        builder: (h) => AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
          transform: Matrix4.translationValues(0, h ? -1 : 0, 0),
          decoration: BoxDecoration(
            gradient: C.btn,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: C.text.withValues(alpha: .75), width: 2),
            boxShadow: const [BoxShadow(color: Color(0xAA000000), blurRadius: 0, offset: Offset(3, 3))],
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[SketchIcon(icon!, size: 18, color: Colors.white), const SizedBox(width: 8)],
            Flexible(child: Text(label, overflow: TextOverflow.ellipsis, style: ts(14.5, w: w8, c: Colors.white))),
          ]),
        ),
      );
}

/// Soft secondary button.
class SoftButton extends StatelessWidget {
  final String label;
  final String? icon;
  final VoidCallback onTap;
  final bool danger, small, link;
  const SoftButton(this.label, {super.key, this.icon, required this.onTap, this.danger = false, this.small = true, this.link = false});
  @override
  Widget build(BuildContext context) => Hoverable(
        onTap: onTap,
        builder: (h) {
          final fg = danger ? C.red : C.orangeD;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            padding: link
                ? const EdgeInsets.symmetric(horizontal: 6, vertical: 4)
                : small
                    ? const EdgeInsets.symmetric(horizontal: 14, vertical: 7)
                    : const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
            decoration: BoxDecoration(
              color: link
                  ? Colors.transparent
                  : danger
                      ? (h ? C.redL : Colors.transparent)
                      : (h ? const Color(0xFF4A3542) : C.soft2),
              borderRadius: BorderRadius.circular(3),
              border: Border.all(color: danger ? C.red : C.line, width: 2),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (icon != null && !link) ...[SketchIcon(icon!, size: 15, color: fg), const SizedBox(width: 6)],
              Text(label, style: ts(small ? 13 : 14.5, w: w8, c: fg)),
              if (icon != null && link) ...[const SizedBox(width: 4), SketchIcon(icon!, size: 15, color: fg)],
            ]),
          );
        },
      );
}

class IconBtn extends StatelessWidget {
  final String icon;
  final VoidCallback onTap;
  final String? tooltip;
  final double size;
  const IconBtn(this.icon, {super.key, required this.onTap, this.tooltip, this.size = 18});
  @override
  Widget build(BuildContext context) => Hoverable(
        onTap: onTap,
        tooltip: tooltip,
        builder: (h) => AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(color: h ? C.redL : Colors.transparent, borderRadius: BorderRadius.circular(10)),
          child: SketchIcon(icon, size: size, color: h ? C.red : C.muted),
        ),
      );
}

class Dot extends StatelessWidget {
  final Color color;
  final double size;
  const Dot(this.color, {super.key, this.size = 9});
  @override
  Widget build(BuildContext context) => Container(width: size, height: size, decoration: BoxDecoration(color: color, shape: BoxShape.circle));
}

class CourseChip extends StatelessWidget {
  final Course? course;
  const CourseChip(this.course, {super.key});
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Dot(course == null ? C.peach : hexColor(course!.color)),
        const SizedBox(width: 7),
        Flexible(child: Text(course?.name ?? 'General', overflow: TextOverflow.ellipsis, style: ts(13, w: w7, c: C.muted))),
      ]);
}

class Pill extends StatelessWidget {
  final String label;
  final bool on;
  final VoidCallback onTap;
  Pill(this.label, {super.key, required this.on, required this.onTap});
  @override
  Widget build(BuildContext context) => Hoverable(
        onTap: onTap,
        builder: (h) => Container(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: on ? C.redL : C.surface,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: on ? C.redD : (h ? C.peach : C.line), width: 2),
          ),
          child: Text(label, style: ts(13.5, w: w7, c: on ? C.redD : (h ? C.text : C.muted))),
        ),
      );
}

class Progress extends StatelessWidget {
  final double value;
  final double height;
  final Color? track;
  Progress(this.value, {super.key, this.height = 8, this.track});
  @override
  Widget build(BuildContext context) => Container(
        height: height,
        decoration: BoxDecoration(color: track ?? C.soft2, borderRadius: BorderRadius.circular(height)),
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: value.clamp(0.0, 1.0),
          child: Container(decoration: BoxDecoration(gradient: C.btn, borderRadius: BorderRadius.circular(height))),
        ),
      );
}

class EmptyState extends StatelessWidget {
  final String icon, text;
  const EmptyState(this.icon, this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 10),
        child: Column(children: [
          SketchIcon(icon, size: 44, color: C.peach),
          const SizedBox(height: 10),
          Text(text, textAlign: TextAlign.center, style: ts(14.5, c: C.muted)),
        ]),
      );
}

class CardTitle extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const CardTitle(this.title, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: SizedBox(
          width: double.infinity,
          child: Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, spacing: 12, runSpacing: 6, children: [
            Text(title, style: ts(17, w: w8)),
            if (trailing != null) trailing!,
          ]),
        ),
      );
}

class DateBox extends StatelessWidget {
  final DateTime date;
  final Color? color; // e.g. red for a midterm
  const DateBox(this.date, {super.key, this.color});
  static const _m = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'];
  @override
  Widget build(BuildContext context) => Container(
        width: 58,
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: color == null ? C.redL : Color.lerp(C.surface, color, .30),
          borderRadius: BorderRadius.circular(3),
          border: Border.all(color: color ?? C.line, width: 2),
        ),
        child: Column(children: [
          Text(_m[date.month - 1], style: ts(10.5, w: w8, c: color ?? C.red)),
          Text('${date.day}', style: ts(21, w: w8, c: color == null ? C.redD : C.text, h: 1.05)),
          Text(dayShort(date.weekday).toUpperCase(), style: ts(10, w: w8, c: color ?? C.muted)),
        ]),
      );
}

class Divided extends StatelessWidget {
  final List<Widget> children;
  const Divided(this.children, {super.key});
  @override
  Widget build(BuildContext context) => Column(children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) Divider(height: 1, thickness: 1, color: C.line),
          children[i],
        ],
      ]);
}

/// Lays children out in [cols] equal columns.
class Grid extends StatelessWidget {
  final List<Widget> children;
  final int cols;
  final double gap;
  const Grid(this.children, {super.key, required this.cols, this.gap = 24});
  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += cols) {
      final row = <Widget>[];
      for (var j = 0; j < cols; j++) {
        if (j > 0) row.add(SizedBox(width: gap));
        row.add(Expanded(child: i + j < children.length ? children[i + j] : const SizedBox()));
      }
      if (rows.isNotEmpty) rows.add(SizedBox(height: gap));
      rows.add(IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: row)));
    }
    return Column(children: rows);
  }
}

void toast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg), width: 320, duration: const Duration(milliseconds: 1800)));
}

Future<bool> confirmDialog(BuildContext context, String text, {String ok = 'Delete'}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      content: Text(text, style: ts(15, c: C.body, h: 1.4)),
      actions: [
        SoftButton('Cancel', small: false, onTap: () => Navigator.pop(c, false)),
        GradButton(ok, onTap: () => Navigator.pop(c, true)),
      ],
    ),
  );
  return r == true;
}
