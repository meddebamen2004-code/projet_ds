import 'dart:math';

import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_text_field.dart';

/// Home-made captcha (no Google reCAPTCHA): a random 5-character code drawn
/// with noise lines. Place it inside a [Form]: Form.validate() checks the answer.
/// After a failed attempt, call refresh() through a GlobalKey &lt;CaptchaFieldState&gt;.
class CaptchaField extends StatefulWidget {
  const CaptchaField({super.key});

  @override
  State<CaptchaField> createState() => CaptchaFieldState();
}

class CaptchaFieldState extends State<CaptchaField> {
  // No 0/O/1/I to avoid confusion.
  static const _chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final _rnd = Random.secure();
  final _ctrl = TextEditingController();
  late String _code = _generate();
  late int _seed = _rnd.nextInt(1 << 30);

  String _generate() =>
      List.generate(5, (_) => _chars[_rnd.nextInt(_chars.length)]).join();

  void refresh() {
    setState(() {
      _code = _generate();
      _seed = _rnd.nextInt(1 << 30);
      _ctrl.clear();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: CustomPaint(
                  painter: _CaptchaPainter(_code, _seed),
                  child: const SizedBox(height: 48, width: double.infinity),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              onPressed: refresh,
              tooltip: 'Nouveau code',
              icon: const Icon(Icons.refresh, color: AppColors.primary),
              style: IconButton.styleFrom(
                backgroundColor: Colors.white,
                fixedSize: const Size(48, 48),
                side: const BorderSide(color: AppColors.border),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        AppTextField(
          controller: _ctrl,
          hint: 'Saisissez le code',
          textInputAction: TextInputAction.done,
          validator: (v) =>
              (v ?? '').trim().toUpperCase() == _code ? null : 'Code incorrect.',
        ),
      ],
    );
  }
}

class _CaptchaPainter extends CustomPainter {
  final String code;
  final int seed;
  _CaptchaPainter(this.code, this.seed);

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = Random(seed);
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.lightBg);

    final line = Paint()
      ..strokeWidth = 1.3
      ..style = PaintingStyle.stroke;
    for (var i = 0; i < 6; i++) {
      line.color = AppColors.primary.withAlpha(60 + rnd.nextInt(60));
      canvas.drawLine(
        Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height),
        Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height),
        line,
      );
    }

    final slot = size.width / code.length;
    for (var i = 0; i < code.length; i++) {
      final tp = TextPainter(
        text: TextSpan(
          text: code[i],
          style: TextStyle(
            fontSize: 22.0 + rnd.nextInt(6),
            fontWeight: FontWeight.w800,
            color: AppColors.text,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.save();
      canvas.translate(
          slot * i + slot / 2, size.height / 2 + (rnd.nextDouble() - 0.5) * 8);
      canvas.rotate((rnd.nextDouble() - 0.5) * 0.6);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }

    final dot = Paint()..color = AppColors.primary.withAlpha(90);
    for (var i = 0; i < 25; i++) {
      canvas.drawCircle(
        Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height),
        1,
        dot,
      );
    }
  }

  @override
  bool shouldRepaint(_CaptchaPainter old) =>
      old.code != code || old.seed != seed;
}