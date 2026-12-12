import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Local vector illustration: relaxed for registration, double-biceps for login.
class PoseIllustration extends StatefulWidget {
  const PoseIllustration({super.key, required this.flexing});
  final bool flexing;

  @override
  State<PoseIllustration> createState() => _PoseIllustrationState();
}

class _PoseIllustrationState extends State<PoseIllustration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pose = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 580),
    value: widget.flexing ? 1 : 0,
  );

  @override
  void didUpdateWidget(covariant PoseIllustration oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.flexing != widget.flexing) {
      _pose.animateTo(widget.flexing ? 1 : 0, curve: Curves.easeInOutCubic);
    }
  }

  @override
  void dispose() {
    _pose.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.flexing
        ? 'Ilustrasi orang berpose front double biceps'
        : 'Ilustrasi orang berdiri santai',
    image: true,
    child: Container(
      height: 188,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF15353C), Color(0xFF111D26)],
        ),
        border: Border.all(
          color: const Color(0xFF00F0FF).withValues(alpha: .2),
        ),
      ),
      child: AnimatedBuilder(
        animation: _pose,
        builder: (context, _) => CustomPaint(
          painter: _PersonPainter(_pose.value),
          child: const SizedBox.expand(),
        ),
      ),
    ),
  );
}

class _PersonPainter extends CustomPainter {
  const _PersonPainter(this.flex);
  final double flex;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width / 320, size.height / 188);
    canvas.save();
    canvas.translate(
      (size.width - 320 * scale) / 2,
      (size.height - 188 * scale) / 2,
    );
    canvas.scale(scale);

    final glow = Paint()
      ..color = const Color(0xFF00F0FF).withValues(alpha: .09);
    canvas.drawCircle(const Offset(160, 84), 84, glow);
    final body = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 22
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0xFF32D7DF);
    final accent = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFB0F7EB);
    // Legs and athletic torso remain fixed while both arms move.
    canvas.drawLine(const Offset(150, 142), const Offset(139, 182), body);
    canvas.drawLine(const Offset(170, 142), const Offset(181, 182), body);
    final torso = Path()
      ..moveTo(129, 66)
      ..quadraticBezierTo(160, 81, 191, 66)
      ..lineTo(179, 143)
      ..quadraticBezierTo(160, 152, 141, 143)
      ..close();
    canvas.drawPath(torso, Paint()..color = const Color(0xFF078C9D));
    canvas.drawLine(const Offset(141, 94), const Offset(179, 94), accent);
    canvas.drawCircle(
      const Offset(160, 46),
      22,
      Paint()..color = const Color(0xFFB0F7EB),
    );
    final hair = Path()
      ..moveTo(139, 43)
      ..quadraticBezierTo(136, 16, 160, 22)
      ..quadraticBezierTo(184, 17, 182, 43)
      ..quadraticBezierTo(164, 35, 139, 43);
    canvas.drawPath(hair, Paint()..color = const Color(0xFF073B49));
    for (final side in [-1.0, 1.0]) {
      Offset point(double x, double y) => Offset(160 + side * x, y);
      Offset mix(Offset a, Offset b) => Offset.lerp(a, b, flex)!;
      final shoulder = point(31, 75);
      final elbow = mix(point(43, 111), point(80, 72));
      final fist = mix(point(50, 145), point(58, 31));
      canvas.drawLine(shoulder, elbow, body);
      canvas.drawLine(elbow, fist, body..strokeWidth = 17);
      canvas.drawCircle(fist, 10, Paint()..color = const Color(0xFFB0F7EB));
      body.strokeWidth = 22;
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PersonPainter oldDelegate) =>
      oldDelegate.flex != flex;
}
