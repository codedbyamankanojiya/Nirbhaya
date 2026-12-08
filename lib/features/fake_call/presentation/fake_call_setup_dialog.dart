import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nirbhaya/app/theme.dart';
import 'package:nirbhaya/shared/extensions/context_extensions.dart';
import 'package:nirbhaya/features/fake_call/providers/fake_call_provider.dart';

class FakeCallSetupDialog extends ConsumerStatefulWidget {
  const FakeCallSetupDialog({super.key});

  @override
  ConsumerState<FakeCallSetupDialog> createState() => _FakeCallSetupDialogState();
}

class _FakeCallSetupDialogState extends ConsumerState<FakeCallSetupDialog> {
  final _nameController = TextEditingController(text: 'Mom');
  String _selectedRelation = 'Family';
  int _selectedDelay = 0;

  final List<String> _relations = ['Family', 'Friend', 'Work', 'Other'];
  final Map<int, String> _delays = {
    0: 'Now',
    5: '5s',
    15: '15s',
    30: '30s',
    60: '1m',
  };

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _startFakeCall() {
    final notifier = ref.read(fakeCallProvider.notifier);
    final name = _nameController.text.trim().isEmpty ? 'Mom' : _nameController.text.trim();
    notifier.setCallerInfo(name, _selectedRelation);
    notifier.startFakeCall(_selectedDelay);

    context.pop();
    context.push('/fake-call');
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        left: AppSpacing.md,
        right: AppSpacing.md,
        top: AppSpacing.md,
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
                  'Setup Fake Call',
                  style: context.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  onPressed: () => context.pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Caller Name',
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String>(
              initialValue: _selectedRelation,
              decoration: const InputDecoration(
                labelText: 'Relation',
                prefixIcon: Icon(Icons.people_outline),
              ),
              items: _relations.map((relation) {
                return DropdownMenuItem(
                  value: relation,
                  child: Text(relation),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _selectedRelation = value;
                  });
                }
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Ring Delay',
              style: context.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: _delays.entries.map((entry) {
                final isSelected = _selectedDelay == entry.key;
                return ChoiceChip(
                  label: Text(entry.value),
                  selected: isSelected,
                  selectedColor: AppColors.brandCrimson,
                  checkmarkColor: Colors.white,
                  backgroundColor: context.surfaceElevated,
                  side: BorderSide(
                    color: isSelected ? AppColors.brandCrimson : context.hairlineBorder,
                  ),
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : context.ink,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  ),
                  onSelected: (selected) {
                    if (selected) {
                      setState(() {
                        _selectedDelay = entry.key;
                      });
                    }
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              onPressed: _startFakeCall,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.brandCrimson,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              icon: const Icon(Icons.phone_in_talk),
              label: const Text('Start Fake Call', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }
}
