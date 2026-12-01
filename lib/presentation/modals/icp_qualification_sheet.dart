import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/network/api_exception.dart';
import '../../core/utils/app_feedback.dart';
import '../../data/models/icp_model.dart';
import '../providers/core_providers.dart';
import '../widgets/badges.dart';

class IcpQualificationSheet extends ConsumerStatefulWidget {
  final int leadId;
  final String leadName;
  final String? companyName;
  final void Function(ICPQualificationResult result)? onCompleted;

  const IcpQualificationSheet({
    super.key,
    required this.leadId,
    required this.leadName,
    this.companyName,
    this.onCompleted,
  });

  @override
  ConsumerState<IcpQualificationSheet> createState() =>
      _IcpQualificationSheetState();
}

class _IcpQualificationSheetState extends ConsumerState<IcpQualificationSheet> {
  List<ICPQuestion> _questions = const [];
  final Map<int, dynamic> _answers = {};
  bool _isLoading = true;
  bool _isSubmitting = false;
  ICPQualificationResult? _result;

  @override
  void initState() {
    super.initState();
    _loadQuestions();
  }

  Future<void> _loadQuestions() async {
    try {
      final data = await ref.read(icpRepositoryProvider).getLeadIcp(widget.leadId);
      if (!mounted) return;
      setState(() {
        _questions = data.questions;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      await AppFeedback.showAlert(
        context,
        title: 'Error Loading ICP',
        message: e.message,
        type: FeedbackType.error,
      );
    }
  }

  bool _isBlank(dynamic val) {
    if (val == null) return true;
    if (val is List) return val.isEmpty;
    if (val is String) return val.trim().isEmpty;
    return false;
  }

  Future<void> _submit() async {
    final missing =
        _questions.where((q) => q.isRequired && _isBlank(_answers[q.id])).toList();
    if (missing.isNotEmpty) {
      await AppFeedback.showAlert(
        context,
        title: 'Required Questions Missing',
        message:
            'Please answer all mandatory questions before submitting (${missing.length} unanswered).',
        type: FeedbackType.warning,
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final payload = _questions
          .where((q) => !_isBlank(_answers[q.id]))
          .map((q) {
            final val = _answers[q.id];
            if (q.questionType == 'MULTI_CHOICE') {
              return {
                'question_id': q.id,
                'value': val is List ? val : [val],
              };
            }
            return {
              'question_id': q.id,
              'value': val.toString(),
            };
          })
          .toList();

      final res = await ref.read(icpRepositoryProvider).submitQualification(
            leadId: widget.leadId,
            answers: payload,
          );
      if (!mounted) return;
      setState(() => _result = res);
      AppFeedback.showToast(
        context,
        'ICP Qualification submitted!',
        type: FeedbackType.success,
      );
      widget.onCompleted?.call(res);
    } on ApiException catch (e) {
      if (!mounted) return;
      await AppFeedback.showAlert(
        context,
        title: 'Submission Error',
        message: e.message,
        type: FeedbackType.error,
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final answeredCount =
        _questions.where((q) => !_isBlank(_answers[q.id])).length;
    final total = _questions.length;
    final percent = total > 0 ? (answeredCount / total) : 0.0;

    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      decoration: const BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 12, 12),
            child: Row(
              children: [
                const Icon(
                  Icons.verified_user_rounded,
                  color: AppColors.primary,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'ICP Qualification',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        '${widget.leadName}${widget.companyName != null ? ' • ${widget.companyName}' : ''}',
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
                IconButton(
                  onPressed: _isSubmitting ? null : () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          if (_result == null && total > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '$answeredCount of $total answered',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${(percent * 100).round()}%',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: percent,
                      minHeight: 6,
                      backgroundColor: AppColors.divider,
                      valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                    ),
                  ),
                ],
              ),
            ),
          const Divider(),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  )
                : _result != null
                    ? _buildResultView(_result!)
                    : ListView.builder(
                        padding: const EdgeInsets.all(20),
                        itemCount: _questions.length,
                        itemBuilder: (_, idx) =>
                            _buildQuestionCard(_questions[idx], idx + 1),
                      ),
          ),
          if (_result == null && !_isLoading) ...[
            const Divider(),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submit,
                  child: Text(
                    _isSubmitting ? 'Scoring...' : 'Submit ICP Qualification',
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildResultView(ICPQualificationResult res) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Icon(
            res.isQualified
                ? Icons.workspace_premium_rounded
                : Icons.analytics_rounded,
            size: 56,
            color: res.isQualified ? AppColors.primary : AppColors.warning,
          ),
          const SizedBox(height: 12),
          Text(
            res.isQualified
                ? 'Lead Qualified as Ideal Customer!'
                : 'Qualification Scored',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '${res.totalScore} / ${res.maxScore} (${res.percentage}%)',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          IcpStatusBadge(status: res.icpStatus, compact: false),
          if (res.stageAdvanced && res.newStage != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.rocket_launch_rounded,
                    color: AppColors.primaryDark,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      "Lead automatically progressed to '${res.newStage}' stage!",
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Done'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionCard(ICPQuestion q, int index) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$index. ${q.questionText}${q.isRequired ? ' *' : ''}',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            if (q.helpText != null && q.helpText!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                q.helpText!,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
            ],
            const SizedBox(height: 10),
            if (q.questionType == 'NUMBER' || q.questionType == 'TEXT')
              TextField(
                keyboardType: q.questionType == 'NUMBER'
                    ? TextInputType.number
                    : TextInputType.text,
                onChanged: (val) => setState(() => _answers[q.id] = val),
                decoration: InputDecoration(
                  hintText: q.questionType == 'NUMBER'
                      ? 'Enter a number...'
                      : 'Enter your answer...',
                ),
              )
            else
              ...q.options.map((opt) {
                final isMulti = q.questionType == 'MULTI_CHOICE';
                final current = _answers[q.id];
                final isSelected = isMulti
                    ? (current is List && current.contains(opt.id))
                    : current == opt.id;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () {
                      setState(() {
                        if (isMulti) {
                          final list = current is List<int>
                              ? List<int>.from(current)
                              : <int>[];
                          if (list.contains(opt.id)) {
                            list.remove(opt.id);
                          } else {
                            list.add(opt.id);
                          }
                          _answers[q.id] = list;
                        } else {
                          _answers[q.id] = opt.id;
                        }
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primaryLight.withValues(alpha: 0.45)
                            : AppColors.background,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.border,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isMulti
                                ? (isSelected
                                    ? Icons.check_box_rounded
                                    : Icons.check_box_outline_blank_rounded)
                                : (isSelected
                                    ? Icons.radio_button_checked_rounded
                                    : Icons.radio_button_off_rounded),
                            size: 18,
                            color: isSelected
                                ? AppColors.primaryDark
                                : AppColors.textMuted,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              opt.optionText,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
