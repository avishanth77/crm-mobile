import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/app_feedback.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/lead_model.dart';
import '../../modals/icp_qualification_sheet.dart';
import '../../modals/lead_edit_sheet.dart';
import '../../modals/reassign_lead_sheet.dart';
import '../../providers/auth_provider.dart';
import '../../providers/call_log_provider.dart';
import '../../providers/core_providers.dart';
import '../../widgets/badges.dart';
import '../../widgets/notification_bell.dart';

class LeadDetailScreen extends ConsumerStatefulWidget {
  final int leadId;

  const LeadDetailScreen({super.key, required this.leadId});

  @override
  ConsumerState<LeadDetailScreen> createState() => _LeadDetailScreenState();
}

class _LeadDetailScreenState extends ConsumerState<LeadDetailScreen> {
  final _commentCtrl = TextEditingController();
  Lead? _lead;
  List<LeadStage> _stages = const [];
  List<LeadSource> _sources = const [];
  List<InternalComment> _comments = const [];
  List<LeadStageTask> _tasks = const [];
  bool _isLoading = true;
  String? _fetchError;
  bool _isAddingComment = false;
  bool _isUpdatingStage = false;
  int? _togglingTaskId;

  @override
  void initState() {
    super.initState();
    _fetchLeadData();
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchLeadData() async {
    setState(() => _fetchError = null);
    final repo = ref.read(leadRepositoryProvider);
    try {
      final lead = await repo.getLeadById(widget.leadId);
      final results = await Future.wait([
        repo.getStages().catchError((_) => <LeadStage>[]),
        repo.getSources().catchError((_) => <LeadSource>[]),
        repo.getComments(widget.leadId).catchError((_) => <InternalComment>[]),
        repo.getStageTasks(widget.leadId).catchError(
              (_) => const StageTasksResponse(
                summary: StageTaskSummary(),
                tasks: [],
              ),
            ),
      ]);
      if (!mounted) return;
      setState(() {
        _lead = lead;
        _stages = results[0] as List<LeadStage>;
        _sources = results[1] as List<LeadSource>;
        _comments = results[2] as List<InternalComment>;
        _tasks = (results[3] as StageTasksResponse).tasks;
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
        _fetchError = 'Unable to load lead details.';
        _isLoading = false;
      });
    }
  }

  Future<void> _openWhatsApp(String phone) async {
    final clean = phone.replaceAll(RegExp(r'[^0-9]'), '');
    final uri = Uri.parse('https://wa.me/$clean');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!mounted) return;
      await AppFeedback.showAlert(
        context,
        title: 'WhatsApp Unavailable',
        message: 'Could not launch WhatsApp on this device.',
        type: FeedbackType.warning,
      );
    }
  }

  Future<void> _openEmail(String email) async {
    final uri = Uri(scheme: 'mailto', path: email);
    try {
      final launched = await launchUrl(uri);
      if (!launched && mounted) {
        await AppFeedback.showAlert(
          context,
          title: 'Email Unavailable',
          message: 'No email application is configured on this device.',
          type: FeedbackType.warning,
        );
      }
    } catch (_) {
      if (!mounted) return;
      await AppFeedback.showAlert(
        context,
        title: 'Email Unavailable',
        message: 'Could not open an email application on this device.',
        type: FeedbackType.warning,
      );
    }
  }

  void _openIcpSheet() {
    final lead = _lead;
    if (lead == null) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => IcpQualificationSheet(
        leadId: lead.id,
        leadName: lead.name,
        companyName: lead.companyName,
        onCompleted: (_) => _fetchLeadData(),
      ),
    );
  }

  Future<void> _toggleTask(LeadStageTask task) async {
    final lead = _lead;
    if (lead == null) return;

    if (task.isIcpTask) {
      final confirm = await AppFeedback.showConfirm(
        context,
        title: lead.isIcpCompleted
            ? 'ICP Criteria Verified'
            : 'ICP Questionnaire Required',
        message: lead.isIcpCompleted
            ? 'ICP criteria is already verified. Would you like to review or retake the questionnaire?'
            : 'This task is verified only when the ICP qualification questionnaire is completed. Fill it now?',
        confirmText: lead.isIcpCompleted ? 'Review' : 'Fill Questions',
        type: FeedbackType.info,
      );
      if (confirm) _openIcpSheet();
      return;
    }

    setState(() => _togglingTaskId = task.id);
    try {
      await ref.read(leadRepositoryProvider).toggleStageTask(task.id);
      if (!mounted) return;
      AppFeedback.showToast(
        context,
        task.status == 'COMPLETED' ? 'Task reopened' : 'Task marked complete',
        type: FeedbackType.success,
      );
      _fetchLeadData();
    } on ApiException catch (e) {
      if (!mounted) return;
      await AppFeedback.showAlert(
        context,
        title: 'Task Error',
        message: e.message,
        type: FeedbackType.error,
      );
    } finally {
      if (mounted) setState(() => _togglingTaskId = null);
    }
  }

  Future<void> _advanceToStage(int targetStageId, String targetName) async {
    final lead = _lead;
    if (lead == null) return;

    final pendingMandatory = _tasks
        .where((t) => t.isMandatory && !t.isEffectivelyCompleted(lead.isIcpCompleted))
        .toList();

    if (pendingMandatory.isNotEmpty) {
      final hasPendingIcp = pendingMandatory.any((t) => t.isIcpTask);
      if (hasPendingIcp && !lead.isIcpCompleted) {
        final openIcp = await AppFeedback.showConfirm(
          context,
          title: 'ICP Questionnaire Required',
          message:
              'Moving to "$targetName" requires completing the Ideal Customer Profile (ICP) criteria first.',
          confirmText: 'Fill Questions',
          type: FeedbackType.info,
        );
        if (openIcp) _openIcpSheet();
        return;
      }

      final confirmed = await AppFeedback.showConfirm(
        context,
        title: 'Complete Tasks & Advance?',
        message:
            '${pendingMandatory.length} mandatory task(s) are pending. Mark them completed and move to "$targetName"?',
        confirmText: 'Complete & Move',
      );
      if (!confirmed) return;

      setState(() => _isUpdatingStage = true);
      try {
        await ref.read(leadRepositoryProvider).completeTasksAndAdvanceStage(
              leadId: lead.id,
              targetStageId: targetStageId,
              pendingTaskIds: pendingMandatory.map((t) => t.id).toList(),
            );
        if (!mounted) return;
        AppFeedback.showToast(
          context,
          'Moved to $targetName',
          type: FeedbackType.success,
        );
        _fetchLeadData();
      } on ApiException catch (e) {
        if (!mounted) return;
        await AppFeedback.showAlert(
          context,
          title: 'Stage Update Blocked',
          message: e.message,
          type: FeedbackType.error,
        );
      } finally {
        if (mounted) setState(() => _isUpdatingStage = false);
      }
      return;
    }

    setState(() => _isUpdatingStage = true);
    try {
      await ref
          .read(leadRepositoryProvider)
          .updateLeadStage(lead.id, targetStageId);
      if (!mounted) return;
      AppFeedback.showToast(
        context,
        'Moved to $targetName',
        type: FeedbackType.success,
      );
      _fetchLeadData();
    } on ApiException catch (e) {
      if (!mounted) return;
      await AppFeedback.showAlert(
        context,
        title: 'Stage Update Blocked',
        message: e.message,
        type: FeedbackType.error,
      );
    } finally {
      if (mounted) setState(() => _isUpdatingStage = false);
    }
  }

  Future<void> _addComment() async {
    final text = _commentCtrl.text.trim();
    if (text.isEmpty) return;
    setState(() => _isAddingComment = true);
    try {
      await ref.read(leadRepositoryProvider).addComment(widget.leadId, text);
      _commentCtrl.clear();
      if (!mounted) return;
      AppFeedback.showToast(context, 'Note saved', type: FeedbackType.success);
      _fetchLeadData();
    } on ApiException catch (e) {
      if (!mounted) return;
      await AppFeedback.showAlert(
        context,
        title: 'Note Error',
        message: e.message,
        type: FeedbackType.error,
      );
    } finally {
      if (mounted) setState(() => _isAddingComment = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final isAdmin = user?.isAdmin == true;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lead Profile'),
        actions: const [
          NotificationBell(),
          SizedBox(width: 4),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : _lead == null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          size: 48,
                          color: AppColors.danger,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Failed to Load Lead',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _fetchError ?? 'Lead details are currently unavailable.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () {
                            setState(() => _isLoading = true);
                            _fetchLeadData();
                          },
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _fetchLeadData,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
                children: [
                  _buildSummaryCard(_lead!, isAdmin),
                  const SizedBox(height: 14),
                  _buildStageStepper(_lead!),
                  const SizedBox(height: 14),
                  _buildChecklistCard(_lead!),
                  const SizedBox(height: 14),
                  _buildIcpCard(_lead!),
                  const SizedBox(height: 14),
                  _buildFullProfileCard(_lead!),
                  const SizedBox(height: 14),
                  _buildCommentsCard(),
                ],
              ),
            ),
    );
  }

  Widget _buildSummaryCard(Lead lead, bool isAdmin) {
    final initial = lead.name.isNotEmpty ? lead.name[0].toUpperCase() : 'L';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: AppColors.primaryLight,
                  child: Text(
                    initial,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lead.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (lead.companyName != null &&
                          lead.companyName!.isNotEmpty)
                        Text(
                          lead.companyName!,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          StageBadge(
                            stageName: lead.resolvedStageName,
                            stageColor: lead.resolvedStageColor,
                          ),
                          PriorityBadge(priority: lead.priority),
                          IcpStatusBadge(status: lead.icpStatus),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                _ActionPill(
                  icon: Icons.call_rounded,
                  label: 'Call',
                  color: AppColors.primary,
                  onTap: () => ref.read(callLogServiceProvider).startCall(
                        context,
                        callData: ActiveCallData(
                          leadId: lead.id,
                          leadName: lead.name,
                          companyName: lead.companyName,
                          phone: lead.phone,
                        ),
                      ),
                ),
                const SizedBox(width: 6),
                _ActionPill(
                  icon: Icons.chat_rounded,
                  label: 'WhatsApp',
                  color: const Color(0xFF16A34A),
                  onTap: lead.phone.isNotEmpty
                      ? () => _openWhatsApp(lead.phone)
                      : null,
                ),
                const SizedBox(width: 6),
                _ActionPill(
                  icon: Icons.mail_rounded,
                  label: 'Email',
                  color: AppColors.secondary,
                  onTap: lead.email?.isNotEmpty == true
                      ? () => _openEmail(lead.email!)
                      : null,
                ),
                const SizedBox(width: 6),
                _ActionPill(
                  icon: Icons.edit_rounded,
                  label: 'Edit',
                  color: AppColors.textPrimary,
                  onTap: () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) => LeadEditSheet(
                      lead: lead,
                      stages: _stages,
                      sources: _sources,
                      onUpdated: (_) => _fetchLeadData(),
                    ),
                  ),
                ),
              ],
            ),
            if (isAdmin) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.purpleBg.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFDDD6FE)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.verified_user_rounded,
                      size: 16,
                      color: AppColors.purple,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Owner: ${lead.assignedToDetails?.displayName ?? 'Unassigned'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => showModalBottomSheet<void>(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (_) => ReassignLeadSheet(
                          leadId: lead.id,
                          leadName: lead.name,
                          currentAssignee: lead.assignedToDetails,
                          onReassigned: (_) => _fetchLeadData(),
                        ),
                      ),
                      icon: const Icon(Icons.swap_horiz_rounded, size: 15),
                      label: const Text(
                        'Reassign',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStageStepper(Lead lead) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Stage Progression',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            const Text(
              'Tap any stage to advance lead',
              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 46,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _stages.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, idx) {
                  final stg = _stages[idx];
                  final isCurrent = stg.id == lead.stageId;
                  final color = AppColors.fromHex(stg.color);
                  return InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: (_isUpdatingStage || isCurrent)
                        ? null
                        : () => _advanceToStage(stg.id, stg.name),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: isCurrent ? color : AppColors.background,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isCurrent ? color : AppColors.border,
                        ),
                      ),
                      child: Row(
                        children: [
                          Text(
                            stg.name,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: isCurrent
                                  ? Colors.white
                                  : AppColors.textPrimary,
                            ),
                          ),
                          if (stg.winProbability > 0) ...[
                            const SizedBox(width: 6),
                            Text(
                              '${stg.winProbability}%',
                              style: TextStyle(
                                fontSize: 11,
                                color: isCurrent
                                    ? Colors.white70
                                    : AppColors.textMuted,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChecklistCard(Lead lead) {
    final completed =
        _tasks.where((t) => t.isEffectivelyCompleted(lead.isIcpCompleted)).length;
    final total = _tasks.length;
    final percent = total > 0 ? (completed / total) : 1.0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Stage Checklist',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      total > 0
                          ? '$completed of $total completed (${(percent * 100).round()}%)'
                          : 'No tasks configured for ${lead.resolvedStageName}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (total > 0) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: percent,
                  minHeight: 6,
                  backgroundColor: AppColors.divider,
                  valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                ),
              ),
              const SizedBox(height: 10),
              ..._tasks.map((t) {
                final done = t.isEffectivelyCompleted(lead.isIcpCompleted);
                final toggling = _togglingTaskId == t.id;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  onTap: toggling ? null : () => _toggleTask(t),
                  leading: toggling
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          done
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          color: done ? AppColors.primary : AppColors.textMuted,
                        ),
                  title: Text(
                    t.title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      decoration: done ? TextDecoration.lineThrough : null,
                      color: done ? AppColors.textMuted : AppColors.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    t.isMandatory ? 'Required' : 'Optional',
                    style: TextStyle(
                      fontSize: 11,
                      color: t.isMandatory
                          ? AppColors.warning
                          : AppColors.textMuted,
                    ),
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildIcpCard(Lead lead) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Text(
                    'Ideal Customer Profile (ICP)',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                IcpStatusBadge(status: lead.icpStatus, compact: false),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Evaluate fleet size, industry fit & qualification score',
              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _openIcpSheet,
                icon: const Icon(Icons.assignment_turned_in_outlined, size: 18),
                label: Text(
                  lead.isIcpCompleted
                      ? 'Retake ICP Questionnaire'
                      : 'Fill ICP Questionnaire',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFullProfileCard(Lead lead) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Full Lead Profile',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            _infoRow('Phone', lead.phone),
            _infoRow('Email', lead.email ?? 'Not provided'),
            _infoRow('Company', lead.companyName ?? 'Not provided'),
            _infoRow('Industry', lead.industry ?? 'Not provided'),
            _infoRow(
              'Deal Value',
              AppFormatters.currency(lead.expectedValue),
            ),
            if (lead.buyingIntent != null)
              _infoRow('Buying Intent', lead.buyingIntent!),
            if (lead.customerRequirements != null &&
                lead.customerRequirements!.isNotEmpty)
              _infoRow('Requirements', lead.customerRequirements!),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCommentsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Internal Notes (${_comments.length})',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _commentCtrl,
                    decoration: const InputDecoration(
                      hintText: 'Add an internal note...',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _isAddingComment ? null : _addComment,
                  child: _isAddingComment
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Post'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ..._comments.map(
              (c) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            c.author.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          AppFormatters.timeAgo(c.createdAt),
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      c.content,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  const _ActionPill({
    required this.icon,
    required this.label,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Opacity(
          opacity: onTap == null ? 0.45 : 1,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              children: [
                Icon(icon, size: 17, color: Colors.white),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
