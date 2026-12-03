import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nirbhaya/features/auth/providers/auth_providers.dart';
import 'package:nirbhaya/features/contacts/providers/contacts_provider.dart';
import 'package:nirbhaya/features/profile/presentation/edit_medical_dialog.dart';
import 'package:nirbhaya/features/profile/presentation/edit_profile_dialog.dart';
import 'package:nirbhaya/features/profile/providers/profile_provider.dart';
import 'package:nirbhaya/shared/widgets/app_header.dart';
import 'package:nirbhaya/app/theme.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(profileProvider.notifier).loadProfile();
      ref.read(contactsProvider.notifier).loadContacts();
    });
  }

  void _openEditProfileDialog(dynamic profile) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardTheme.color,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => EditProfileDialog(profile: profile),
    );
  }

  void _openEditMedicalDialog(dynamic profile) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardTheme.color,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => EditMedicalDialog(profile: profile),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final profileState = ref.watch(profileProvider);
    final contactsState = ref.watch(contactsProvider);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final isAuthenticated = authState.status == AuthStatus.authenticated;
    final user = authState.user;

    return Scaffold(
      appBar: const AppHeader(title: 'My Safety Profile', showBack: true),
      body: profileState.when(
        data: (profileData) {
          final activeProfile = profileData ?? user?.profile;

          return RefreshIndicator(
            onRefresh: () async {
              await ref.read(profileProvider.notifier).loadProfile();
              await ref.read(contactsProvider.notifier).loadContacts();
            },
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                if (!isAuthenticated) ...[
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.14),
                      borderRadius: AppRadius.baseRadius,
                      border: Border.all(color: Colors.amber.withValues(alpha: 0.4)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.info_outline, color: Colors.amber),
                        SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Offline Device Storage: Your safety profile is encrypted locally on this device.',
                            style: TextStyle(color: Colors.amber, fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],

                // User Identity Banner Card
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [Color(0xFFE11D48), Color(0xFFF59E0B)],
                            ),
                          ),
                          child: CircleAvatar(
                            radius: 30,
                            backgroundColor: colorScheme.surfaceContainerHighest,
                            child: Text(
                              (activeProfile?.name.isNotEmpty == true)
                                  ? activeProfile!.name[0].toUpperCase()
                                  : 'N',
                              style: TextStyle(
                                color: colorScheme.onSurface,
                                fontWeight: FontWeight.bold,
                                fontSize: 24,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                activeProfile?.name.isNotEmpty == true
                                    ? activeProfile!.name
                                    : 'Registered Protector',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                user?.email ?? 'Encrypted Local Device Account',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: colorScheme.onSurfaceVariant,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: isAuthenticated
                                      ? Colors.green.withValues(alpha: 0.18)
                                      : Colors.amber.withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  isAuthenticated ? 'Cloud Synced' : 'Device Protected',
                                  style: TextStyle(
                                    color: isAuthenticated ? Colors.green : Colors.amber.shade700,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (isAuthenticated)
                          IconButton(
                            icon: const Icon(Icons.logout, color: Colors.redAccent),
                            tooltip: 'Logout',
                            onPressed: () async {
                              await ref.read(authProvider.notifier).logout();
                              if (context.mounted) context.go('/login');
                            },
                          )
                        else
                          ElevatedButton(
                            onPressed: () => context.push('/login'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.brandCrimson,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            ),
                            child: const Text('Login'),
                          ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: AppSpacing.md),

                // Personal Details Card
                _buildCard(
                  context,
                  title: 'Personal Details',
                  icon: Icons.person_outline,
                  onEdit: () => _openEditProfileDialog(activeProfile),
                  children: [
                    _buildInfoRow(
                      context,
                      'Full Legal Name',
                      activeProfile?.name.isNotEmpty == true ? activeProfile!.name : 'Not configured',
                    ),
                    _buildInfoRow(context, 'Emergency Phone', activeProfile?.emergencyPhone ?? 'Not configured'),
                    _buildInfoRow(context, 'Emergency Email', activeProfile?.emergencyEmail ?? 'Not configured'),
                    _buildInfoRow(context, 'Home / Safe Address', activeProfile?.address ?? 'Not configured'),
                    _buildInfoRow(context, 'Date of Birth', activeProfile?.dob ?? 'Not configured'),
                    _buildInfoRow(context, 'Gender', activeProfile?.gender ?? 'Not configured'),
                  ],
                ),

                const SizedBox(height: AppSpacing.md),

                // Medical Information Card
                _buildCard(
                  context,
                  title: 'Medical Emergency Card',
                  icon: Icons.medical_services_outlined,
                  accentColor: Colors.redAccent,
                  onEdit: () => _openEditMedicalDialog(activeProfile),
                  children: [
                    _buildInfoRow(
                      context,
                      'Blood Group',
                      activeProfile?.bloodGroup ?? 'Not set',
                      isBadge: true,
                    ),
                    _buildInfoRow(context, 'Allergies', activeProfile?.allergies ?? 'None recorded'),
                    _buildInfoRow(context, 'Conditions', activeProfile?.conditions ?? 'None recorded'),
                    _buildInfoRow(context, 'Primary Physician', activeProfile?.primaryPhysician ?? 'Not recorded'),
                    _buildInfoRow(context, 'Emergency Care Notes', activeProfile?.medicalNotes ?? 'None recorded'),
                  ],
                ),

                const SizedBox(height: AppSpacing.md),

                // Emergency Identifiers Card
                _buildCard(
                  context,
                  title: 'Emergency Identifiers',
                  icon: Icons.shield_outlined,
                  accentColor: Colors.amber,
                  onEdit: () => _openEditProfileDialog(activeProfile),
                  children: [
                    _buildInfoRow(context, 'Govt ID / Document No.', activeProfile?.govtId ?? 'Not configured'),
                    _buildInfoRow(
                      context,
                      'Emergency Safe-Word',
                      (activeProfile?.emergencyCode != null && activeProfile!.emergencyCode!.isNotEmpty)
                          ? '••••••••'
                          : 'Not configured',
                    ),
                    _buildInfoRow(context, 'Vehicle Reg. No.', activeProfile?.vehicleNumber ?? 'Not configured'),
                  ],
                ),

                const SizedBox(height: AppSpacing.md),

                // Trusted Emergency Guardians Card
                _buildCard(
                  context,
                  title: 'Registered Guardians',
                  icon: Icons.people_outline,
                  accentColor: Colors.green,
                  onEdit: () => context.push('/contacts'),
                  editText: 'Manage',
                  children: [
                    contactsState.when(
                      data: (contacts) {
                        if (contacts.isEmpty) {
                          return Padding(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Text(
                              'No trusted contacts registered. Tap Manage to add guardians.',
                              style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 13),
                            ),
                          );
                        }
                        return Column(
                          children: contacts.take(3).map((c) {
                            return ListTile(
                              dense: true,
                              leading: CircleAvatar(
                                radius: 16,
                                backgroundColor:
                                    c.isPrimary ? AppColors.brandCrimson : colorScheme.surfaceContainerHighest,
                                child: Text(
                                  c.name.isNotEmpty ? c.name[0].toUpperCase() : '?',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: c.isPrimary ? Colors.white : colorScheme.onSurface,
                                  ),
                                ),
                              ),
                              title: Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      c.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: colorScheme.onSurface,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  if (c.isPrimary) ...[
                                    const SizedBox(width: 6),
                                    const Text(
                                      '★ Primary',
                                      style: TextStyle(
                                        color: AppColors.brandCrimson,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              subtitle: Text(
                                c.phone,
                                style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 12),
                              ),
                              trailing: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: colorScheme.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  c.relation ?? 'Contact',
                                  style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 10.5),
                                ),
                              ),
                            );
                          }).toList(),
                        );
                      },
                      loading: () => const Padding(
                        padding: EdgeInsets.all(12),
                        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                      ),
                      error: (_, __) => const SizedBox(),
                    ),
                  ],
                ),

                const SizedBox(height: AppSpacing.xl),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Error loading profile: $err', textAlign: TextAlign.center),
              const SizedBox(height: AppSpacing.md),
              ElevatedButton(
                onPressed: () => ref.read(profileProvider.notifier).loadProfile(),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    Color accentColor = AppColors.brandCrimson,
    VoidCallback? onEdit,
    String editText = 'Edit',
    required List<Widget> children,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Icon(icon, size: 20, color: accentColor),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (onEdit != null)
                  TextButton(
                    onPressed: onEdit,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.brandCrimson,
                      visualDensity: VisualDensity.compact,
                    ),
                    child: Text(editText, style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
              ],
            ),
          ),
          const Divider(height: 1),
          ...children,
          const SizedBox(height: 6),
        ],
      ),
    );
  }

  Widget _buildInfoRow(
    BuildContext context,
    String label,
    String value, {
    bool isBadge = false,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 13),
            ),
          ),
          Expanded(
            flex: 3,
            child: isBadge
                ? Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: Colors.redAccent),
                        ),
                        child: Text(
                          value,
                          style: const TextStyle(
                            color: Colors.redAccent,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  )
                : Text(
                    value,
                    style: TextStyle(
                      color: colorScheme.onSurface,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
