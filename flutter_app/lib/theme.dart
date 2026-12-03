import 'dart:math' as math;
import 'package:flutter/material.dart';

const kAccent = Color(0xFF5BE08A);
const kBg = Color(0xFF0A1512);
const kPanel = Color(0xFF14241F);
const kMuted = Color(0xFF8FA8A0);

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: kAccent,
    brightness: Brightness.dark,
  ).copyWith(primary: kAccent, onPrimary: kBg, surface: kPanel);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: kBg,
    appBarTheme: const AppBarTheme(backgroundColor: kBg, elevation: 0, scrolledUnderElevation: 0),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      hintStyle: const TextStyle(color: kMuted),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(46),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(23)),
      ),
    ),
  );
}

class Panel extends StatelessWidget {
  final Widget child;
  final double radius;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  const Panel({super.key, required this.child, this.radius = 18, this.padding = const EdgeInsets.all(16), this.onTap});
  @override
  Widget build(BuildContext context) => Material(
        color: kPanel,
        borderRadius: BorderRadius.circular(radius),
        child: InkWell(
          borderRadius: BorderRadius.circular(radius),
          onTap: onTap,
          child: Padding(padding: padding, child: SizedBox(width: double.infinity, child: child)),
        ),
      );
}

class Caption extends StatelessWidget {
  final String text;
  final Color color;
  const Caption(this.text, {super.key, this.color = kAccent});
  @override
  Widget build(BuildContext context) => Text(text,
      style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: .6));
}

/// The SeedRoad mark: a road that winds up to a sprout (same drawing as the app icon).
class LogoBadge extends StatelessWidget {
  final double size;
  const LogoBadge({super.key, this.size = 44});
  @override
  Widget build(BuildContext context) => SizedBox(width: size, height: size, child: CustomPaint(painter: _MarkPainter()));
}

class _MarkPainter extends CustomPainter {
  static const _p = [Offset(32, 94), Offset(32, 66), Offset(70, 64), Offset(50, 38)];

  static List<double> _bez(double t) {
    final u = 1 - t;
    double c(double a, double b, double cc, double d) => u * u * u * a + 3 * u * u * t * b + 3 * u * t * t * cc + t * t * t * d;
    double dv(double a, double b, double cc, double d) => 3 * u * u * (b - a) + 6 * u * t * (cc - b) + 3 * t * t * (d - cc);
    return [c(_p[0].dx, _p[1].dx, _p[2].dx, _p[3].dx), c(_p[0].dy, _p[1].dy, _p[2].dy, _p[3].dy),
      dv(_p[0].dx, _p[1].dx, _p[2].dx, _p[3].dx), dv(_p[0].dy, _p[1].dy, _p[2].dy, _p[3].dy)];
  }

  static Path _ribbon(double t0, double t1, double w0, double w1, {int n = 40}) {
    final l = <Offset>[], r = <Offset>[];
    for (var i = 0; i <= n; i++) {
      final t = t0 + (t1 - t0) * i / n;
      final b = _bez(t);
      final len = math.sqrt(b[2] * b[2] + b[3] * b[3]);
      final nx = -b[3] / len, ny = b[2] / len;
      final w = (w0 + (w1 - w0) * i / n) / 2;
      l.add(Offset(b[0] + nx * w, b[1] + ny * w));
      r.add(Offset(b[0] - nx * w, b[1] - ny * w));
    }
    return Path()..addPolygon([...l, ...r.reversed], true);
  }

  static Path _leaf(double s) {
    double f(double x) => 50 + s * (x - 50);
    return Path()
      ..moveTo(50, 30)
      ..cubicTo(f(58), 30, f(66), 24, f(68), 14)
      ..cubicTo(f(58), 14, 50, 20, 50, 30)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    final rr = RRect.fromRectAndRadius(const Rect.fromLTWH(0, 0, 100, 100), const Radius.circular(22));
    canvas.drawRRect(
        rr,
        Paint()
          ..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  colors: [Color(0xFF12342A), Color(0xFF08160F)])
              .createShader(const Rect.fromLTWH(0, 0, 100, 100)));
    canvas.drawPath(_ribbon(0, 1, 26, 5), Paint()..color = const Color(0xFF3E6F60));
    for (var i = 0; i < 9; i += 2) {
      final t0 = i / 9;
      canvas.drawPath(_ribbon(t0 + .02, t0 + .1, (26 - 21 * (t0 + .02)) * .09, (26 - 21 * (t0 + .1)) * .09, n: 8),
          Paint()..color = const Color(0xFFF5C451));
    }
    canvas.drawPath(Path()..addPolygon(const [Offset(48.3, 45), Offset(51.7, 45), Offset(51.4, 27), Offset(48.6, 27)], true),
        Paint()..color = const Color(0xFF5BE08A));
    canvas.drawPath(_leaf(-1), Paint()..color = const Color(0xFF8DF0AE));
    canvas.drawPath(_leaf(1), Paint()..color = const Color(0xFF5BE08A));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// Centers content and caps the width so the web version reads like the phone one.
class CenteredPage extends StatelessWidget {
  final Widget child;
  const CenteredPage({super.key, required this.child});
  @override
  Widget build(BuildContext context) => Center(
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: child));
}
