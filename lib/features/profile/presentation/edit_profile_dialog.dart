import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nirbhaya/app/theme.dart';
import 'package:nirbhaya/features/auth/domain/user_model.dart';
import 'package:nirbhaya/features/profile/providers/profile_provider.dart';
import 'package:nirbhaya/shared/extensions/context_extensions.dart';

class EditProfileDialog extends ConsumerStatefulWidget {
  final ProfileModel? profile;

  const EditProfileDialog({super.key, this.profile});

  @override
  ConsumerState<EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends ConsumerState<EditProfileDialog> {
  static const List<String> _genders = [
    'Female',
    'Male',
    'Non-binary',
    'Prefer not to say',
  ];

  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _addressController;
  late final TextEditingController _govtIdController;
  late final TextEditingController _emergencyCodeController;
  late final TextEditingController _vehicleNumberController;

  String? _selectedDate;
  String? _selectedGender;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: (widget.profile?.name == 'Guest User' || widget.profile?.name == 'Guest Protector')
          ? ''
          : (widget.profile?.name ?? ''),
    );
    _phoneController = TextEditingController(
      text: widget.profile?.emergencyPhone == 'Not set'
          ? ''
          : (widget.profile?.emergencyPhone ?? ''),
    );
    _emailController = TextEditingController(text: widget.profile?.emergencyEmail ?? '');
    _addressController = TextEditingController(text: widget.profile?.address ?? '');
    _govtIdController = TextEditingController(text: widget.profile?.govtId ?? '');
    _emergencyCodeController = TextEditingController(text: widget.profile?.emergencyCode ?? '');
    _vehicleNumberController = TextEditingController(text: widget.profile?.vehicleNumber ?? '');
    _selectedDate = widget.profile?.dob;
    final initialGender = widget.profile?.gender;
    _selectedGender = _genders.contains(initialGender) ? initialGender : null;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _govtIdController.dispose();
    _emergencyCodeController.dispose();
    _vehicleNumberController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _isLoading = true);
    try {
      await ref.read(profileProvider.notifier).updateAllProfileDetails(
            name: _nameController.text.trim().isNotEmpty ? _nameController.text.trim() : null,
            phone: _phoneController.text.trim().isNotEmpty ? _phoneController.text.trim() : null,
            email: _emailController.text.trim().isNotEmpty ? _emailController.text.trim() : null,
            address: _addressController.text.trim().isNotEmpty ? _addressController.text.trim() : null,
            dob: _selectedDate,
            gender: _selectedGender,
            govtId: _govtIdController.text.trim().isNotEmpty ? _govtIdController.text.trim() : null,
            emergencyCode: _emergencyCodeController.text.trim().isNotEmpty
                ? _emergencyCodeController.text.trim()
                : null,
            vehicleNumber: _vehicleNumberController.text.trim().isNotEmpty
                ? _vehicleNumberController.text.trim()
                : null,
          );

      if (mounted) {
        context.showSnackBar('Personal safety profile updated successfully');
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        context.showSnackBar('Failed to update profile: $e', isError: true);
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _selectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now().subtract(const Duration(days: 365 * 20)),
      firstDate: DateTime(1920),
      lastDate: DateTime.now(),
    );
    if (date != null) {
      setState(() {
        _selectedDate =
            "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
      });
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
                Expanded(
                  child: Text(
                    'Edit Personal Details & IDs',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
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
              'Emergency responders and authorities rely on these details for rapid identification.',
              style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Full Legal Name',
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 12),

            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Primary Emergency Phone',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
            ),
            const SizedBox(height: 12),

            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Emergency Email',
                prefixIcon: Icon(Icons.email_outlined),
              ),
            ),
            const SizedBox(height: 12),

            TextFormField(
              controller: _addressController,
              decoration: const InputDecoration(
                labelText: 'Home / Safe Address',
                prefixIcon: Icon(Icons.home_outlined),
              ),
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: _selectDate,
                    borderRadius: BorderRadius.circular(14),
                    child: InputDecorator(
                      decoration: const InputDecoration(labelText: 'Date of Birth'),
                      child: Text(
                        _selectedDate ?? 'Select DOB',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedGender,
                    dropdownColor: theme.cardTheme.color,
                    isExpanded: true,
                    items: _genders
                        .map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis)))
                        .toList(),
                    onChanged: (v) => setState(() => _selectedGender = v),
                    decoration: const InputDecoration(labelText: 'Gender'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            const Divider(),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 4.0),
              child: Text(
                'Emergency Identifiers',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.brandCrimson,
                ),
              ),
            ),
            const SizedBox(height: 8),

            TextFormField(
              controller: _govtIdController,
              decoration: const InputDecoration(
                labelText: 'Govt ID / Aadhaar / Passport No.',
                prefixIcon: Icon(Icons.badge_outlined),
              ),
            ),
            const SizedBox(height: 12),

            TextFormField(
              controller: _emergencyCodeController,
              decoration: const InputDecoration(
                labelText: 'Emergency Duress Code / Safe-Word',
                prefixIcon: Icon(Icons.lock_person_outlined),
              ),
            ),
            const SizedBox(height: 12),

            TextFormField(
              controller: _vehicleNumberController,
              decoration: const InputDecoration(
                labelText: 'Vehicle Registration No.',
                prefixIcon: Icon(Icons.directions_car_outlined),
              ),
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
                      : const Text('Save Details'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
