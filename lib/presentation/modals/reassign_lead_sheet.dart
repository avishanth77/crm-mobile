import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/network/api_exception.dart';
import '../../data/models/user_model.dart';
import '../providers/core_providers.dart';
import '../widgets/badges.dart';

class ReassignLeadSheet extends ConsumerStatefulWidget {
  final int leadId;
  final String leadName;
  final AppUser? currentAssignee;
  final void Function(AppUser newAssignee) onReassigned;

  const ReassignLeadSheet({
    super.key,
    required this.leadId,
    required this.leadName,
    this.currentAssignee,
    required this.onReassigned,
  });

  @override
  ConsumerState<ReassignLeadSheet> createState() => _ReassignLeadSheetState();
}

class _ReassignLeadSheetState extends ConsumerState<ReassignLeadSheet> {
  final _searchController = TextEditingController();
  List<AppUser> _staffList = const [];
  bool _isLoading = true;
  bool _isSubmitting = false;
  int? _selectedUserId;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _selectedUserId = widget.currentAssignee?.id;
    _loadStaff();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadStaff() async {
    try {
      final users = await ref.read(leadRepositoryProvider).getStaffUsers();
      if (!mounted) return;
      setState(() {
        _staffList = users;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    }
  }

  Future<void> _confirm() async {
    if (_selectedUserId == null) {
      setState(() => _errorMessage = 'Please select a staff member.');
      return;
    }
    if (widget.currentAssignee?.id == _selectedUserId) {
      setState(
        () => _errorMessage = 'This staff member is already assigned.',
      );
      return;
    }

    setState(() {
      _errorMessage = null;
      _isSubmitting = true;
    });

    try {
      await ref
          .read(leadRepositoryProvider)
          .assignLead(widget.leadId, _selectedUserId!);
      final selected =
          _staffList.firstWhere((u) => u.id == _selectedUserId);
      widget.onReassigned(selected);
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) setState(() => _errorMessage = e.message);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _searchController.text.trim().toLowerCase();
    final filtered = _staffList.where((u) {
      if (q.isEmpty) return true;
      return u.displayName.toLowerCase().contains(q) ||
          u.email.toLowerCase().contains(q) ||
          u.role.toLowerCase().contains(q);
    }).toList();

    return Container(
      height: MediaQuery.of(context).size.height * 0.82,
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
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.swap_horiz_rounded,
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Reassign Lead (Admin)',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'Lead: ${widget.leadName}',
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
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: 'Search staff by name, email or role...',
                prefixIcon: Icon(Icons.search_rounded, size: 18),
              ),
            ),
          ),
          if (_errorMessage != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.dangerBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      size: 16,
                      color: AppColors.danger,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.danger,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 8),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: filtered.length,
                    itemBuilder: (_, idx) {
                      final staff = filtered[idx];
                      final selected = _selectedUserId == staff.id;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        color: selected
                            ? AppColors.primaryLight.withValues(alpha: 0.35)
                            : AppColors.card,
                        child: ListTile(
                          onTap: _isSubmitting
                              ? null
                              : () =>
                                  setState(() => _selectedUserId = staff.id),
                          leading: CircleAvatar(
                            backgroundColor: AppColors.primaryLight,
                            child: Text(
                              staff.initial,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryDark,
                              ),
                            ),
                          ),
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  staff.displayName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              RoleBadge(role: staff.role),
                            ],
                          ),
                          subtitle: Text(
                            staff.email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: Icon(
                            selected
                                ? Icons.check_circle_rounded
                                : Icons.radio_button_unchecked_rounded,
                            color: selected
                                ? AppColors.primary
                                : AppColors.border,
                          ),
                        ),
                      );
                    },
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
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _confirm,
                    child: Text(
                      _isSubmitting ? 'Assigning...' : 'Confirm Reassignment',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
