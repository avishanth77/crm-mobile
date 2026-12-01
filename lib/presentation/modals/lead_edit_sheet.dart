import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/lead_constants.dart';
import '../../core/network/api_exception.dart';
import '../../data/models/lead_model.dart';
import '../providers/core_providers.dart';

class LeadEditSheet extends ConsumerStatefulWidget {
  final Lead lead;
  final List<LeadStage> stages;
  final List<LeadSource> sources;
  final void Function(Lead updatedLead) onUpdated;

  const LeadEditSheet({
    super.key,
    required this.lead,
    required this.stages,
    required this.sources,
    required this.onUpdated,
  });

  @override
  ConsumerState<LeadEditSheet> createState() => _LeadEditSheetState();
}

class _LeadEditSheetState extends ConsumerState<LeadEditSheet>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  bool _isSubmitting = false;
  String? _errorMessage;

  // Contact
  late final TextEditingController _nameCtrl;
  late final TextEditingController _firstNameCtrl;
  late final TextEditingController _lastNameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _mobileCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _jobTitleCtrl;
  late final TextEditingController _departmentCtrl;
  late final TextEditingController _linkedinCtrl;
  String _buyingRole = '';

  // Company
  late final TextEditingController _companyCtrl;
  late final TextEditingController _websiteCtrl;
  late final TextEditingController _industryCtrl;
  late final TextEditingController _annualRevenueCtrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _stateCtrl;
  late final TextEditingController _countryCtrl;
  late final TextEditingController _addressCtrl;
  String _companySize = '';

  // Discovery
  late final TextEditingController _decisionMakerCtrl;
  late final TextEditingController _budgetCtrl;
  late final TextEditingController _requirementsCtrl;
  late final TextEditingController _competitorCtrl;
  late final TextEditingController _qualNotesCtrl;
  String _buyingIntent = 'MEDIUM';
  String _timeline = '';

  // Deal
  late final TextEditingController _expectedValueCtrl;
  late final TextEditingController _closeDateCtrl;
  late final TextEditingController _lostReasonCtrl;
  int? _stageId;
  String _priority = 'MEDIUM';
  String _leadType = 'INBOUND';
  int? _sourceId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    final l = widget.lead;

    _nameCtrl = TextEditingController(text: l.name);
    _firstNameCtrl = TextEditingController(text: l.firstName ?? '');
    _lastNameCtrl = TextEditingController(text: l.lastName ?? '');
    _phoneCtrl = TextEditingController(text: l.phone);
    _mobileCtrl = TextEditingController(text: l.mobilePhone ?? '');
    _emailCtrl = TextEditingController(text: l.email ?? '');
    _jobTitleCtrl = TextEditingController(text: l.jobTitle ?? '');
    _departmentCtrl = TextEditingController(text: l.department ?? '');
    _linkedinCtrl = TextEditingController(text: l.linkedinUrl ?? '');
    _buyingRole = l.buyingRole ?? '';

    _companyCtrl = TextEditingController(text: l.companyName ?? '');
    _websiteCtrl = TextEditingController(text: l.website ?? '');
    _industryCtrl = TextEditingController(text: l.industry ?? '');
    _annualRevenueCtrl =
        TextEditingController(text: l.annualRevenue?.toString() ?? '');
    _cityCtrl = TextEditingController(text: l.city ?? '');
    _stateCtrl = TextEditingController(text: l.state ?? '');
    _countryCtrl = TextEditingController(text: l.country ?? '');
    _addressCtrl = TextEditingController(text: l.address ?? '');
    _companySize = l.companySize ?? '';

    _decisionMakerCtrl = TextEditingController(text: l.decisionMaker ?? '');
    _budgetCtrl =
        TextEditingController(text: l.estimatedBudget?.toString() ?? '');
    _requirementsCtrl =
        TextEditingController(text: l.customerRequirements ?? '');
    _competitorCtrl = TextEditingController(text: l.competitorInfo ?? '');
    _qualNotesCtrl = TextEditingController(text: l.qualificationNotes ?? '');
    _buyingIntent = l.buyingIntent ?? 'MEDIUM';
    _timeline = l.purchasingTimeline ?? '';

    _expectedValueCtrl =
        TextEditingController(text: l.expectedValue.toStringAsFixed(0));
    _closeDateCtrl = TextEditingController(text: l.expectedCloseDate ?? '');
    _lostReasonCtrl = TextEditingController(text: l.lostReason ?? '');
    _stageId = l.stageId;
    _priority = l.priority;
    _leadType = l.leadType ?? 'INBOUND';
    _sourceId = l.sourceId;
  }

  @override
  void dispose() {
    _tabController.dispose();
    for (final c in [
      _nameCtrl,
      _firstNameCtrl,
      _lastNameCtrl,
      _phoneCtrl,
      _mobileCtrl,
      _emailCtrl,
      _jobTitleCtrl,
      _departmentCtrl,
      _linkedinCtrl,
      _companyCtrl,
      _websiteCtrl,
      _industryCtrl,
      _annualRevenueCtrl,
      _cityCtrl,
      _stateCtrl,
      _countryCtrl,
      _addressCtrl,
      _decisionMakerCtrl,
      _budgetCtrl,
      _requirementsCtrl,
      _competitorCtrl,
      _qualNotesCtrl,
      _expectedValueCtrl,
      _closeDateCtrl,
      _lostReasonCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final effectiveName = _nameCtrl.text.trim().isNotEmpty
        ? _nameCtrl.text.trim()
        : '${_firstNameCtrl.text.trim()} ${_lastNameCtrl.text.trim()}'.trim();
    if (effectiveName.isEmpty) {
      setState(() => _errorMessage = 'Lead name is required.');
      return;
    }

    setState(() {
      _errorMessage = null;
      _isSubmitting = true;
    });

    try {
      final payload = <String, dynamic>{
        'name': effectiveName,
        'first_name': _firstNameCtrl.text.trim(),
        'last_name': _lastNameCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        'mobile_phone': _mobileCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
        'job_title': _jobTitleCtrl.text.trim(),
        'department': _departmentCtrl.text.trim(),
        if (_buyingRole.isNotEmpty) 'buying_role': _buyingRole,
        'linkedin_url': _linkedinCtrl.text.trim(),
        'company_name': _companyCtrl.text.trim(),
        'website': _websiteCtrl.text.trim(),
        'industry': _industryCtrl.text.trim(),
        if (_companySize.isNotEmpty) 'company_size': _companySize,
        'annual_revenue': double.tryParse(_annualRevenueCtrl.text.trim()),
        'city': _cityCtrl.text.trim(),
        'state': _stateCtrl.text.trim(),
        'country': _countryCtrl.text.trim(),
        'address': _addressCtrl.text.trim(),
        'decision_maker': _decisionMakerCtrl.text.trim(),
        'buying_intent': _buyingIntent,
        'estimated_budget': double.tryParse(_budgetCtrl.text.trim()),
        if (_timeline.isNotEmpty) 'purchasing_timeline': _timeline,
        'customer_requirements': _requirementsCtrl.text.trim(),
        'competitor_info': _competitorCtrl.text.trim(),
        'qualification_notes': _qualNotesCtrl.text.trim(),
        if (_stageId != null) 'stage': _stageId,
        'priority': _priority,
        'expected_value': double.tryParse(_expectedValueCtrl.text.trim()) ?? 0,
        'expected_close_date': _closeDateCtrl.text.trim().isEmpty
            ? null
            : _closeDateCtrl.text.trim(),
        'lead_type': _leadType,
        'source': _sourceId,
        'lost_reason': _lostReasonCtrl.text.trim().isEmpty
            ? null
            : _lostReasonCtrl.text.trim(),
      };

      final updated = await ref
          .read(leadRepositoryProvider)
          .updateLead(widget.lead.id, payload);
      widget.onUpdated(updated);
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) setState(() => _errorMessage = e.message);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.9,
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      decoration: const BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Edit Full Lead Profile',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _isSubmitting ? null : () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          TabBar(
            controller: _tabController,
            labelColor: AppColors.primaryDark,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.primary,
            labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            tabs: const [
              Tab(text: 'Contact'),
              Tab(text: 'Company'),
              Tab(text: 'Discovery'),
              Tab(text: 'Deal'),
            ],
          ),
          if (_errorMessage != null)
            Container(
              width: double.infinity,
              color: AppColors.dangerBg,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                _errorMessage!,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.danger,
                ),
              ),
            ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildContactTab(),
                _buildCompanyTab(),
                _buildDiscoveryTab(),
                _buildDealTab(),
              ],
            ),
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed:
                        _isSubmitting ? null : () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _save,
                    child: Text(_isSubmitting ? 'Saving...' : 'Save Changes'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactTab() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _field('Full Name *', _nameCtrl),
        _field('First Name', _firstNameCtrl),
        _field('Last Name', _lastNameCtrl),
        _field('Phone', _phoneCtrl, keyboard: TextInputType.phone),
        _field('Mobile Phone', _mobileCtrl, keyboard: TextInputType.phone),
        _field('Email', _emailCtrl, keyboard: TextInputType.emailAddress),
        _field('Job Title', _jobTitleCtrl),
        _field('Department', _departmentCtrl),
        _dropdown(
          'Buying Role',
          _buyingRole,
          LeadConstants.buyingRoleOptions,
          (v) => setState(() => _buyingRole = v ?? ''),
        ),
        _field('LinkedIn URL', _linkedinCtrl, keyboard: TextInputType.url),
      ],
    );
  }

  Widget _buildCompanyTab() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _field('Company Name', _companyCtrl),
        _field('Website', _websiteCtrl, keyboard: TextInputType.url),
        _field('Industry', _industryCtrl),
        _dropdown(
          'Company Size',
          _companySize,
          LeadConstants.companySizeOptions,
          (v) => setState(() => _companySize = v ?? ''),
        ),
        _field('Annual Revenue', _annualRevenueCtrl,
            keyboard: TextInputType.number),
        _field('City', _cityCtrl),
        _field('State', _stateCtrl),
        _field('Country', _countryCtrl),
        _field('Address', _addressCtrl, maxLines: 2),
      ],
    );
  }

  Widget _buildDiscoveryTab() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _field('Decision Maker', _decisionMakerCtrl),
        _dropdown(
          'Buying Intent',
          _buyingIntent,
          LeadConstants.buyingIntentOptions,
          (v) => setState(() => _buyingIntent = v ?? 'MEDIUM'),
        ),
        _field('Estimated Budget', _budgetCtrl, keyboard: TextInputType.number),
        _dropdown(
          'Purchasing Timeline',
          _timeline,
          LeadConstants.purchasingTimelineOptions,
          (v) => setState(() => _timeline = v ?? ''),
        ),
        _field('Customer Requirements', _requirementsCtrl, maxLines: 3),
        _field('Competitor Info', _competitorCtrl, maxLines: 2),
        _field('Qualification Notes', _qualNotesCtrl, maxLines: 3),
      ],
    );
  }

  Widget _buildDealTab() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (widget.stages.isNotEmpty) ...[
          const Text(
            'Pipeline Stage',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          DropdownButtonFormField<int>(
            value: widget.stages.any((s) => s.id == _stageId) ? _stageId : null,
            items: widget.stages
                .map((s) => DropdownMenuItem(value: s.id, child: Text(s.name)))
                .toList(),
            onChanged: (v) => setState(() => _stageId = v),
          ),
          const SizedBox(height: 14),
        ],
        const Text(
          'Priority',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          value: _priority,
          items: LeadConstants.priorities
              .map((p) => DropdownMenuItem(value: p, child: Text(p)))
              .toList(),
          onChanged: (v) => setState(() => _priority = v ?? 'MEDIUM'),
        ),
        const SizedBox(height: 14),
        _field('Expected Deal Value (₹)', _expectedValueCtrl,
            keyboard: TextInputType.number),
        _field('Expected Close Date (YYYY-MM-DD)', _closeDateCtrl),
        _dropdown(
          'Lead Type',
          _leadType,
          LeadConstants.leadTypeOptions,
          (v) => setState(() => _leadType = v ?? 'INBOUND'),
        ),
        if (widget.sources.isNotEmpty) ...[
          const Text(
            'Lead Source',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          DropdownButtonFormField<int>(
            value:
                widget.sources.any((s) => s.id == _sourceId) ? _sourceId : null,
            items: widget.sources
                .map((s) => DropdownMenuItem(value: s.id, child: Text(s.name)))
                .toList(),
            onChanged: (v) => setState(() => _sourceId = v),
          ),
          const SizedBox(height: 14),
        ],
        _field('Lost Reason (if Lost)', _lostReasonCtrl, maxLines: 2),
      ],
    );
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    TextInputType keyboard = TextInputType.text,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: controller,
            keyboardType: keyboard,
            maxLines: maxLines,
          ),
        ],
      ),
    );
  }

  Widget _dropdown(
    String label,
    String value,
    List<SelectOption> options,
    ValueChanged<String?> onChanged,
  ) {
    final validValue = options.any((o) => o.value == value) ? value : null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            value: validValue,
            items: options
                .map(
                  (o) => DropdownMenuItem(value: o.value, child: Text(o.label)),
                )
                .toList(),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
