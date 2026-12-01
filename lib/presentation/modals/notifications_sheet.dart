import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/app_feedback.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/notification_model.dart';
import '../providers/notification_provider.dart';

class NotificationsSheet extends ConsumerStatefulWidget {
  final void Function(int leadId)? onSelectLead;

  const NotificationsSheet({super.key, this.onSelectLead});

  @override
  ConsumerState<NotificationsSheet> createState() => _NotificationsSheetState();
}

class _NotificationsSheetState extends ConsumerState<NotificationsSheet> {
  String _filter = 'ALL';

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(notificationsProvider.notifier).fetchAll(),
    );
  }

  Future<void> _handleTap(AppNotification item) async {
    if (!item.isRead) {
      await ref.read(notificationsProvider.notifier).markAsRead(item.id);
    }
    if (item.entityType == 'lead' &&
        item.entityId != null &&
        widget.onSelectLead != null) {
      final leadId = int.tryParse(item.entityId!);
      if (leadId != null && mounted) {
        Navigator.of(context).pop();
        widget.onSelectLead!(leadId);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(notificationsProvider);
    final filtered = state.items.where((item) {
      if (_filter == 'TASKS') {
        return item.notificationType.startsWith('FOLLOW_UP') ||
            item.entityType == 'followup' ||
            item.title.toLowerCase().contains('follow-up') ||
            item.title.toLowerCase().contains('task');
      }
      if (_filter == 'LEADS') {
        return item.notificationType.startsWith('LEAD') ||
            item.entityType == 'lead';
      }
      return true;
    }).toList();

    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(18, 14, 12, 14),
            decoration: const BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 19,
                  backgroundColor: AppColors.primaryLight,
                  child: Icon(
                    Icons.notifications_rounded,
                    size: 20,
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Task Notifications',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        state.unreadCount > 0
                            ? '${state.unreadCount} unread alert(s)'
                            : 'All caught up',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (state.unreadCount > 0)
                  TextButton(
                    onPressed: () async {
                      await ref
                          .read(notificationsProvider.notifier)
                          .markAllAsRead();
                      if (!context.mounted) return;
                      AppFeedback.showToast(
                        context,
                        'All notifications marked as read',
                        type: FeedbackType.success,
                      );
                    },
                    child: const Text(
                      'Mark Read',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          Container(
            color: AppColors.card,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                for (final tab in const [
                  (id: 'ALL', label: 'All Alerts'),
                  (id: 'TASKS', label: 'Tasks & Follow-ups'),
                  (id: 'LEADS', label: 'Lead Stages'),
                ])
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () => setState(() => _filter = tab.id),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: _filter == tab.id
                                ? AppColors.primary
                                : AppColors.background,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: _filter == tab.id
                                  ? AppColors.primary
                                  : AppColors.border,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            tab.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: _filter == tab.id
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              color: _filter == tab.id
                                  ? Colors.white
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: state.isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  )
                : filtered.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.notifications_off_outlined,
                              size: 40,
                              color: AppColors.textMuted,
                            ),
                            SizedBox(height: 10),
                            Text(
                              'No Notifications',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        color: AppColors.primary,
                        onRefresh: () =>
                            ref.read(notificationsProvider.notifier).fetchAll(),
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: filtered.length,
                          itemBuilder: (_, idx) {
                            final item = filtered[idx];
                            final style = _iconForType(item.notificationType);
                            return Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              color: item.isRead
                                  ? AppColors.card
                                  : const Color(0xFFF0FDF4),
                              child: ListTile(
                                onTap: () => _handleTap(item),
                                leading: CircleAvatar(
                                  backgroundColor: style.bg,
                                  child: Icon(
                                    style.icon,
                                    color: style.color,
                                    size: 20,
                                  ),
                                ),
                                title: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: item.isRead
                                              ? FontWeight.w600
                                              : FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      AppFormatters.timeAgo(item.createdAt),
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                                subtitle: Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    item.message,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  ({IconData icon, Color color, Color bg}) _iconForType(String type) {
    final t = type.toUpperCase();
    if (t.contains('OVERDUE')) {
      return (
        icon: Icons.error_rounded,
        color: AppColors.danger,
        bg: AppColors.dangerBg,
      );
    }
    if (t.contains('DUE') || t.contains('SOON')) {
      return (
        icon: Icons.schedule_rounded,
        color: AppColors.warning,
        bg: AppColors.warningBg,
      );
    }
    if (t.contains('COMPLETED')) {
      return (
        icon: Icons.check_circle_rounded,
        color: AppColors.primary,
        bg: AppColors.primaryLight,
      );
    }
    if (t.contains('STAGE')) {
      return (
        icon: Icons.swap_horiz_rounded,
        color: AppColors.purple,
        bg: AppColors.purpleBg,
      );
    }
    if (t.contains('ASSIGNED')) {
      return (
        icon: Icons.person_add_rounded,
        color: AppColors.secondary,
        bg: AppColors.secondaryLight,
      );
    }
    return (
      icon: Icons.notifications_rounded,
      color: AppColors.secondary,
      bg: AppColors.secondaryLight,
    );
  }
}
