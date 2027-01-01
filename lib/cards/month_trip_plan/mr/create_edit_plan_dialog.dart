import 'package:iconsax/iconsax.dart';
import 'package:material_ui/material_ui.dart';

import '../../../models/mr_monthly_plan.dart';
import '../../../models/team.dart';
import '../../../theme/app_theme.dart';

class PlanSubmission {
  const PlanSubmission({
    required this.asmId,
    required this.teamId,
    required this.activities,
  });

  final String asmId;
  final int teamId;
  final List<Activity> activities;
}

class CreateEditPlanDialog extends StatefulWidget {
  const CreateEditPlanDialog({
    super.key,
    required this.mrId,
    required this.selectedDate,
    required this.teams,
    this.existingPlan,
    required this.onSave,
  });

  final String mrId;
  final DateTime selectedDate;
  final List<Team> teams;
  final MRDayPlanResponse? existingPlan;
  final Future<void> Function(PlanSubmission submission) onSave;

  @override
  State<CreateEditPlanDialog> createState() => _CreateEditPlanDialogState();
}

class _ActivityDraft {
  _ActivityDraft({
    String slot = 'Morning',
    String type = 'Doctor Visit',
    String location = '',
    String notes = '',
  }) : slotController = TextEditingController(text: slot),
       typeController = TextEditingController(text: type),
       locationController = TextEditingController(text: location),
       notesController = TextEditingController(text: notes);

  final TextEditingController slotController;
  final TextEditingController typeController;
  final TextEditingController locationController;
  final TextEditingController notesController;

  void dispose() {
    slotController.dispose();
    typeController.dispose();
    locationController.dispose();
    notesController.dispose();
  }
}

class _CreateEditPlanDialogState extends State<CreateEditPlanDialog> {
  final _formKey = GlobalKey<FormState>();
  final List<_ActivityDraft> _drafts = [];
  Team? _selectedTeam;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();

    // Auto-match team from existing plan or MR membership.
    if (widget.existingPlan != null) {
      for (final team in widget.teams) {
        if (team.teamIdAsInt == widget.existingPlan!.teamId) {
          _selectedTeam = team;
          break;
        }
      }
      for (final activity in widget.existingPlan!.activities) {
        _drafts.add(
          _ActivityDraft(
            slot: activity.slot,
            type: activity.type,
            location: activity.location ?? '',
            notes: activity.notes ?? '',
          ),
        );
      }
    } else {
      for (final team in widget.teams) {
        if (team.members.any((m) => m.mrId == widget.mrId)) {
          _selectedTeam = team;
          break;
        }
      }
    }

    if (_selectedTeam == null && widget.teams.isNotEmpty) {
      _selectedTeam = widget.teams.first;
    }

    if (_drafts.isEmpty) {
      _drafts.add(_ActivityDraft());
    }
  }

  @override
  void dispose() {
    for (final draft in _drafts) {
      draft.dispose();
    }
    super.dispose();
  }

  void _addActivity() {
    setState(() {
      _drafts.add(_ActivityDraft(slot: 'Afternoon'));
    });
  }

  void _removeActivity(int index) {
    if (_drafts.length <= 1) return;
    setState(() {
      final removed = _drafts.removeAt(index);
      removed.dispose();
    });
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final asmId = widget.existingPlan?.asmId ?? _selectedTeam?.leaderASMId ?? '';
    final teamId = widget.existingPlan?.teamId ?? _selectedTeam?.teamIdAsInt ?? 0;

    if (asmId.isEmpty || teamId == 0) {
      setState(() {
        _error = 'Please assign this MR to a Team (with an ASM) first.';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      final activities = _drafts
          .map(
            (d) => Activity(
              slot: d.slotController.text.trim(),
              type: d.typeController.text.trim(),
              location: d.locationController.text.trim().isEmpty
                  ? null
                  : d.locationController.text.trim(),
              notes: d.notesController.text.trim().isEmpty
                  ? null
                  : d.notesController.text.trim(),
            ),
          )
          .toList(growable: false);

      await widget.onSave(
        PlanSubmission(
          asmId: asmId,
          teamId: teamId,
          activities: activities,
        ),
      );

      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _error = 'Failed to save plan: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final d = widget.selectedDate;
    final dateLabel =
        '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
    final isEdit = widget.existingPlan != null;

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 680),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Icon(Iconsax.calendar_add, color: AppColors.primary),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        isEdit
                            ? 'Edit Trip Plan ($dateLabel)'
                            : 'Add Trip Plan ($dateLabel)',
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed:
                          _isSaving ? null : () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                if (widget.teams.isNotEmpty) ...[
                  DropdownButtonFormField<Team>(
                    initialValue: _selectedTeam,
                    decoration: const InputDecoration(
                      labelText: 'Team / ASM',
                      prefixIcon: Icon(Iconsax.people),
                    ),
                    items: widget.teams
                        .map(
                          (team) => DropdownMenuItem<Team>(
                            value: team,
                            child: Text(
                              '${team.name} (ASM: ${team.leaderASMName})',
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: isEdit || _isSaving
                        ? null
                        : (team) => setState(() => _selectedTeam = team),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                if (_error != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Text(
                      _error!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.error,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Activities',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _isSaving ? null : _addActivity,
                      icon: const Icon(Iconsax.add, size: 16),
                      label: const Text('Add Activity'),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _drafts.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.md),
                    itemBuilder: (context, index) {
                      final draft = _drafts[index];
                      return Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Text(
                                  'Activity ${index + 1}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                                const Spacer(),
                                if (_drafts.length > 1)
                                  IconButton(
                                    tooltip: 'Remove activity',
                                    onPressed: _isSaving
                                        ? null
                                        : () => _removeActivity(index),
                                    icon: const Icon(
                                      Iconsax.trash,
                                      size: 16,
                                      color: AppColors.error,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    controller: draft.slotController,
                                    decoration: const InputDecoration(
                                      labelText: 'Slot (e.g. Morning)',
                                    ),
                                    validator: (v) =>
                                        (v == null || v.trim().isEmpty)
                                            ? 'Required'
                                            : null,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: TextFormField(
                                    controller: draft.typeController,
                                    decoration: const InputDecoration(
                                      labelText: 'Type (e.g. Doctor Visit)',
                                    ),
                                    validator: (v) =>
                                        (v == null || v.trim().isEmpty)
                                            ? 'Required'
                                            : null,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            TextFormField(
                              controller: draft.locationController,
                              decoration: const InputDecoration(
                                labelText: 'Location (optional)',
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            TextFormField(
                              controller: draft.notesController,
                              decoration: const InputDecoration(
                                labelText: 'Notes (optional)',
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed:
                          _isSaving ? null : () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    ElevatedButton(
                      onPressed: _isSaving ? null : _submit,
                      child: _isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(isEdit ? 'Update Plan' : 'Create Plan'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
