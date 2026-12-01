import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/lead_constants.dart';
import '../../core/network/api_exception.dart';
import '../../core/utils/app_feedback.dart';
import '../providers/call_log_provider.dart';

class PostCallOutcomeSheet extends StatefulWidget {
  final ActiveCallData callData;
  final Future<void> Function(
    String outcomeId,
    String notes,
    DateTime? nextFollowupDate,
  ) onSubmit;

  const PostCallOutcomeSheet({
    super.key,
    required this.callData,
    required this.onSubmit,
  });

  @override
  State<PostCallOutcomeSheet> createState() => _PostCallOutcomeSheetState();
}

class _PostCallOutcomeSheetState extends State<PostCallOutcomeSheet> {
  final _notesController = TextEditingController();
  String _selectedOutcome = 'INTERESTED';
  int? _followupDays;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    setState(() => _isSubmitting = true);
    final DateTime? nextDate = _followupDays != null
        ? DateTime.now().add(Duration(days: _followupDays!))
        : null;

    try {
      await widget.onSubmit(_selectedOutcome, _notesController.text, nextDate);
      if (!mounted) return;
      Navigator.of(context).pop();
      AppFeedback.showToast(
        context,
        'Call outcome logged successfully',
        type: FeedbackType.success,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      await AppFeedback.showAlert(
        context,
        title: 'Save Error',
        message: e.message,
        type: FeedbackType.error,
      );
    } catch (e) {
      if (!mounted) return;
      await AppFeedback.showAlert(
        context,
        title: 'Save Error',
        message: 'Could not save call log. Please check connection.',
        type: FeedbackType.error,
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: const BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 12, 14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Log Call Outcome',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${widget.callData.leadName}${widget.callData.companyName != null ? ' • ${widget.callData.companyName}' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _isSubmitting ? null : () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          const Divider(),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'CALL RESULT',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...LeadConstants.callOutcomes.map((opt) {
                    final selected = _selectedOutcome == opt.id;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => setState(() => _selectedOutcome = opt.id),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: selected
                                ? opt.color.withValues(alpha: 0.08)
                                : AppColors.card,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: selected ? opt.color : AppColors.border,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                opt.icon,
                                size: 18,
                                color: selected
                                    ? opt.color
                                    : AppColors.textSecondary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  opt.label,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: selected
                                        ? opt.color
                                        : AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 8),
                  const Text(
                    'CALL NOTES & ACTION ITEMS',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _notesController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText:
                          'e.g. Discussed pricing package. Client requested updated proposal.',
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'SCHEDULE NEXT FOLLOW-UP',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (final item in const [
                        (label: 'None', days: null),
                        (label: '+1 Day', days: 1),
                        (label: '+3 Days', days: 3),
                        (label: '+1 Week', days: 7),
                      ])
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(8),
                              onTap: () =>
                                  setState(() => _followupDays = item.days),
                              child: Container(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 10),
                                decoration: BoxDecoration(
                                  color: _followupDays == item.days
                                      ? AppColors.primaryLight
                                      : AppColors.background,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: _followupDays == item.days
                                        ? AppColors.primary
                                        : AppColors.border,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  item.label,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: _followupDays == item.days
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                    color: _followupDays == item.days
                                        ? AppColors.primaryDark
                                        : AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed:
                        _isSubmitting ? null : () => Navigator.pop(context),
                    child: const Text('Discard'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _handleSave,
                    child: Text(
                      _isSubmitting ? 'Saving...' : 'Save Outcome',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
