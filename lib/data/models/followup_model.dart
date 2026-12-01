class Followup {
  final int id;
  final String? title;
  final int? leadId;
  final String leadName;
  final String? leadCompany;
  final String? leadPhone;
  final String? scheduledDate;
  final String? followUpAt;
  final String priority;
  final String status;
  final String followupType;
  final String? purpose;
  final String? notes;
  final String? outcome;
  final bool isOverdue;
  final String createdAt;

  const Followup({
    required this.id,
    this.title,
    this.leadId,
    required this.leadName,
    this.leadCompany,
    this.leadPhone,
    this.scheduledDate,
    this.followUpAt,
    this.priority = 'MEDIUM',
    this.status = 'PENDING',
    this.followupType = 'CALL',
    this.purpose,
    this.notes,
    this.outcome,
    this.isOverdue = false,
    required this.createdAt,
  });

  String? get effectiveDateString => followUpAt ?? scheduledDate;

  DateTime? get effectiveDate =>
      effectiveDateString != null ? DateTime.tryParse(effectiveDateString!)?.toLocal() : null;

  factory Followup.fromJson(Map<String, dynamic> json) {
    final leadDetail = json['lead_detail'];
    final rawLead = json['lead'];

    int? parsedLeadId;
    String? detailName;
    String? detailCompany;
    String? detailPhone;

    if (leadDetail is Map<String, dynamic>) {
      parsedLeadId = (leadDetail['id'] as num?)?.toInt();
      detailName = leadDetail['name']?.toString();
      detailCompany = leadDetail['company_name']?.toString();
      detailPhone = leadDetail['phone']?.toString();
    }
    if (rawLead is Map<String, dynamic>) {
      parsedLeadId ??= (rawLead['id'] as num?)?.toInt();
      detailName ??= rawLead['name']?.toString();
      detailCompany ??= rawLead['company_name']?.toString();
      detailPhone ??= rawLead['phone']?.toString();
    } else if (rawLead is num) {
      parsedLeadId ??= rawLead.toInt();
    }

    return Followup(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: json['title']?.toString(),
      leadId: parsedLeadId,
      leadName: (json['lead_name'] ?? detailName ?? 'Lead').toString(),
      leadCompany: json['lead_company']?.toString() ?? detailCompany,
      leadPhone: json['lead_phone']?.toString() ?? detailPhone,
      scheduledDate: json['scheduled_date']?.toString(),
      followUpAt: json['follow_up_at']?.toString(),
      priority: (json['priority'] ?? 'MEDIUM').toString().toUpperCase(),
      status: (json['status'] ?? 'PENDING').toString().toUpperCase(),
      followupType: (json['followup_type'] ?? 'CALL').toString().toUpperCase(),
      purpose: json['purpose']?.toString(),
      notes: json['notes']?.toString(),
      outcome: json['outcome']?.toString(),
      isOverdue: json['is_overdue'] == true,
      createdAt: (json['created_at'] ?? '').toString(),
    );
  }
}
