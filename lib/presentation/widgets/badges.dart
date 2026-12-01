import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/lead_constants.dart';

class StageBadge extends StatelessWidget {
  final String stageName;
  final String? stageColor;

  const StageBadge({
    super.key,
    required this.stageName,
    this.stageColor,
  });

  @override
  Widget build(BuildContext context) {
    final key = stageName.trim().toUpperCase().replaceAll(' ', '_');
    final preset = LeadConstants.stageStyles[key];
    final color = stageColor != null
        ? AppColors.fromHex(stageColor)
        : (preset?.color ?? AppColors.primary);
    final bg = preset?.background ?? color.withValues(alpha: 0.12);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        stageName,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class PriorityBadge extends StatelessWidget {
  final String priority;

  const PriorityBadge({super.key, required this.priority});

  @override
  Widget build(BuildContext context) {
    final style = LeadConstants.priorityStyles[priority.toUpperCase()] ??
        LeadConstants.priorityStyles['MEDIUM']!;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        style.label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: style.color,
        ),
      ),
    );
  }
}

class IcpStatusBadge extends StatelessWidget {
  final String? status;
  final bool compact;

  const IcpStatusBadge({
    super.key,
    this.status,
    this.compact = true,
  });

  @override
  Widget build(BuildContext context) {
    final key = (status ?? 'NOT_TESTED').toUpperCase();
    final style = LeadConstants.icpStyles[key] ??
        LeadConstants.icpStyles['NOT_TESTED']!;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 11,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: style.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(style.icon, size: compact ? 12 : 14, color: style.color),
          const SizedBox(width: 4),
          Text(
            style.label,
            style: TextStyle(
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w700,
              color: style.color,
            ),
          ),
        ],
      ),
    );
  }
}

class RoleBadge extends StatelessWidget {
  final String role;

  const RoleBadge({super.key, required this.role});

  @override
  Widget build(BuildContext context) {
    final upper = role.toUpperCase();
    final (Color bg, Color fg, Color border) = switch (upper) {
      'ADMIN' => (
          const Color(0xFFF3E8FF),
          const Color(0xFF7E22CE),
          const Color(0xFFE9D5FF),
        ),
      'MANAGER' => (
          const Color(0xFFEFF6FF),
          const Color(0xFF1D4ED8),
          const Color(0xFFBFDBFE),
        ),
      _ => (
          const Color(0xFFECFDF5),
          const Color(0xFF047857),
          const Color(0xFFA7F3D0),
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border),
      ),
      child: Text(
        upper,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}
