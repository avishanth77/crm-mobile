import 'user_model.dart';

class LeadStage {
  final int id;
  final String name;
  final String slug;
  final String? description;
  final String color;
  final int displayOrder;
  final bool isActive;
  final bool requireManagerApproval;
  final int winProbability;

  const LeadStage({
    required this.id,
    required this.name,
    required this.slug,
    this.description,
    this.color = '#10B981',
    this.displayOrder = 0,
    this.isActive = true,
    this.requireManagerApproval = false,
    this.winProbability = 0,
  });

  factory LeadStage.fromJson(Map<String, dynamic> json) {
    return LeadStage(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      description: json['description']?.toString(),
      color: (json['color'] ?? '#10B981').toString(),
      displayOrder: (json['display_order'] as num?)?.toInt() ?? 0,
      isActive: json['is_active'] ?? true,
      requireManagerApproval: json['require_manager_approval'] == true,
      winProbability: (json['win_probability'] as num?)?.toInt() ?? 0,
    );
  }
}

class LeadSource {
  final int id;
  final String name;
  final String? description;

  const LeadSource({
    required this.id,
    required this.name,
    this.description,
  });

  factory LeadSource.fromJson(Map<String, dynamic> json) {
    return LeadSource(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] ?? '').toString(),
      description: json['description']?.toString(),
    );
  }
}

class LeadStageTask {
  final int id;
  final int? lead;
  final int? stage;
  final String title;
  final String? description;
  final String? purpose;
  final String priority;
  final String status;
  final bool isMandatory;
  final int order;
  final String? dueDate;
  final String? completedAt;
  final String? outcomeNotes;
  final bool isOverdue;

  const LeadStageTask({
    required this.id,
    this.lead,
    this.stage,
    required this.title,
    this.description,
    this.purpose,
    this.priority = 'MEDIUM',
    this.status = 'PENDING',
    this.isMandatory = false,
    this.order = 0,
    this.dueDate,
    this.completedAt,
    this.outcomeNotes,
    this.isOverdue = false,
  });

  bool get isIcpTask {
    final t = title.toLowerCase();
    final p = (purpose ?? '').toLowerCase();
    return t.contains('icp') ||
        t.contains('ideal customer profile') ||
        p.contains('icp');
  }

  bool isEffectivelyCompleted(bool isIcpCompleted) {
    if (isIcpTask) return isIcpCompleted;
    return status == 'COMPLETED';
  }

  factory LeadStageTask.fromJson(Map<String, dynamic> json) {
    return LeadStageTask(
      id: (json['id'] as num?)?.toInt() ?? 0,
      lead: (json['lead'] as num?)?.toInt(),
      stage: (json['stage'] as num?)?.toInt() ??
          (json['stage_id'] as num?)?.toInt(),
      title: (json['title'] ?? '').toString(),
      description: json['description']?.toString(),
      purpose: json['purpose']?.toString(),
      priority: (json['priority'] ?? 'MEDIUM').toString(),
      status: (json['status'] ?? 'PENDING').toString(),
      isMandatory: json['is_mandatory'] == true,
      order: (json['order'] as num?)?.toInt() ?? 0,
      dueDate: json['due_date']?.toString(),
      completedAt: json['completed_at']?.toString(),
      outcomeNotes: json['outcome_notes']?.toString(),
      isOverdue: json['is_overdue'] == true,
    );
  }
}

class StageTaskSummary {
  final int total;
  final int completed;
  final int mandatoryTotal;
  final int mandatoryCompleted;
  final int mandatoryPending;
  final int percent;
  final bool canProgress;

  const StageTaskSummary({
    this.total = 0,
    this.completed = 0,
    this.mandatoryTotal = 0,
    this.mandatoryCompleted = 0,
    this.mandatoryPending = 0,
    this.percent = 100,
    this.canProgress = true,
  });

  factory StageTaskSummary.fromJson(Map<String, dynamic> json) {
    return StageTaskSummary(
      total: (json['total'] as num?)?.toInt() ?? 0,
      completed: (json['completed'] as num?)?.toInt() ?? 0,
      mandatoryTotal: (json['mandatory_total'] as num?)?.toInt() ?? 0,
      mandatoryCompleted: (json['mandatory_completed'] as num?)?.toInt() ?? 0,
      mandatoryPending: (json['mandatory_pending'] as num?)?.toInt() ?? 0,
      percent: (json['percent'] as num?)?.toInt() ?? 100,
      canProgress: json['can_progress'] ?? true,
    );
  }
}

class StageTasksResponse {
  final StageTaskSummary summary;
  final List<LeadStageTask> tasks;

  const StageTasksResponse({
    required this.summary,
    required this.tasks,
  });

  factory StageTasksResponse.fromJson(Map<String, dynamic> json) {
    final rawTasks = json['tasks'] as List? ?? const [];
    return StageTasksResponse(
      summary: json['summary'] is Map<String, dynamic>
          ? StageTaskSummary.fromJson(json['summary'] as Map<String, dynamic>)
          : const StageTaskSummary(),
      tasks: rawTasks
          .whereType<Map<String, dynamic>>()
          .map(LeadStageTask.fromJson)
          .toList(),
    );
  }
}

class InternalComment {
  final int id;
  final int lead;
  final AppUser author;
  final String content;
  final String createdAt;

  const InternalComment({
    required this.id,
    required this.lead,
    required this.author,
    required this.content,
    required this.createdAt,
  });

  factory InternalComment.fromJson(Map<String, dynamic> json) {
    return InternalComment(
      id: (json['id'] as num?)?.toInt() ?? 0,
      lead: (json['lead'] as num?)?.toInt() ?? 0,
      author: json['author'] is Map<String, dynamic>
          ? AppUser.fromJson(json['author'] as Map<String, dynamic>)
          : const AppUser(
              id: 0,
              email: 'Team',
              firstName: 'Team',
              lastName: '',
              role: 'EXECUTIVE',
            ),
      content: (json['content'] ?? '').toString(),
      createdAt: (json['created_at'] ?? '').toString(),
    );
  }
}

class Lead {
  final int id;
  final String name;
  final String? firstName;
  final String? lastName;
  final String phone;
  final String? mobilePhone;
  final String? email;
  final String? jobTitle;
  final String? department;
  final String? linkedinUrl;
  final String? buyingRole;

  final String? companyName;
  final String? website;
  final String? industry;
  final String? companySize;
  final double? annualRevenue;
  final String? country;
  final String? state;
  final String? city;
  final String? address;

  final String? buyingIntent;
  final double? estimatedBudget;
  final String? customerRequirements;
  final String? purchasingTimeline;
  final String? decisionMaker;
  final String? competitorInfo;
  final String? qualificationNotes;

  final String? leadType;
  final int? sourceId;
  final LeadSource? sourceDetails;
  final int? stageId;
  final String? stageName;
  final String? stageSlug;
  final String? stageColor;
  final LeadStage? stageDetails;
  final String priority;
  final AppUser? assignedToDetails;
  final double expectedValue;
  final String? expectedCloseDate;
  final String? lostReason;
  final String createdAt;
  final String? icpStatus;

  const Lead({
    required this.id,
    required this.name,
    this.firstName,
    this.lastName,
    required this.phone,
    this.mobilePhone,
    this.email,
    this.jobTitle,
    this.department,
    this.linkedinUrl,
    this.buyingRole,
    this.companyName,
    this.website,
    this.industry,
    this.companySize,
    this.annualRevenue,
    this.country,
    this.state,
    this.city,
    this.address,
    this.buyingIntent,
    this.estimatedBudget,
    this.customerRequirements,
    this.purchasingTimeline,
    this.decisionMaker,
    this.competitorInfo,
    this.qualificationNotes,
    this.leadType,
    this.sourceId,
    this.sourceDetails,
    this.stageId,
    this.stageName,
    this.stageSlug,
    this.stageColor,
    this.stageDetails,
    this.priority = 'MEDIUM',
    this.assignedToDetails,
    this.expectedValue = 0,
    this.expectedCloseDate,
    this.lostReason,
    required this.createdAt,
    this.icpStatus,
  });

  bool get isIcpCompleted => icpStatus != null && icpStatus != 'NOT_TESTED';

  String get resolvedStageName =>
      stageName ?? stageDetails?.name ?? 'New';

  String get resolvedStageSlug =>
      stageSlug ?? stageDetails?.slug ?? resolvedStageName.toUpperCase();

  String? get resolvedStageColor => stageColor ?? stageDetails?.color;

  factory Lead.fromJson(Map<String, dynamic> json) {
    final rawStage = json['stage'];
    final rawStageDetails =
        json['stage_details'] ?? json['stage_detail'];

    LeadStage? parsedStage;
    if (rawStageDetails is Map<String, dynamic>) {
      parsedStage = LeadStage.fromJson(rawStageDetails);
    } else if (rawStage is Map<String, dynamic>) {
      parsedStage = LeadStage.fromJson(rawStage);
    }

    final int? resolvedStageId = parsedStage?.id ??
        (rawStage is num ? rawStage.toInt() : null);

    final rawSource = json['source'];
    final rawSourceDetails = json['source_details'];
    LeadSource? parsedSource;
    if (rawSourceDetails is Map<String, dynamic>) {
      parsedSource = LeadSource.fromJson(rawSourceDetails);
    } else if (rawSource is Map<String, dynamic>) {
      parsedSource = LeadSource.fromJson(rawSource);
    }

    final rawAssigned = json['assigned_to_details'] ??
        (json['assigned_to'] is Map<String, dynamic> ? json['assigned_to'] : null);

    return Lead(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] ?? '').toString(),
      firstName: json['first_name']?.toString(),
      lastName: json['last_name']?.toString(),
      phone: (json['phone'] ?? '').toString(),
      mobilePhone: json['mobile_phone']?.toString(),
      email: json['email']?.toString(),
      jobTitle: json['job_title']?.toString(),
      department: json['department']?.toString(),
      linkedinUrl: json['linkedin_url']?.toString(),
      buyingRole: json['buying_role']?.toString(),
      companyName: json['company_name']?.toString(),
      website: json['website']?.toString(),
      industry: json['industry']?.toString(),
      companySize: json['company_size']?.toString(),
      annualRevenue: _toDouble(json['annual_revenue']),
      country: json['country']?.toString(),
      state: json['state']?.toString(),
      city: json['city']?.toString(),
      address: json['address']?.toString(),
      buyingIntent: json['buying_intent']?.toString(),
      estimatedBudget: _toDouble(json['estimated_budget']),
      customerRequirements: json['customer_requirements']?.toString(),
      purchasingTimeline: json['purchasing_timeline']?.toString(),
      decisionMaker: json['decision_maker']?.toString(),
      competitorInfo: json['competitor_info']?.toString(),
      qualificationNotes: json['qualification_notes']?.toString(),
      leadType: json['lead_type']?.toString(),
      sourceId: parsedSource?.id ?? (rawSource is num ? rawSource.toInt() : null),
      sourceDetails: parsedSource,
      stageId: resolvedStageId,
      stageName: json['stage_name']?.toString() ?? parsedStage?.name,
      stageSlug: parsedStage?.slug ?? json['status']?.toString(),
      stageColor: parsedStage?.color,
      stageDetails: parsedStage,
      priority: (json['priority'] ?? 'MEDIUM').toString().toUpperCase(),
      assignedToDetails: rawAssigned is Map<String, dynamic>
          ? AppUser.fromJson(rawAssigned)
          : null,
      expectedValue: _toDouble(json['expected_value']) ?? 0,
      expectedCloseDate: json['expected_close_date']?.toString(),
      lostReason: json['lost_reason']?.toString(),
      createdAt: (json['created_at'] ?? '').toString(),
      icpStatus: json['icp_status']?.toString(),
    );
  }

  static double? _toDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }
}
