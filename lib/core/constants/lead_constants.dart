import 'package:flutter/material.dart';
import 'app_colors.dart';

class BadgeStyle {
  final String label;
  final Color color;
  final Color background;
  final Color border;
  final IconData icon;

  const BadgeStyle({
    required this.label,
    required this.color,
    required this.background,
    this.border = Colors.transparent,
    this.icon = Icons.circle,
  });
}

class SelectOption {
  final String value;
  final String label;

  const SelectOption(this.value, this.label);
}

class CallOutcomeOption {
  final String id;
  final String label;
  final IconData icon;
  final Color color;

  const CallOutcomeOption({
    required this.id,
    required this.label,
    required this.icon,
    required this.color,
  });
}

class LeadConstants {
  LeadConstants._();

  static const Map<String, BadgeStyle> stageStyles = {
    'NEW': BadgeStyle(
      label: 'New',
      color: Color(0xFF0284C7),
      background: Color(0xFFE0F2FE),
    ),
    'CONTACTED': BadgeStyle(
      label: 'Contacted',
      color: Color(0xFF2563EB),
      background: Color(0xFFDBEAFE),
    ),
    'DEMO_SCHEDULED': BadgeStyle(
      label: 'Demo Scheduled',
      color: Color(0xFF7C3AED),
      background: Color(0xFFEDE9FE),
    ),
    'NEGOTIATION': BadgeStyle(
      label: 'Negotiation',
      color: Color(0xFFD97706),
      background: Color(0xFFFEF3C7),
    ),
    'QUALIFIED': BadgeStyle(
      label: 'Qualified',
      color: Color(0xFF059669),
      background: Color(0xFFD1FAE5),
    ),
    'WON': BadgeStyle(
      label: 'Won',
      color: Color(0xFF0D9488),
      background: Color(0xFFCCFBF1),
    ),
    'LOST': BadgeStyle(
      label: 'Lost',
      color: Color(0xFFE11D48),
      background: Color(0xFFFFE4E6),
    ),
  };

  static const Map<String, BadgeStyle> priorityStyles = {
    'LOW': BadgeStyle(
      label: 'Low',
      color: Color(0xFF64748B),
      background: Color(0xFFF1F5F9),
    ),
    'MEDIUM': BadgeStyle(
      label: 'Medium',
      color: Color(0xFF0284C7),
      background: Color(0xFFE0F2FE),
    ),
    'HIGH': BadgeStyle(
      label: 'High',
      color: Color(0xFFEA580C),
      background: Color(0xFFFFEDD5),
    ),
    'URGENT': BadgeStyle(
      label: 'Urgent',
      color: Color(0xFFDC2626),
      background: Color(0xFFFEE2E2),
    ),
  };

  static const Map<String, BadgeStyle> icpStyles = {
    'NOT_TESTED': BadgeStyle(
      label: 'Not Tested',
      color: Color(0xFF64748B),
      background: Color(0xFFF1F5F9),
      border: Color(0xFFCBD5E1),
      icon: Icons.help_outline_rounded,
    ),
    'POOR_FIT': BadgeStyle(
      label: 'Poor Fit',
      color: Color(0xFFDC2626),
      background: Color(0xFFFEE2E2),
      border: Color(0xFFFCA5A5),
      icon: Icons.cancel_rounded,
    ),
    'POTENTIAL_FIT': BadgeStyle(
      label: 'Potential Fit',
      color: Color(0xFFD97706),
      background: Color(0xFFFEF3C7),
      border: Color(0xFFFCD34D),
      icon: Icons.error_outline_rounded,
    ),
    'GOOD_FIT': BadgeStyle(
      label: 'Good Fit',
      color: Color(0xFF0284C7),
      background: Color(0xFFE0F2FE),
      border: Color(0xFF7DD3FC),
      icon: Icons.check_circle_rounded,
    ),
    'STRONG_ICP_FIT': BadgeStyle(
      label: 'Strong ICP Fit',
      color: Color(0xFF059669),
      background: Color(0xFFD1FAE5),
      border: Color(0xFF6EE7B7),
      icon: Icons.verified_user_rounded,
    ),
  };

  static const List<CallOutcomeOption> callOutcomes = [
    CallOutcomeOption(
      id: 'INTERESTED',
      label: 'Call Connected - Interested',
      icon: Icons.thumb_up_alt_rounded,
      color: AppColors.primary,
    ),
    CallOutcomeOption(
      id: 'FOLLOWUP_REQUIRED',
      label: 'Follow-up Required',
      icon: Icons.schedule_rounded,
      color: AppColors.secondary,
    ),
    CallOutcomeOption(
      id: 'MEETING_SCHEDULED',
      label: 'Meeting / Demo Scheduled',
      icon: Icons.calendar_today_rounded,
      color: AppColors.purple,
    ),
    CallOutcomeOption(
      id: 'VOICEMAIL_NO_ANSWER',
      label: 'Voicemail / No Answer',
      icon: Icons.phone_missed_rounded,
      color: AppColors.warning,
    ),
    CallOutcomeOption(
      id: 'NOT_INTERESTED',
      label: 'Not Interested / Disqualified',
      icon: Icons.cancel_rounded,
      color: AppColors.danger,
    ),
  ];

  static const List<SelectOption> buyingRoleOptions = [
    SelectOption('DECISION_MAKER', 'Decision Maker'),
    SelectOption('INFLUENCER', 'Influencer'),
    SelectOption('BUDGET_HOLDER', 'Budget Holder'),
    SelectOption('CHAMPION', 'Champion'),
    SelectOption('END_USER', 'End User'),
    SelectOption('GATEKEEPER', 'Gatekeeper'),
    SelectOption('OTHER', 'Other'),
  ];

  static const List<SelectOption> companySizeOptions = [
    SelectOption('1-10', '1-10 employees'),
    SelectOption('11-50', '11-50 employees'),
    SelectOption('51-200', '51-200 employees'),
    SelectOption('201-500', '201-500 employees'),
    SelectOption('501-1000', '501-1000 employees'),
    SelectOption('1000+', '1000+ employees'),
  ];

  static const List<SelectOption> buyingIntentOptions = [
    SelectOption('LOW', 'Low Intent'),
    SelectOption('MEDIUM', 'Medium Intent'),
    SelectOption('HIGH', 'High Intent'),
  ];

  static const List<SelectOption> purchasingTimelineOptions = [
    SelectOption('IMMEDIATE', 'Immediate (< 1 month)'),
    SelectOption('1_3_MONTHS', '1 to 3 months'),
    SelectOption('3_6_MONTHS', '3 to 6 months'),
    SelectOption('6_PLUS_MONTHS', '6+ months'),
  ];

  static const List<SelectOption> leadTypeOptions = [
    SelectOption('INBOUND', 'Inbound'),
    SelectOption('OUTBOUND', 'Outbound'),
    SelectOption('REFERRAL', 'Referral'),
    SelectOption('PARTNER', 'Partner'),
    SelectOption('EVENT', 'Event / Trade Show'),
    SelectOption('EXISTING_CUSTOMER', 'Existing Customer'),
    SelectOption('OTHER', 'Other'),
  ];

  static const List<String> priorities = ['LOW', 'MEDIUM', 'HIGH', 'URGENT'];
}
