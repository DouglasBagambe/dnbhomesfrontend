import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:path_parsing/path_parsing.dart';
import 'signature_paths.dart';

/// Cold-start opening only; routing and optional account sync continue beneath it.
class StartupBrandGate extends StatefulWidget {
  const StartupBrandGate({super.key, required this.ready, required this.child});
  final Future<void> ready;
  final Widget child;
  @override
  State<StartupBrandGate> createState() => _StartupBrandGateState();
}

class _StartupBrandGateState extends State<StartupBrandGate>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animation = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 4080));
  bool _started = false, _ready = false, _leaving = false, _removed = false;
  bool _reduced = false;

  @override
  void initState() {
    super.initState();
    void finishBootstrap() {
      if (!mounted) return;
      _ready = true;
      _leaveIfReady();
    }

    widget.ready.then((_) => finishBootstrap(),
        onError: (Object _, StackTrace __) => finishBootstrap());
    _animation.addStatusListener((_) => _leaveIfReady());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (!_started) {
      _started = true;
      _reduced = reduced;
      if (reduced) _animation.duration = const Duration(milliseconds: 150);
      _animation.forward();
    } else if (reduced && !_reduced) {
      _reduced = true;
      _animation.value = 1;
    }
  }

  void _leaveIfReady() {
    if (_ready && _animation.isCompleted && !_leaving && mounted) {
      setState(() => _leaving = true);
    }
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(fit: StackFit.expand, children: [
      IgnorePointer(
        key: const ValueKey('startup-content'),
        ignoring: !_leaving,
        child: ExcludeSemantics(excluding: !_leaving, child: widget.child),
      ),
      if (!_removed)
        IgnorePointer(
          ignoring: _leaving,
          child: AnimatedOpacity(
            opacity: _leaving ? 0 : 1,
            duration: const Duration(milliseconds: 180),
            onEnd: () {
              if (_leaving && mounted) setState(() => _removed = true);
            },
            child: Semantics(
              label: 'Entering Homes',
              child: ColoredBox(
                color: Theme.of(context).brightness == Brightness.dark
                    ? const Color(0xff1f1e20)
                    : Colors.white,
                child: Center(
                  child: LayoutBuilder(builder: (context, constraints) {
                    final width = math.min(
                        460.0,
                        math.min(constraints.maxWidth * .8,
                            constraints.maxHeight * .8 * 684 / 700));
                    return SizedBox(
                      width: width,
                      height: width * 700 / 684,
                      child: AnimatedBuilder(
                        animation: _animation,
                        builder: (context, _) => CustomPaint(
                          painter: SignaturePainter(
                            milliseconds: _animation.value * 4080,
                            dark:
                                Theme.of(context).brightness == Brightness.dark,
                            reduced: _reduced,
                            opacity: _reduced ? _animation.value : 1,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
        ),
    ]);
  }
}

class _PathReceiver implements PathProxy {
  final path = Path();
  @override
  void moveTo(double x, double y) => path.moveTo(x, y);
  @override
  void lineTo(double x, double y) => path.lineTo(x, y);
  @override
  void cubicTo(
          double x1, double y1, double x2, double y2, double x3, double y3) =>
      path.cubicTo(x1, y1, x2, y2, x3, y3);
  @override
  void close() => path.close();
}

class SignaturePainter extends CustomPainter {
  SignaturePainter(
      {required this.milliseconds,
      required this.dark,
      this.reduced = false,
      this.opacity = 1,
      this.markOnly = false,
      this.color});
  final double milliseconds, opacity;
  final bool dark, reduced, markOnly;
  final Color? color;
  static Path _parse(String data) {
    final receiver = _PathReceiver();
    writeSvgPathDataToPath(data, receiver);
    return receiver.path;
  }

  static final _roof = _parse(stepRoofPath);
  static final _word = _parse(homesWordPath);
  static final _signature = _parse(homesSignaturePath);

  double _ease(double value) =>
      reduced ? 1 : 1 - math.pow(1 - value.clamp(0.0, 1.0), 3).toDouble();

  @override
  void paint(Canvas canvas, Size size) {
    final ink =
        color ?? (dark ? const Color(0xfff5f3e9) : const Color(0xff17382f));
    final progress = milliseconds / (markOnly ? 1653.333 : 1240);
    final paint = Paint()..color = ink;
    canvas.saveLayer(Offset.zero & size,
        Paint()..color = Colors.white.withValues(alpha: opacity));
    if (markOnly) {
      canvas.scale(size.width / 120, size.height / 120);
      canvas.translate(0, 4);
    } else {
      canvas.scale(size.width / 380);
      canvas.translate(0, (size.height * 380 / size.width - 250) / 2);
      final settle = .994 + .006 * _ease((milliseconds - 3700) / 380);
      canvas.translate(190, 125);
      canvas.scale(settle);
      canvas.translate(-190, -125);
      canvas.save();
      canvas.translate(128, 16);
      canvas.scale(1.04);
    }

    void dot(double horizontal, double vertical, double phase) {
      paint
        ..style = PaintingStyle.fill
        ..color = ink.withValues(alpha: phase);
      canvas.drawCircle(Offset(horizontal, vertical + (1 - phase) * 8),
          10 * (.77 + .23 * phase), paint);
    }

    void bar(double horizontal, double vertical, double height, double phase) {
      paint
        ..style = PaintingStyle.fill
        ..color = ink.withValues(alpha: phase);
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(horizontal, vertical + (1 - phase) * 8, 12,
                  height * (.77 + .23 * phase)),
              const Radius.circular(2)),
          paint);
    }

    dot(23, 84, _ease((progress - .10) / .34));
    bar(43, 58, 37, _ease((progress - .14) / .34));
    bar(65, 50, 45, _ease((progress - .21) / .36));
    dot(96, 76, _ease((progress - .29) / .40));
    final roofProgress = _ease((progress - .34) / .52);
    if (roofProgress > 0) {
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = ink.withValues(alpha: _ease((progress - .34) / .16));
      final metric = _roof.computeMetrics().single;
      canvas.drawPath(
          metric.extractPath(0, metric.length * roofProgress), paint);
    }
    if (!markOnly) {
      canvas.restore();
      final wordOpacity = _ease((milliseconds - 660) / 660);
      paint
        ..style = PaintingStyle.fill
        ..color = ink.withValues(alpha: wordOpacity);
      canvas.drawPath(_word, paint);
      paint.color = (dark ? const Color(0xffcfdecf) : const Color(0xff4e6358))
          .withValues(alpha: wordOpacity);
      canvas.drawPath(_signature, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(SignaturePainter old) =>
      milliseconds != old.milliseconds ||
      dark != old.dark ||
      reduced != old.reduced ||
      opacity != old.opacity ||
      markOnly != old.markOnly ||
      color != old.color;
}
