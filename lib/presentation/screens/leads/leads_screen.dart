import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_exception.dart';
import '../../../data/models/lead_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/core_providers.dart';
import '../../widgets/lead_card.dart';
import '../../widgets/notification_bell.dart';

class LeadsScreen extends ConsumerStatefulWidget {
  const LeadsScreen({super.key});

  @override
  ConsumerState<LeadsScreen> createState() => _LeadsScreenState();
}

class _LeadsScreenState extends ConsumerState<LeadsScreen> {
  final _searchController = TextEditingController();
  List<Lead> _leads = const [];
  List<LeadStage> _stages = const [];
  String _selectedStageSlug = 'ALL';
  String _searchQuery = '';
  bool _isLoading = true;
  String? _fetchError;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchData() async {
    setState(() => _fetchError = null);
    final leadRepo = ref.read(leadRepositoryProvider);
    try {
      final leads = await leadRepo.getLeads();
      final stages = await leadRepo.getStages().catchError((_) => <LeadStage>[]);
      if (!mounted) return;
      setState(() {
        _leads = leads;
        _stages = stages;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _fetchError = e.message;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _fetchError = 'Failed to load leads.';
        _isLoading = false;
      });
    }
  }

  List<Lead> get _filteredLeads {
    final q = _searchQuery.trim().toLowerCase();
    return _leads.where((lead) {
      final matchesSearch = q.isEmpty ||
          lead.name.toLowerCase().contains(q) ||
          (lead.companyName?.toLowerCase().contains(q) ?? false) ||
          lead.phone.contains(q);
      if (!matchesSearch) return false;
      if (_selectedStageSlug == 'ALL') return true;
      return lead.resolvedStageSlug.toUpperCase() ==
          _selectedStageSlug.toUpperCase();
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final filtered = _filteredLeads;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Leads Directory'),
        actions: const [
          NotificationBell(),
          SizedBox(width: 4),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () async {
          await context.push('/leads/create');
          _fetchData();
        },
        child: const Icon(Icons.add_rounded, size: 28),
      ),
      body: Column(
        children: [
          Container(
            color: AppColors.card,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: TextField(
              controller: _searchController,
              onChanged: (val) => setState(() => _searchQuery = val),
              decoration: InputDecoration(
                hintText: 'Search leads by name, company, phone...',
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: AppColors.textMuted,
                ),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
              ),
            ),
          ),
          Container(
            color: AppColors.card,
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              children: [
                _StageChip(
                  label: 'All (${_leads.length})',
                  selected: _selectedStageSlug == 'ALL',
                  color: AppColors.primary,
                  onTap: () => setState(() => _selectedStageSlug = 'ALL'),
                ),
                ..._stages.map(
                  (stage) => _StageChip(
                    label: stage.name,
                    selected: _selectedStageSlug.toUpperCase() ==
                        stage.slug.toUpperCase(),
                    color: AppColors.fromHex(stage.color),
                    onTap: () => setState(() => _selectedStageSlug = stage.slug),
                  ),
                ),
              ],
            ),
          ),
          const Divider(),
          if (_fetchError != null)
            Container(
              color: AppColors.dangerBg,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 18,
                    color: AppColors.danger,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _fetchError!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.danger,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _fetchData,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  )
                : filtered.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.folder_open_rounded,
                                size: 52,
                                color: AppColors.textMuted,
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'No Leads Found',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _searchQuery.isNotEmpty
                                    ? 'Try adjusting your search criteria.'
                                    : user?.isExecutive == true
                                        ? 'Logged in as ${user?.email}. Executives only see leads assigned to them.'
                                        : 'Create a new lead to get started.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton.icon(
                                onPressed: () async {
                                  await context.push('/leads/create');
                                  _fetchData();
                                },
                                icon: const Icon(Icons.add_rounded),
                                label: const Text('Create New Lead'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        color: AppColors.primary,
                        onRefresh: _fetchData,
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                          itemCount: filtered.length,
                          itemBuilder: (_, index) {
                            final lead = filtered[index];
                            return LeadCard(
                              lead: lead,
                              onTap: () async {
                                await context.push('/leads/${lead.id}');
                                _fetchData();
                              },
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

class _StageChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _StageChip({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: color,
        backgroundColor: AppColors.background,
        side: BorderSide(color: selected ? color : AppColors.border),
        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
          color: selected ? Colors.white : AppColors.textSecondary,
        ),
        showCheckmark: false,
      ),
    );
  }
}
