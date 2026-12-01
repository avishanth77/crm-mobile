import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/utils/app_feedback.dart';
import '../../data/repositories/followup_repository.dart';
import '../../data/repositories/lead_repository.dart';
import '../modals/post_call_outcome_sheet.dart';
import 'core_providers.dart';

class ActiveCallData {
  final int leadId;
  final String leadName;
  final String? companyName;
  final String phone;
  final int? followupId;

  const ActiveCallData({
    required this.leadId,
    required this.leadName,
    this.companyName,
    required this.phone,
    this.followupId,
  });
}

/// Increments whenever a call outcome is saved so Today/Agenda screens can refresh.
final callRefreshTickProvider = StateProvider<int>((ref) => 0);

class CallLogService {
  CallLogService({
    required LeadRepository leadRepo,
    required FollowupRepository followupRepo,
    required Ref ref,
  })  : _leadRepo = leadRepo,
        _followupRepo = followupRepo,
        _ref = ref;

  final LeadRepository _leadRepo;
  final FollowupRepository _followupRepo;
  final Ref _ref;

  Future<void> startCall(
    BuildContext context, {
    required ActiveCallData callData,
  }) async {
    final cleanPhone = callData.phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (cleanPhone.isEmpty) {
      await AppFeedback.showAlert(
        context,
        title: 'No Phone Number',
        message: 'This lead does not have a valid phone number to dial.',
        type: FeedbackType.warning,
      );
      return;
    }

    final uri = Uri(scheme: 'tel', path: cleanPhone);
    try {
      final launched = await launchUrl(uri);
      if (!context.mounted) return;
      if (!launched) {
        await AppFeedback.showAlert(
          context,
          title: 'Phone Dialer Unavailable',
          message: 'Cannot place calls to $cleanPhone from this device.',
          type: FeedbackType.warning,
        );
        return;
      }

      // Present Post-Call Outcome Bottom Sheet
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => PostCallOutcomeSheet(
          callData: callData,
          onSubmit: (outcomeId, notes, nextFollowupDate) => submitOutcome(
            callData: callData,
            outcomeId: outcomeId,
            notes: notes,
            nextFollowupDate: nextFollowupDate,
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      await AppFeedback.showAlert(
        context,
        title: 'Dialing Error',
        message: e.toString(),
        type: FeedbackType.error,
      );
    }
  }

  Future<void> submitOutcome({
    required ActiveCallData callData,
    required String outcomeId,
    required String notes,
    DateTime? nextFollowupDate,
  }) async {
    final trimmedNotes = notes.trim();
    final noteContent =
        '[Call Logged: $outcomeId] ${trimmedNotes.isEmpty ? 'No additional notes' : trimmedNotes}';

    // 1. Add note/activity to lead
    await _leadRepo.addNote(callData.leadId, noteContent, noteType: 'CALL');

    // 2. If initiated from a follow-up, mark it completed
    if (callData.followupId != null) {
      await _followupRepo.completeFollowUp(
        callData.followupId!,
        outcome: noteContent,
        outcomeNotes: noteContent,
      );
    }

    // 3. Schedule next follow-up if requested
    if (nextFollowupDate != null) {
      await _followupRepo.createFollowUp(
        leadId: callData.leadId,
        followUpAt: nextFollowupDate.toUtc().toIso8601String(),
        followupType: 'CALL',
        priority: outcomeId == 'INTERESTED' ? 'HIGH' : 'MEDIUM',
        purpose: 'Phone Call',
        notes:
            'Follow-up after call ($outcomeId): ${trimmedNotes.isEmpty ? 'Routine touchpoint' : trimmedNotes}',
      );
    }

    _ref.read(callRefreshTickProvider.notifier).state++;
  }
}

final callLogServiceProvider = Provider<CallLogService>((ref) {
  return CallLogService(
    leadRepo: ref.watch(leadRepositoryProvider),
    followupRepo: ref.watch(followupRepositoryProvider),
    ref: ref,
  );
});
