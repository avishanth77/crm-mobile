import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../../../core/utils/app_feedback.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/followup_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/call_log_provider.dart';
import '../../providers/core_providers.dart';
import '../../widgets/badges.dart';
import '../../widgets/follow_up_card.dart';
import '../../widgets/notification_bell.dart';
import '../agenda/agenda_screen.dart';

class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({super.key});

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> {
  List<Followup> _todayFollowups = const [];
  List<Followup> _overdueFollowups = const [];
  bool _isLoading = true;
  String? _fetchError;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _fetchError = null);
    try {
      final repo = ref.read(followupRepositoryProvider);
      final results = await Future.wait([
        repo.getToday(),
        repo.getOverdue(),
      ]);

      if (!mounted) return;
      setState(() {
        _todayFollowups = results[0];
        _overdueFollowups = results[1];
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
        _fetchError = 'Unable to load follow-ups. Pull to refresh or retry.';
        _isLoading = false;
      });
    }
  }

  Future<void> _completeFollowup(int id) async {
    try {
      await ref.read(followupRepositoryProvider).completeFollowUp(
            id,
            outcomeNotes: 'Completed from Today mobile agenda.',
          );
      if (!mounted) return;
      AppFeedback.showToast(
        context,
        'Follow-up marked completed',
        type: FeedbackType.success,
      );
      _loadData();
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

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(callRefreshTickProvider, (_, __) => _loadData());

    final user = ref.watch(authProvider).user;
    final greetingName = user?.firstName.isNotEmpty == true
        ? user!.firstName
        : (user?.email.split('@').first ?? 'Sales Rep');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Today'),
        actions: const [
          NotificationBell(),
          SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _loadData,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppFormatters.todayHeader().toUpperCase(),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Hello, $greetingName',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                RoleBadge(role: user?.role ?? 'EXECUTIVE'),
              ],
            ),
            if (_fetchError != null) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.dangerBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.dangerBorder),
                ),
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
                          fontWeight: FontWeight.w600,
                          color: AppColors.danger,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _loadData,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ],
            if (_overdueFollowups.isNotEmpty) ...[
              const SizedBox(height: 16),
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  ref.read(agendaFilterProvider.notifier).state =
                      AgendaSegment.overdue;
                  context.go('/agenda');
                },
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.dangerBorder),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_rounded,
                        color: AppColors.danger,
                        size: 24,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${_overdueFollowups.length} Overdue Follow-up${_overdueFollowups.length > 1 ? 's' : ''}',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.danger,
                              ),
                            ),
                            const Text(
                              'Tap to review and clear pending calls',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.danger,
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Today's Scheduled Calls (${_todayFollowups.length})",
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    ref.read(agendaFilterProvider.notifier).state =
                        AgendaSegment.today;
                    context.go('/agenda');
                  },
                  child: const Text(
                    'View All',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              )
            else if (_todayFollowups.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.task_alt_rounded,
                        size: 44,
                        color: AppColors.primary,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        "You're all caught up!",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'No more calls scheduled for today. Great job!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              ..._todayFollowups.map(
                (f) => FollowUpCard(
                  followup: f,
                  onComplete: _completeFollowup,
                  onPressLead: (leadId) => context.push('/leads/$leadId'),
                ),
              ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _QuickActionCard(
                    icon: Icons.person_add_rounded,
                    iconBg: AppColors.primaryLight,
                    iconColor: AppColors.primaryDark,
                    title: 'New Lead',
                    subtitle: 'Capture prospect',
                    onTap: () => context.push('/leads/create'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickActionCard(
                    icon: Icons.search_rounded,
                    iconBg: AppColors.secondaryLight,
                    iconColor: AppColors.secondary,
                    title: 'Find Lead',
                    subtitle: 'Directory & call',
                    onTap: () => context.go('/leads'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: iconBg,
                child: Icon(icon, size: 18, color: iconColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
