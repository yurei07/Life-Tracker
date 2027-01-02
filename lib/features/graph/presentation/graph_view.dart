import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:life_tracker/features/graph/domain/graph_builder.dart';

const _nothingRed = Color(0xFFD71920);

/// Интерактивный граф связей: тёмный холст с точечной матрицей,
/// светящиеся монохромные узлы (хабы крупнее), красные акценты Nothing
/// для активных целей и главных хабов. [compact] — компактный вид
/// для виджета главного экрана: заполняет доступную область и подписывает
/// цели, заметки, теги и хабы.
class GraphView extends StatelessWidget {
  const GraphView({
    super.key,
    required this.graph,
    this.interactive = true,
    this.compact = false,
    this.onNodeTap,
  });

  final RelationsGraph graph;
  final bool interactive;
  final bool compact;
  final ValueChanged<GraphNode>? onNodeTap;

  /// Холст фиксированного размера: раскладка детерминирована, а в полном
  /// режиме вписывается в экран через FittedBox — зум работает дальше.
  Size get _canvas => compact ? const Size(380, 230) : const Size(600, 600);

  @override
  Widget build(BuildContext context) {
    if (!interactive) {
      if (!compact) return _fixedCanvas(_canvas);
      return LayoutBuilder(
        builder: (context, constraints) {
          final width =
              constraints.hasBoundedWidth &&
                  constraints.maxWidth.isFinite &&
                  constraints.maxWidth > 0
              ? constraints.maxWidth
              : _canvas.width;
          final height =
              constraints.hasBoundedHeight &&
                  constraints.maxHeight.isFinite &&
                  constraints.maxHeight > 0
              ? constraints.maxHeight
              : _canvas.height;
          final size = Size(width, height);
          final horizontalInset = math.min(44.0, width * 0.16);
          final topInset = math.min(14.0, height * 0.08);
          final bottomInset = math.min(28.0, height * 0.18);
          final bounds = Rect.fromLTRB(
            horizontalInset,
            topInset,
            math.max(horizontalInset + 1, width - horizontalInset),
            math.max(topInset + 1, height - bottomInset),
          );
          return SizedBox(
            width: width,
            height: height,
            child: _GraphCanvas(
              graph: graph,
              positions: graphLayout(graph, size, bounds: bounds),
              compact: true,
              onNodeTap: onNodeTap,
            ),
          );
        },
      );
    }
    final canvas = _fixedCanvas(_canvas);
    return InteractiveViewer(
      minScale: 0.5,
      maxScale: 4,
      boundaryMargin: const EdgeInsets.all(600),
      child: FittedBox(fit: BoxFit.contain, child: canvas),
    );
  }

  Widget _fixedCanvas(Size size) {
    return SizedBox(
      width: size.width,
      height: size.height,
      child: _GraphCanvas(
        graph: graph,
        positions: graphLayout(graph, size),
        compact: compact,
        onNodeTap: onNodeTap,
      ),
    );
  }
}

class _GraphCanvas extends StatelessWidget {
  const _GraphCanvas({
    required this.graph,
    required this.positions,
    required this.compact,
    required this.onNodeTap,
  });

  final RelationsGraph graph;
  final Map<String, Offset> positions;
  final bool compact;
  final ValueChanged<GraphNode>? onNodeTap;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF0A0A0A),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _DotMatrixPainter(compact: compact)),
          ),
          Positioned.fill(
            child: CustomPaint(
              painter: _GraphEdgesPainter(
                edges: graph.edges,
                positions: positions,
              ),
            ),
          ),
          for (final node in graph.nodes)
            if (positions.containsKey(node.id))
              _GraphNodeView(
                node: node,
                center: positions[node.id]!,
                compact: compact,
                onTap: onNodeTap == null ? null : () => onNodeTap!(node),
              ),
        ],
      ),
    );
  }
}

class _GraphNodeView extends StatelessWidget {
  const _GraphNodeView({
    required this.node,
    required this.center,
    required this.compact,
    required this.onTap,
  });

  final GraphNode node;
  final Offset center;
  final bool compact;
  final VoidCallback? onTap;

  double get _size {
    if (compact) return (4 + node.links * 1.6).clamp(4.0, 10.0);
    return (10 + node.links * 3.2).clamp(10.0, 26.0);
  }

  double get _labelWidth => compact ? 78 : 84;

  /// В компактном виде подписываем цели, привычки, заметки, теги и хабы;
  /// обычные задачи остаются точками, чтобы не засорять граф.
  bool get _showLabel =>
      !compact || node.kind != GraphNodeKind.task || node.isHub;

  @override
  Widget build(BuildContext context) {
    final accent = node.highlight;
    final core = accent
        ? _nothingRed
        : Colors.white.withValues(alpha: node.isHub ? 1.0 : 0.78);
    final glowAlpha = accent
        ? 0.85
        : node.isHub
        ? 0.55
        : 0.32;
    final glow = accent
        ? _nothingRed.withValues(alpha: glowAlpha)
        : Colors.white.withValues(alpha: glowAlpha);
    final size = _size;
    final labelWidth = _labelWidth;
    final showLabel = _showLabel;

    return Positioned(
      left: center.dx - labelWidth / 2,
      top: center.dy - size / 2,
      width: labelWidth,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: core,
                boxShadow: [
                  BoxShadow(
                    color: glow,
                    blurRadius: size * (compact ? 2.3 : 2.0),
                    spreadRadius: compact ? 1.1 : 1.8,
                  ),
                  BoxShadow(
                    color: glow.withValues(alpha: glowAlpha * 0.55),
                    blurRadius: size * (compact ? 3.8 : 3.4),
                  ),
                ],
              ),
            ),
            if (showLabel) ...[
              SizedBox(height: compact ? 2 : 5),
              GraphNodeLabel(node: node, compact: compact),
            ],
          ],
        ),
      ),
    );
  }
}

class _GraphEdgesPainter extends CustomPainter {
  const _GraphEdgesPainter({required this.edges, required this.positions});

  final List<GraphEdge> edges;
  final Map<String, Offset> positions;

  @override
  void paint(Canvas canvas, Size size) {
    for (final edge in edges) {
      final from = positions[edge.from];
      final to = positions[edge.to];
      if (from == null || to == null) continue;
      final paint = Paint()
        ..strokeWidth = edge.kind == GraphEdgeKind.binding ? 1.1 : 0.8
        ..color = _edgeColor(edge);
      canvas.drawLine(from, to, paint);
    }
  }

  Color _edgeColor(GraphEdge edge) {
    switch (edge.kind) {
      case GraphEdgeKind.binding:
        return Colors.white.withValues(alpha: 0.34);
      case GraphEdgeKind.mention:
        return Colors.white.withValues(alpha: 0.22);
      case GraphEdgeKind.tag:
        return Colors.white.withValues(alpha: 0.13);
    }
  }

  @override
  bool shouldRepaint(covariant _GraphEdgesPainter oldDelegate) {
    return oldDelegate.edges != edges || oldDelegate.positions != positions;
  }
}

/// Точечная матрица в стиле Nothing OS.
class _DotMatrixPainter extends CustomPainter {
  const _DotMatrixPainter({required this.compact});

  final bool compact;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.05);
    final spacing = compact ? 16.0 : 26.0;
    final radius = compact ? 0.8 : 1.1;
    for (var x = spacing / 2; x < size.width; x += spacing) {
      for (var y = spacing / 2; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), radius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotMatrixPainter oldDelegate) {
    return oldDelegate.compact != compact;
  }
}

/// Подпись узла: в полном режиме обычная, в компактном — мелкая,
/// с обрезкой длинного текста многоточием.
class GraphNodeLabel extends StatelessWidget {
  const GraphNodeLabel({super.key, required this.node, this.compact = false});

  final GraphNode node;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: compact ? 78 : 84,
      child: Text(
        node.label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: theme.textTheme.labelSmall?.copyWith(
          fontSize: compact ? 9 : null,
          height: compact ? 1.1 : null,
          color: node.highlight
              ? _nothingRed
              : Colors.white.withValues(alpha: node.isHub ? 0.92 : 0.74),
          fontWeight: FontWeight.w600,
          shadows: const [Shadow(color: Color(0xCC000000), blurRadius: 4)],
        ),
      ),
    );
  }
}

/// Точка легенды с подписью.
class GraphLegendDot extends StatelessWidget {
  const GraphLegendDot({
    super.key,
    required this.label,
    this.accent = false,
    this.outline = false,
  });

  final String label;
  final bool accent;
  final bool outline;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: accent
                ? _nothingRed
                : Colors.white.withValues(alpha: outline ? 0.25 : 0.8),
            border: outline
                ? Border.all(color: Colors.white.withValues(alpha: 0.5))
                : null,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: Colors.white.withValues(alpha: 0.7)),
        ),
      ],
    );
  }
}
