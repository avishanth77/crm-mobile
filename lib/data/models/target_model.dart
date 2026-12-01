class StaffTarget {
  final String? periodMonth;

  // Daily targets & actuals
  final int dailyCallsTarget;
  final int dailyCallsCompleted;
  final int dailyLeadsTarget;
  final int dailyLeadsAcquired;
  final int dailyClosedTarget;
  final int dailyDealsWon;

  // Monthly targets
  final int monthlyCallsTarget;
  final int monthlyLeadsTarget;
  final double monthlyRevenueTarget;

  const StaffTarget({
    this.periodMonth,
    this.dailyCallsTarget = 10,
    this.dailyCallsCompleted = 0,
    this.dailyLeadsTarget = 3,
    this.dailyLeadsAcquired = 0,
    this.dailyClosedTarget = 1,
    this.dailyDealsWon = 0,
    this.monthlyCallsTarget = 200,
    this.monthlyLeadsTarget = 50,
    this.monthlyRevenueTarget = 0,
  });

  factory StaffTarget.fromJson(Map<String, dynamic> json) {
    final daily = json['daily'] as Map<String, dynamic>? ?? const {};
    final monthly = json['monthly'] as Map<String, dynamic>? ?? const {};

    final dailyCalls = daily['calls'] as Map<String, dynamic>? ?? const {};
    final dailyLeads = daily['leads'] as Map<String, dynamic>? ?? const {};
    final dailyClosed = daily['closed'] as Map<String, dynamic>? ?? const {};

    final monthlyCalls = monthly['calls'] as Map<String, dynamic>? ?? const {};
    final monthlyLeads = monthly['leads'] as Map<String, dynamic>? ?? const {};
    final monthlyRevenue = monthly['revenue'] as Map<String, dynamic>? ?? const {};

    return StaffTarget(
      periodMonth: json['period_month']?.toString(),
      dailyCallsTarget: _intVal(json['daily_calls_target'] ?? dailyCalls['target'], 10),
      dailyCallsCompleted: _intVal(json['daily_calls_completed'] ?? dailyCalls['actual'], 0),
      dailyLeadsTarget: _intVal(json['daily_leads_target'] ?? dailyLeads['target'], 3),
      dailyLeadsAcquired: _intVal(json['daily_leads_acquired'] ?? dailyLeads['actual'], 0),
      dailyClosedTarget: _intVal(json['daily_closed_target'] ?? dailyClosed['target'], 1),
      dailyDealsWon: _intVal(
        json['daily_deals_won'] ?? json['daily_leads_closed'] ?? dailyClosed['actual'],
        0,
      ),
      monthlyCallsTarget: _intVal(json['monthly_calls_target'] ?? monthlyCalls['target'], 200),
      monthlyLeadsTarget: _intVal(json['monthly_leads_target'] ?? monthlyLeads['target'], 50),
      monthlyRevenueTarget: _doubleVal(
        json['monthly_revenue_target'] ?? monthlyRevenue['target'],
        0,
      ),
    );
  }

  static int _intVal(dynamic v, int fallback) {
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? '') ?? fallback;
  }

  static double _doubleVal(dynamic v, double fallback) {
    if (v is num) return v.toDouble();
    return double.tryParse(v?.toString() ?? '') ?? fallback;
  }
}
