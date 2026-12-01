import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/lead_constants.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/app_feedback.dart';
import '../../../data/models/lead_model.dart';
import '../../providers/core_providers.dart';

class LeadCreateScreen extends ConsumerStatefulWidget {
  const LeadCreateScreen({super.key});

  @override
  ConsumerState<LeadCreateScreen> createState() => _LeadCreateScreenState();
}

class _LeadCreateScreenState extends ConsumerState<LeadCreateScreen> {
  static const List<LeadStage> _fallbackStages = [
    LeadStage(id: 1, name: 'New', slug: 'new', color: '#0284c7', winProbability: 10),
    LeadStage(id: 2, name: 'Contacted', slug: 'contacted', color: '#2563eb', winProbability: 25),
    LeadStage(id: 3, name: 'Demo Scheduled', slug: 'demo-scheduled', color: '#7c3aed', winProbability: 40),
    LeadStage(id: 4, name: 'Negotiation', slug: 'negotiation', color: '#d97706', winProbability: 60),
    LeadStage(id: 5, name: 'Qualified', slug: 'qualified', color: '#059669', winProbability: 80),
  ];

  bool _isQuickMode = true;
  int _fullStep = 0;
  bool _isSubmitting = false;

  List<LeadStage> _stages = _fallbackStages;
  List<LeadSource> _sources = const [];

  // Controllers
  final _nameCtrl = TextEditingController();
  final _firstNameCtrl = TextEditingController();
  final _lastNameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _jobTitleCtrl = TextEditingController();
  final _companyCtrl = TextEditingController();
  final _industryCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _countryCtrl = TextEditingController();
  final _decisionMakerCtrl = TextEditingController();
  final _requirementsCtrl = TextEditingController();
  final _expectedValueCtrl = TextEditingController(text: '0');
  final _lostReasonCtrl = TextEditingController();
  final _initialNoteCtrl = TextEditingController();

  int? _selectedStageId = 1;
  int? _selectedSourceId;
  String _priority = 'MEDIUM';
  String _buyingIntent = 'MEDIUM';
  String _leadType = 'INBOUND';

  @override
  void initState() {
    super.initState();
    _loadMetadata();
  }

  @override
  void dispose() {
    for (final c in [
      _nameCtrl,
      _firstNameCtrl,
      _lastNameCtrl,
      _phoneCtrl,
      _emailCtrl,
      _jobTitleCtrl,
      _companyCtrl,
      _industryCtrl,
      _cityCtrl,
      _countryCtrl,
      _decisionMakerCtrl,
      _requirementsCtrl,
      _expectedValueCtrl,
      _lostReasonCtrl,
      _initialNoteCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadMetadata() async {
    final repo = ref.read(leadRepositoryProvider);
    final stages = await repo.getStages().catchError((_) => <LeadStage>[]);
    final sources = await repo.getSources().catchError((_) => <LeadSource>[]);
    if (!mounted) return;
    setState(() {
      if (stages.isNotEmpty) {
        _stages = stages;
        _selectedStageId = stages.first.id;
      }
      if (sources.isNotEmpty) {
        _sources = sources;
        _selectedSourceId = sources.first.id;
      }
    });
  }

  Future<void> _handleSave() async {
    final effectiveName = _nameCtrl.text.trim().isNotEmpty
        ? _nameCtrl.text.trim()
        : '${_firstNameCtrl.text.trim()} ${_lastNameCtrl.text.trim()}'.trim();

    if (effectiveName.isEmpty) {
      await AppFeedback.showAlert(
        context,
        title: 'Required Field',
        message: 'Please provide a contact or lead name.',
        type: FeedbackType.warning,
      );
      return;
    }

    if (_phoneCtrl.text.trim().isEmpty && _emailCtrl.text.trim().isEmpty) {
      await AppFeedback.showAlert(
        context,
        title: 'Contact Info Needed',
        message: 'Please provide at least a phone number or email address.',
        type: FeedbackType.warning,
      );
      return;
    }

    final stage = _stages.where((s) => s.id == _selectedStageId).firstOrNull;
    final isLost = stage != null &&
        (stage.slug.toLowerCase() == 'lost' ||
            stage.name.toLowerCase() == 'lost');

    if (isLost && _lostReasonCtrl.text.trim().isEmpty) {
      await AppFeedback.showAlert(
        context,
        title: 'Lost Reason Required',
        message: 'Lost reason is mandatory when stage is Lost.',
        type: FeedbackType.warning,
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final payload = <String, dynamic>{
        'name': effectiveName,
        if (_firstNameCtrl.text.trim().isNotEmpty)
          'first_name': _firstNameCtrl.text.trim(),
        if (_lastNameCtrl.text.trim().isNotEmpty)
          'last_name': _lastNameCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        if (_emailCtrl.text.trim().isNotEmpty) 'email': _emailCtrl.text.trim(),
        if (_jobTitleCtrl.text.trim().isNotEmpty)
          'job_title': _jobTitleCtrl.text.trim(),
        if (_companyCtrl.text.trim().isNotEmpty)
          'company_name': _companyCtrl.text.trim(),
        if (_industryCtrl.text.trim().isNotEmpty)
          'industry': _industryCtrl.text.trim(),
        if (_cityCtrl.text.trim().isNotEmpty) 'city': _cityCtrl.text.trim(),
        if (_countryCtrl.text.trim().isNotEmpty)
          'country': _countryCtrl.text.trim(),
        if (_decisionMakerCtrl.text.trim().isNotEmpty)
          'decision_maker': _decisionMakerCtrl.text.trim(),
        'buying_intent': _buyingIntent,
        if (_requirementsCtrl.text.trim().isNotEmpty)
          'customer_requirements': _requirementsCtrl.text.trim(),
        if (_selectedStageId != null) 'stage': _selectedStageId,
        'priority': _priority,
        'expected_value': double.tryParse(_expectedValueCtrl.text.trim()) ?? 0,
        'lead_type': _leadType,
        'source': _selectedSourceId,
        if (isLost) 'lost_reason': _lostReasonCtrl.text.trim(),
      };

      final repo = ref.read(leadRepositoryProvider);
      final created = await repo.createLead(payload);

      if (_initialNoteCtrl.text.trim().isNotEmpty && created.id > 0) {
        await repo
            .addNote(created.id, _initialNoteCtrl.text.trim())
            .catchError((_) {});
      }

      if (!mounted) return;
      AppFeedback.showToast(
        context,
        'Prospect "${created.name}" added to CRM!',
        type: FeedbackType.success,
      );
      context.pushReplacement('/leads/${created.id}');
    } on ApiException catch (e) {
      if (!mounted) return;
      await AppFeedback.showAlert(
        context,
        title: 'Save Error',
        message: e.message,
        type: FeedbackType.error,
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New Prospect')),
      body: Column(
        children: [
          Container(
            color: AppColors.card,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: _ModeTab(
                    icon: Icons.flash_on_rounded,
                    label: 'Quick Entry',
                    selected: _isQuickMode,
                    onTap: () => setState(() => _isQuickMode = true),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ModeTab(
                    icon: Icons.list_alt_rounded,
                    label: 'Full B2B Profile',
                    selected: !_isQuickMode,
                    onTap: () => setState(() => _isQuickMode = false),
                  ),
                ),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_isQuickMode) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Essential Contact & Deal',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 14),
                          _field('Lead / Contact Name *', _nameCtrl,
                              hint: 'e.g. Rohan Sharma'),
                          _field('Company / Business Name', _companyCtrl,
                              hint: 'e.g. TechCorp Solutions Ltd'),
                          _field('Phone Number *', _phoneCtrl,
                              hint: '+91 98765 43210',
                              keyboard: TextInputType.phone),
                          _field('Email Address', _emailCtrl,
                              hint: 'rohan@techcorp.com',
                              keyboard: TextInputType.emailAddress),
                          _field('Expected Deal Value (₹)', _expectedValueCtrl,
                              keyboard: TextInputType.number),
                          _priorityPicker(),
                          _field('Initial Note (Optional)', _initialNoteCtrl,
                              maxLines: 3,
                              hint: 'Key context from initial conversation...'),
                        ],
                      ),
                    ),
                  ),
                ] else ...[
                  Row(
                    children: [
                      for (var i = 0; i < 4; i++)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: InkWell(
                              onTap: () => setState(() => _fullStep = i),
                              child: Container(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 8),
                                decoration: BoxDecoration(
                                  color: _fullStep == i
                                      ? AppColors.primary
                                      : AppColors.card,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: _fullStep == i
                                        ? AppColors.primary
                                        : AppColors.border,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  ['Contact', 'Company', 'Discovery', 'Deal'][i],
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: _fullStep == i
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
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: switch (_fullStep) {
                        0 => Column(
                            children: [
                              _field('Contact Name *', _nameCtrl),
                              _field('First Name', _firstNameCtrl),
                              _field('Last Name', _lastNameCtrl),
                              _field('Phone *', _phoneCtrl,
                                  keyboard: TextInputType.phone),
                              _field('Email', _emailCtrl,
                                  keyboard: TextInputType.emailAddress),
                              _field('Job Title', _jobTitleCtrl),
                            ],
                          ),
                        1 => Column(
                            children: [
                              _field('Company Name', _companyCtrl),
                              _field('Industry', _industryCtrl),
                              _field('City', _cityCtrl),
                              _field('Country', _countryCtrl),
                            ],
                          ),
                        2 => Column(
                            children: [
                              _field('Decision Maker', _decisionMakerCtrl),
                              const Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  'Buying Intent',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              DropdownButtonFormField<String>(
                                value: _buyingIntent,
                                items: LeadConstants.buyingIntentOptions
                                    .map((o) => DropdownMenuItem(
                                          value: o.value,
                                          child: Text(o.label),
                                        ))
                                    .toList(),
                                onChanged: (v) => setState(
                                    () => _buyingIntent = v ?? 'MEDIUM'),
                              ),
                              const SizedBox(height: 14),
                              _field('Customer Requirements', _requirementsCtrl,
                                  maxLines: 3),
                            ],
                          ),
                        _ => Column(
                            children: [
                              const Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  'Pipeline Stage',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              DropdownButtonFormField<int>(
                                value: _stages.any((s) => s.id == _selectedStageId)
                                    ? _selectedStageId
                                    : null,
                                items: _stages
                                    .map((s) => DropdownMenuItem(
                                          value: s.id,
                                          child: Text(s.name),
                                        ))
                                    .toList(),
                                onChanged: (v) =>
                                    setState(() => _selectedStageId = v),
                              ),
                              const SizedBox(height: 14),
                              _priorityPicker(),
                              _field('Expected Deal Value (₹)',
                                  _expectedValueCtrl,
                                  keyboard: TextInputType.number),
                              const Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  'Lead Type',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              DropdownButtonFormField<String>(
                                value: _leadType,
                                items: LeadConstants.leadTypeOptions
                                    .map((o) => DropdownMenuItem(
                                          value: o.value,
                                          child: Text(o.label),
                                        ))
                                    .toList(),
                                onChanged: (v) =>
                                    setState(() => _leadType = v ?? 'INBOUND'),
                              ),
                              if (_sources.isNotEmpty) ...[
                                const SizedBox(height: 14),
                                const Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    'Source',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                DropdownButtonFormField<int>(
                                  value: _sources.any(
                                          (s) => s.id == _selectedSourceId)
                                      ? _selectedSourceId
                                      : null,
                                  items: _sources
                                      .map((s) => DropdownMenuItem(
                                            value: s.id,
                                            child: Text(s.name),
                                          ))
                                      .toList(),
                                  onChanged: (v) =>
                                      setState(() => _selectedSourceId = v),
                                ),
                              ],
                              const SizedBox(height: 14),
                              _field('Lost Reason (if Lost)', _lostReasonCtrl),
                            ],
                          ),
                      },
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _isSubmitting ? null : _handleSave,
                  child: _isSubmitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Save Lead'),
                ),
                const SizedBox(height: 30),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _priorityPicker() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Priority',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: LeadConstants.priorities.map((p) {
              final selected = _priority == p;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => setState(() => _priority = p),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.primaryLight
                            : AppColors.background,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color:
                              selected ? AppColors.primary : AppColors.border,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        p,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: selected
                              ? AppColors.primaryDark
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    String? hint,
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
            decoration: InputDecoration(hintText: hint),
          ),
        ],
      ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ModeTab({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryLight : AppColors.background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? AppColors.primaryDark : AppColors.textMuted,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color:
                    selected ? AppColors.primaryDark : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
