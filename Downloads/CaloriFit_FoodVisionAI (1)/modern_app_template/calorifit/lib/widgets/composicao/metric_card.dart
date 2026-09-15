import 'package:flutter/material.dart';

/// Cartão individual de métrica com indicador semafórico colorido.
class MetricCard extends StatefulWidget {
  final String title;
  final String value;
  final String unit;
  final String? reference; // ex: "Ideal: 18.5 – 24.9"
  final Color statusColor; // verde / amarelo / vermelho
  final IconData icon;
  final double? progressValue; // 0.0 – 1.0 (opcional)
  final Color progressColor;

  const MetricCard({
    super.key,
    required this.title,
    required this.value,
    required this.unit,
    required this.statusColor,
    required this.icon,
    this.reference,
    this.progressValue,
    this.progressColor = const Color(0xFF38BDF8),
  });

  @override
  State<MetricCard> createState() => _MetricCardState();
}

class _MetricCardState extends State<MetricCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeIn);
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  String get _statusLabel {
    if (widget.statusColor == const Color(0xFF10B981)) return 'Saudável';
    if (widget.statusColor == const Color(0xFFF59E0B)) return 'Atenção';
    return 'Crítico';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgCard = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textMain = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
    final textMuted =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return FadeTransition(
      opacity: _fade,
      child: Container(
        decoration: BoxDecoration(
          color: bgCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: widget.statusColor.withValues(alpha: 0.3), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: widget.statusColor.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row
            Row(children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: widget.statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(widget.icon, color: widget.statusColor, size: 16),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  widget.title,
                  style: TextStyle(
                      color: textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.3),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              // Status badge
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: widget.statusColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: widget.statusColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 3),
                  Text(
                    _statusLabel,
                    style: TextStyle(
                        color: widget.statusColor,
                        fontSize: 8,
                        fontWeight: FontWeight.bold),
                  ),
                ]),
              ),
            ]),

            const SizedBox(height: 10),

            // Value
            RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: widget.value,
                    style: TextStyle(
                        color: textMain,
                        fontSize: 22,
                        fontWeight: FontWeight.bold),
                  ),
                  TextSpan(
                    text: ' ${widget.unit}',
                    style: TextStyle(color: textMuted, fontSize: 12),
                  ),
                ],
              ),
            ),

            if (widget.reference != null) ...[
              const SizedBox(height: 2),
              Text(
                widget.reference!,
                style: TextStyle(color: textMuted, fontSize: 10),
              ),
            ],

            // Optional progress bar
            if (widget.progressValue != null) ...[
              const SizedBox(height: 8),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: widget.progressValue!),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOutCubic,
                builder: (_, v, _) => LinearProgressIndicator(
                  value: v,
                  backgroundColor: Colors.white.withValues(alpha: 0.08),
                  valueColor:
                      AlwaysStoppedAnimation<Color>(widget.progressColor),
                  minHeight: 4,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
