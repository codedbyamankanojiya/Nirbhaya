import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:nirbhaya/app/theme.dart';
import 'package:nirbhaya/shared/extensions/context_extensions.dart';
import 'package:nirbhaya/features/location/providers/location_provider.dart';
import 'package:nirbhaya/features/incidents/providers/incidents_provider.dart';
import 'package:nirbhaya/features/uploads/providers/uploads_provider.dart';
import 'package:nirbhaya/core/utils/validators.dart';

class CreateIncidentDialog extends ConsumerStatefulWidget {
  const CreateIncidentDialog({super.key});

  @override
  ConsumerState<CreateIncidentDialog> createState() => _CreateIncidentDialogState();
}

class _CreateIncidentDialogState extends ConsumerState<CreateIncidentDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  String? _selectedCategory;
  File? _attachedEvidence;
  bool _isAnonymous = false;
  bool _isLoading = false;

  final List<String> _categories = [
    'Harassment',
    'Stalking',
    'Assault',
    'Theft',
    'Suspicious Activity',
    'Poor Lighting',
    'Other',
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickEvidence() async {
    try {
      final XFile? media = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (media != null && mounted) {
        setState(() => _attachedEvidence = File(media.path));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not pick evidence: $e')),
        );
      }
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _selectedCategory == null) return;

    setState(() => _isLoading = true);

    try {
      final locationService = ref.read(locationServiceProvider);
      final position = await locationService
          .getCurrentPosition()
          .timeout(const Duration(seconds: 3), onTimeout: () => null);

      List<String>? mediaIds;
      if (_attachedEvidence != null) {
        await ref.read(uploadsProvider.notifier).uploadFile(_attachedEvidence!.path);
        mediaIds = [_attachedEvidence!.path];
      }

      await ref.read(incidentsProvider.notifier).createIncident(
            title: _titleController.text.trim(),
            description: _descriptionController.text.trim(),
            category: _selectedCategory!,
            latitude: position?.latitude,
            longitude: position?.longitude,
            isAnonymous: _isAnonymous,
            mediaIds: mediaIds,
          );

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.safeGreen,
            content: Text('Incident logged & synced to safety network'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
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

    return Container(
      decoration: BoxDecoration(
        color: context.surfaceCard,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: context.hairlineBorder)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        top: 20,
        left: 20,
        right: 20,
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Report Safety Incident',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(labelText: 'Incident Title'),
                  validator: validateRequired,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _descriptionController,
                  decoration: const InputDecoration(labelText: 'Description / Details'),
                  maxLines: 3,
                  validator: validateRequired,
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(labelText: 'Category'),
                  dropdownColor: theme.cardTheme.color,
                  initialValue: _selectedCategory,
                  items: _categories.map((c) {
                    return DropdownMenuItem(value: c, child: Text(c));
                  }).toList(),
                  onChanged: (val) => setState(() => _selectedCategory = val),
                  validator: (val) => val == null ? 'Please select a category' : null,
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  title: const Text('Report Anonymously'),
                  value: _isAnonymous,
                  activeThumbColor: AppColors.brandCrimson,
                  onChanged: (val) => setState(() => _isAnonymous = val),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _pickEvidence,
                  icon: Icon(_attachedEvidence != null ? Icons.check_circle : Icons.attach_file),
                  label: Text(
                    _attachedEvidence != null
                        ? 'Attached: ${_attachedEvidence!.uri.pathSegments.last}'
                        : 'Attach Photo Evidence',
                    overflow: TextOverflow.ellipsis,
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _isLoading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.brandCrimson,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text(
                          'Submit Report',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
