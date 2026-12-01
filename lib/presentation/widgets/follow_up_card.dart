import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/followup_model.dart';
import '../providers/call_log_provider.dart';
import 'badges.dart';

class FollowUpCard extends ConsumerWidget {
  final Followup followup;
  final Future<void> Function(int id) onComplete;
  final void Function(int leadId) onPressLead;

  const FollowUpCard({
    super.key,
    required this.followup,
    required this.onComplete,
    required this.onPressLead,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isCompleted = followup.status == 'COMPLETED';
    final isOverdue = !isCompleted &&
        (followup.isOverdue || followup.status == 'OVERDUE');

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isOverdue ? AppColors.dangerBorder : AppColors.border,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: followup.leadId != null
            ? () => onPressLead(followup.leadId!)
            : null,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: isOverdue
                          ? AppColors.dangerBg
                          : isCompleted
                              ? AppColors.primaryLight
                              : AppColors.secondaryLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      _typeIcon(followup.followupType),
                      size: 18,
                      color: isOverdue
                          ? AppColors.danger
                          : isCompleted
                              ? AppColors.primaryDark
                              : AppColors.secondary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          followup.leadName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if (followup.leadCompany != null &&
                            followup.leadCompany!.isNotEmpty)
                          Text(
                            followup.leadCompany!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  PriorityBadge(priority: followup.priority),
                ],
              ),
              if (followup.purpose != null || followup.notes != null) ...[
                const SizedBox(height: 8),
                Text(
                  followup.notes?.isNotEmpty == true
                      ? followup.notes!
                      : (followup.purpose ?? ''),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    height: 1.35,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                    Icons.schedule_rounded,
                    size: 14,
                    color: isOverdue ? AppColors.danger : AppColors.textMuted,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      AppFormatters.dateTime(followup.effectiveDateString),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight:
                            isOverdue ? FontWeight.w700 : FontWeight.w500,
                        color:
                            isOverdue ? AppColors.danger : AppColors.textMuted,
                      ),
                    ),
                  ),
                  if (!isCompleted) ...[
                    if (followup.leadPhone != null &&
                        followup.leadPhone!.isNotEmpty &&
                        followup.leadId != null)
                      IconButton(
                        onPressed: () {
                          ref.read(callLogServiceProvider).startCall(
                                context,
                                callData: ActiveCallData(
                                  leadId: followup.leadId!,
                                  leadName: followup.leadName,
                                  companyName: followup.leadCompany,
                                  phone: followup.leadPhone!,
                                  followupId: followup.id,
                                ),
                              );
                        },
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.primaryLight,
                          foregroundColor: AppColors.primaryDark,
                          minimumSize: const Size(36, 36),
                          padding: EdgeInsets.zero,
                        ),
                        icon: const Icon(Icons.call_rounded, size: 17),
                        tooltip: 'Call Lead',
                      ),
                    const SizedBox(width: 6),
                    TextButton.icon(
                      onPressed: () => onComplete(followup.id),
                      style: TextButton.styleFrom(
                        backgroundColor: AppColors.background,
                        foregroundColor: AppColors.primaryDark,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                          side: const BorderSide(color: AppColors.border),
                        ),
                      ),
                      icon: const Icon(Icons.check_rounded, size: 16),
                      label: const Text(
                        'Done',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ] else
                    const Row(
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Completed',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _typeIcon(String type) {
    switch (type) {
      case 'EMAIL':
        return Icons.mail_outline_rounded;
      case 'MEETING':
        return Icons.calendar_today_rounded;
      case 'TASK':
        return Icons.check_box_outlined;
      case 'NOTE':
        return Icons.description_outlined;
      case 'CALL':
      default:
        return Icons.call_rounded;
    }
  }
}
