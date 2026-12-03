import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nirbhaya/app/theme.dart';
import 'package:nirbhaya/features/auth/domain/user_model.dart';
import 'package:nirbhaya/features/profile/providers/profile_provider.dart';
import 'package:nirbhaya/shared/extensions/context_extensions.dart';

class EditMedicalDialog extends ConsumerStatefulWidget {
  final ProfileModel? profile;

  const EditMedicalDialog({super.key, this.profile});

  @override
  ConsumerState<EditMedicalDialog> createState() => _EditMedicalDialogState();
}

class _EditMedicalDialogState extends ConsumerState<EditMedicalDialog> {
  static const List<String> _bloodGroups = [
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-',
  ];

  String? _selectedBloodGroup;
  late final TextEditingController _allergiesController;
  late final TextEditingController _conditionsController;
  late final TextEditingController _physicianController;
  late final TextEditingController _notesController;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final initialBlood = widget.profile?.bloodGroup;
    _selectedBloodGroup = _bloodGroups.contains(initialBlood) ? initialBlood : null;
    _allergiesController = TextEditingController(text: widget.profile?.allergies ?? '');
    _conditionsController = TextEditingController(text: widget.profile?.conditions ?? '');
    _physicianController = TextEditingController(text: widget.profile?.primaryPhysician ?? '');
    _notesController = TextEditingController(text: widget.profile?.medicalNotes ?? '');
  }

  @override
  void dispose() {
    _allergiesController.dispose();
    _conditionsController.dispose();
    _physicianController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _isLoading = true);
    try {
      await ref.read(profileProvider.notifier).updateMedicalInfo(
            bloodGroup: _selectedBloodGroup,
            allergies: _allergiesController.text.trim().isNotEmpty ? _allergiesController.text.trim() : null,
            conditions: _conditionsController.text.trim().isNotEmpty ? _conditionsController.text.trim() : null,
            primaryPhysician: _physicianController.text.trim().isNotEmpty ? _physicianController.text.trim() : null,
            notes: _notesController.text.trim().isNotEmpty ? _notesController.text.trim() : null,
          );
      if (mounted) {
        context.showSnackBar('Medical emergency card updated successfully');
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        context.showSnackBar('Failed to update medical info: $e', isError: true);
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        left: 20,
        right: 20,
        top: 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Medical Emergency Card',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.close, color: colorScheme.onSurfaceVariant),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'First responders reference these critical details during an emergency.',
              style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _selectedBloodGroup,
              dropdownColor: theme.cardTheme.color,
              items: _bloodGroups
                  .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                  .toList(),
              onChanged: (v) => setState(() => _selectedBloodGroup = v),
              decoration: const InputDecoration(
                labelText: 'Blood Group',
                prefixIcon: Icon(Icons.bloodtype_outlined, color: AppColors.brandCrimson),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _allergiesController,
              decoration: const InputDecoration(
                labelText: 'Allergies (e.g. Penicillin, Peanuts)',
                prefixIcon: Icon(Icons.warning_amber_rounded, color: Colors.amber),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _conditionsController,
              decoration: const InputDecoration(
                labelText: 'Pre-existing Conditions (e.g. Asthma, Diabetes)',
                prefixIcon: Icon(Icons.favorite_border, color: Colors.redAccent),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _physicianController,
              decoration: const InputDecoration(
                labelText: 'Primary Physician & Hospital Contact',
                prefixIcon: Icon(Icons.local_hospital_outlined, color: Colors.blueAccent),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notesController,
              decoration: const InputDecoration(
                labelText: 'Special Emergency Treatment Notes',
                prefixIcon: Icon(Icons.medical_information_outlined, color: Colors.tealAccent),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: _isLoading ? null : () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _isLoading ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.brandCrimson,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Save Medical Card'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
