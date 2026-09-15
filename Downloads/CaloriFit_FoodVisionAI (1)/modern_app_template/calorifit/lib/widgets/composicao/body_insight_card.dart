import 'package:flutter/material.dart';

/// Card de insights automáticos gerados pelo ComposicaoService.
class BodyInsightCard extends StatelessWidget {
  final String insight;
  final int index;

  const BodyInsightCard({
    super.key,
    required this.insight,
    required this.index,
  });

  IconData get _icon {
    if (insight.contains('reduziu') || insight.contains('perdeu')) {
      return Icons.trending_down_rounded;
    }
    if (insight.contains('aumentou') || insight.contains('ganhou')) {
      return Icons.trending_up_rounded;
    }
    if (insight.contains('✅') || insight.contains('saudável')) {
      return Icons.check_circle_rounded;
    }
    if (insight.contains('⚠️') || insight.contains('Atenção')) {
      return Icons.warning_amber_rounded;
    }
    return Icons.insights_rounded;
  }

  Color get _color {
    if (insight.contains('reduziu') ||
        insight.contains('✅') ||
        insight.contains('saudável') ||
        insight.contains('🎉') ||
        insight.contains('💪')) {
      return const Color(0xFF10B981);
    }
    if (insight.contains('⚠️') || insight.contains('Atenção')) {
      return const Color(0xFFF59E0B);
    }
    if (insight.contains('aumentou') && insight.contains('gordura')) {
      return const Color(0xFFEF4444);
    }
    return const Color(0xFF38BDF8);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textMain = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 400 + index * 100),
      curve: Curves.easeOut,
      builder: (_, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(
          offset: Offset(0, 16 * (1 - v)),
          child: child,
        ),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _color.withValues(alpha: 0.25), width: 1),
          boxShadow: [
            BoxShadow(
              color: _color.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: _color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(_icon, color: _color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              insight.replaceAll('🎉', '').replaceAll('💪', '')
                  .replaceAll('✅', '').replaceAll('⚠️', '').trim(),
              style: TextStyle(
                color: textMain,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
