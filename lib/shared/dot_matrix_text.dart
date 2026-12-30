import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Надпись точечной матрицей в стиле Nothing OS: глифы рендерятся
/// в маленьком разрешении и сэмплируются в сетку круглых точек.
class DotMatrixText extends StatefulWidget {
  const DotMatrixText({
    super.key,
    required this.text,
    this.color,
    this.cell = 3,
    this.dotRadius = 1.05,
    this.fontSize = 10,
  });

  final String text;
  final Color? color;
  final double cell;
  final double dotRadius;
  final double fontSize;

  @override
  State<DotMatrixText> createState() => _DotMatrixTextState();
}

class _DotMatrixTextState extends State<DotMatrixText> {
  static final Map<String, List<List<bool>>> _cache = {};

  List<List<bool>>? _matrix;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant DotMatrixText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text ||
        oldWidget.fontSize != widget.fontSize) {
      _load();
    }
  }

  Future<void> _load() async {
    final key = '${widget.fontSize}:${widget.text}';
    final cached = _cache[key];
    if (cached != null) {
      setState(() => _matrix = cached);
      return;
    }
    final painter = TextPainter(
      text: TextSpan(
        text: widget.text,
        style: TextStyle(
          fontSize: widget.fontSize,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final width = painter.width.ceil();
    final height = painter.height.ceil();
    if (width <= 0 || height <= 0) return;
    final recorder = ui.PictureRecorder();
    painter.paint(Canvas(recorder), Offset.zero);
    final image = recorder.endRecording().toImageSync(width, height);
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    image.dispose();
    if (data == null || !mounted) return;
    final matrix = [
      for (var y = 0; y < height; y++)
        [
          for (var x = 0; x < width; x++)
            data.getUint8((y * width + x) * 4 + 3) > 96,
        ],
    ];
    _cache[key] = matrix;
    if (mounted) setState(() => _matrix = matrix);
  }

  @override
  Widget build(BuildContext context) {
    final matrix = _matrix;
    if (matrix == null || matrix.isEmpty) {
      return SizedBox(height: widget.fontSize * 1.4);
    }
    return CustomPaint(
      size: Size(
        matrix.first.length * widget.cell,
        matrix.length * widget.cell,
      ),
      painter: _DotMatrixPainter(
        matrix: matrix,
        color: widget.color ?? Theme.of(context).colorScheme.onSurface,
        cell: widget.cell,
        dotRadius: widget.dotRadius,
      ),
    );
  }
}

class _DotMatrixPainter extends CustomPainter {
  const _DotMatrixPainter({
    required this.matrix,
    required this.color,
    required this.cell,
    required this.dotRadius,
  });

  final List<List<bool>> matrix;
  final Color color;
  final double cell;
  final double dotRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (var y = 0; y < matrix.length; y++) {
      for (var x = 0; x < matrix[y].length; x++) {
        if (!matrix[y][x]) continue;
        canvas.drawCircle(
          Offset((x + 0.5) * cell, (y + 0.5) * cell),
          dotRadius,
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotMatrixPainter oldDelegate) =>
      oldDelegate.matrix != matrix ||
      oldDelegate.color != color ||
      oldDelegate.cell != cell ||
      oldDelegate.dotRadius != dotRadius;
}
