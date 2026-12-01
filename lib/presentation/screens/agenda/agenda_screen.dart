import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../../../core/utils/app_feedback.dart';
import '../../../data/models/followup_model.dart';
import '../../providers/call_log_provider.dart';
import '../../providers/core_providers.dart';
import '../../widgets/follow_up_card.dart';
import '../../widgets/notification_bell.dart';

enum AgendaSegment { today, overdue, upcoming, completed }

class AgendaScreen extends ConsumerStatefulWidget {
  const AgendaScreen({super.key});

  @override
  ConsumerState<AgendaScreen> createState() => _AgendaScreenState();
}

class _AgendaScreenState extends ConsumerState<AgendaScreen> {
  List<Followup> _followups = const [];
  bool _isLoading = true;
  String? _fetchError;

  @override
  void initState() {
    super.initState();
    _fetchFollowups();
  }

  Future<void> _fetchFollowups() async {
    setState(() => _fetchError = null);
    try {
      final list = await ref.read(followupRepositoryProvider).getFollowUps();
      if (!mounted) return;
      setState(() {
        _followups = list;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _fetchError = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _fetchError = 'Failed to load follow-ups.';
        _isLoading = false;
      });
    }
  }

  Future<void> _completeFollowup(int id) async {
    try {
      await ref.read(followupRepositoryProvider).completeFollowUp(
            id,
            outcomeNotes: 'Completed from Agenda tab',
          );
      if (!mounted) return;
      AppFeedback.showToast(
        context,
        'Follow-up completed',
        type: FeedbackType.success,
      );
      _fetchFollowups();
    } on ApiException catch (e) {
      if (!mounted) return;
      await AppFeedback.showAlert(
        context,
        title: 'Error',
        message: e.message,
        type: FeedbackType.error,
      );
    }
  }

  List<Followup> _filterBySegment(AgendaSegment segment) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);

    return _followups.where((item) {
      final dt = item.effectiveDate ?? now;

      if (segment == AgendaSegment.completed) {
        return item.status == 'COMPLETED';
      }
      if (item.status == 'COMPLETED' || item.status == 'CANCELLED') {
        return false;
      }
      if (segment == AgendaSegment.overdue) {
        return item.status == 'OVERDUE' || dt.isBefore(todayStart);
      }
      if (segment == AgendaSegment.today) {
        return !dt.isBefore(todayStart) && !dt.isAfter(todayEnd);
      }
      return dt.isAfter(todayEnd);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(callRefreshTickProvider, (_, __) => _fetchFollowups());
    final activeSegment = ref.watch(agendaFilterProvider);
    final filtered = _filterBySegment(activeSegment);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Follow-up Agenda'),
        actions: const [
          NotificationBell(),
          SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: AppColors.card,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: AgendaSegment.values.map((seg) {
                final selected = seg == activeSegment;
                final label = switch (seg) {
                  AgendaSegment.today => 'Today',
                  AgendaSegment.overdue => 'Overdue',
                  AgendaSegment.upcoming => 'Upcoming',
                  AgendaSegment.completed => 'Done',
                };
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () =>
                          ref.read(agendaFilterProvider.notifier).state = seg,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primary
                              : AppColors.background,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color:
                                selected ? AppColors.primary : AppColors.border,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          label,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w600,
                            color: selected
                                ? Colors.white
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const Divider(),
          if (_fetchError != null)
            Container(
              color: AppColors.dangerBg,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 18,
                    color: AppColors.danger,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _fetchError!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.danger,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _fetchFollowups,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  )
                : filtered.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                activeSegment == AgendaSegment.completed
                                    ? Icons.check_box_outlined
                                    : Icons.calendar_today_outlined,
                                size: 48,
                                color: AppColors.textMuted,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'No ${activeSegment.name} follow-ups',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                activeSegment == AgendaSegment.overdue
                                    ? 'Great! You have cleared all overdue tasks.'
                                    : 'Scheduled follow-ups will appear here.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        color: AppColors.primary,
                        onRefresh: _fetchFollowups,
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
                          itemCount: filtered.length,
                          itemBuilder: (_, index) => FollowUpCard(
                            followup: filtered[index],
                            onComplete: _completeFollowup,
                            onPressLead: (leadId) =>
                                context.push('/leads/$leadId'),
                          ),
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
