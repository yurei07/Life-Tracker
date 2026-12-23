import 'package:flutter/material.dart';
import 'package:life_tracker/features/graph/domain/graph_builder.dart';

const _nothingRed = Color(0xFFD71920);

/// Интерактивный граф связей: тёмный холст с точечной матрицей,
/// светящиеся монохромные узлы (хабы крупнее), красные акценты Nothing
/// для активных целей и главных хабов. [compact] — уменьшенный вид
/// для виджета главного экрана (без подписей и зума).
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
    final positions = graphLayout(graph, _canvas);
    final canvas = SizedBox(
      width: _canvas.width,
      height: _canvas.height,
      child: _GraphCanvas(
        graph: graph,
        positions: positions,
        compact: compact,
        onNodeTap: onNodeTap,
      ),
    );
    if (!interactive) return canvas;
    return InteractiveViewer(
      minScale: 0.5,
      maxScale: 4,
      boundaryMargin: const EdgeInsets.all(600),
      child: FittedBox(fit: BoxFit.contain, child: canvas),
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
    return Stack(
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

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = node.highlight;
    final core = accent
        ? _nothingRed
        : scheme.onSurface.withValues(
            alpha: node.isHub ? 0.95 : 0.55,
          );
    final glow = accent
        ? _nothingRed.withValues(alpha: 0.55)
        : scheme.onSurface.withValues(alpha: node.isHub ? 0.35 : 0.16);
    final size = _size;

    return Positioned(
      left: center.dx - 42,
      top: center.dy - size / 2,
      width: 84,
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
                boxShadow: [BoxShadow(color: glow, blurRadius: size * 1.6)],
              ),
            ),
            if (!compact) ...[
              const SizedBox(height: 5),
              GraphNodeLabel(node: node),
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
        return Colors.white.withValues(alpha: 0.28);
      case GraphEdgeKind.mention:
        return Colors.white.withValues(alpha: 0.18);
      case GraphEdgeKind.tag:
        return Colors.white.withValues(alpha: 0.10);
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

/// Подпись узла (только в полном режиме).
class GraphNodeLabel extends StatelessWidget {
  const GraphNodeLabel({super.key, required this.node});

  final GraphNode node;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 84,
      child: Text(
        node.label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: theme.textTheme.labelSmall?.copyWith(
          color: node.highlight
              ? _nothingRed
              : Colors.white.withValues(alpha: 0.72),
          fontWeight: FontWeight.w600,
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
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: Colors.white.withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }
}
