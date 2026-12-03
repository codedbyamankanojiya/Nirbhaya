import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nirbhaya/app/theme.dart';
import 'package:nirbhaya/shared/widgets/app_header.dart';
import 'package:nirbhaya/shared/extensions/context_extensions.dart';
import 'package:nirbhaya/features/auth/providers/auth_providers.dart';
import 'package:nirbhaya/features/settings/providers/settings_provider.dart';
import 'package:nirbhaya/features/sos/providers/sos_provider.dart';
import 'package:nirbhaya/features/sos/domain/sos_state.dart';
import 'package:nirbhaya/features/sos/presentation/sos_countdown_overlay.dart';
import 'package:nirbhaya/features/dashboard/presentation/dashboard_stats_widget.dart';
import 'package:nirbhaya/features/uploads/presentation/evidence_capture_dialog.dart';
import 'package:nirbhaya/features/fake_call/presentation/fake_call_setup_dialog.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.12).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  void _triggerSos() {
    final settings = ref.read(safetySettingsProvider);
    final countdownSec = settings.sosCountdownSeconds;
    final stealth = settings.stealthMode;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: AppColors.brandCrimson, size: 28),
            SizedBox(width: 10),
            Expanded(child: Text('Activate Emergency SOS?')),
          ],
        ),
        content: Text(
          'This will immediately:\n'
          '• Share your live GPS location\n'
          '• Alert your trusted emergency guardians\n'
          '• ${stealth ? "Run Stealth silent broadcast" : "Trigger loud alarm siren & strobe"}\n'
          '• Start a $countdownSec-second safety countdown',
          style: const TextStyle(height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.brandCrimson,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(sosProvider.notifier).triggerSos(countdownDuration: countdownSec);
            },
            icon: const Icon(Icons.emergency, size: 18),
            label: const Text('Activate SOS', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final sosState = ref.watch(sosProvider);
    final settings = ref.watch(safetySettingsProvider);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final userName = (authState.user?.profile?.name.isNotEmpty == true)
        ? authState.user!.profile!.name
        : (authState.user?.email.isNotEmpty == true
            ? authState.user!.email.split('@').first
            : 'Protector');
    final isAuthenticated = authState.status == AuthStatus.authenticated;

    // Navigate only once when SOS transitions into active
    ref.listen<SosState>(sosProvider, (prev, next) {
      if (prev?.status != SosStatus.active && next.status == SosStatus.active) {
        context.push('/sos-active');
      }
    });

    return Scaffold(
      appBar: AppHeader(title: '${_getGreeting()}, $userName'),
      body: Stack(
        children: [
          // Subtle Top Radial Ambient Glow
          if (isDark)
            Positioned(
              top: -80,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Container(
                  height: 300,
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment.topCenter,
                      radius: 0.9,
                      colors: [
                        AppColors.brandCrimson.withValues(alpha: 0.16),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),

          SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.xl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Account Sync Banner or Dashboard Stats
                  if (!isAuthenticated)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.amber.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.amber.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.shield_moon_outlined, color: Colors.amber, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Offline Guest Shield Active',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13.5,
                                    color: colorScheme.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Sign in to sync contacts & SOS logs to Firebase.',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () => context.push('/login'),
                            child: const Text(
                              'Sign In',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ).animate().fadeIn(duration: 300.ms)
                  else
                    const DashboardStatsWidget().animate().fadeIn(duration: 300.ms),

                  const SizedBox(height: AppSpacing.lg),

                  // Status Pill showing active hardware readiness
                  Center(
                    child: InkWell(
                      onTap: () => context.push('/settings'),
                      borderRadius: BorderRadius.circular(24),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                          color: settings.stealthMode
                              ? Colors.purple.withValues(alpha: 0.15)
                              : AppColors.brandCrimson.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: settings.stealthMode
                                ? Colors.purpleAccent.withValues(alpha: 0.45)
                                : AppColors.brandCrimson.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              settings.stealthMode
                                  ? Icons.visibility_off_outlined
                                  : Icons.sensors,
                              size: 15,
                              color: settings.stealthMode
                                  ? Colors.purpleAccent
                                  : AppColors.brandCrimson,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              settings.stealthMode
                                  ? 'Stealth Mode • ${settings.sosCountdownSeconds}s Delay'
                                  : 'Siren Armed • ${settings.sosCountdownSeconds}s Countdown',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.tune,
                              size: 13,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  // Hero Pulsing SOS Trigger
                  Center(
                    child: GestureDetector(
                      onTap: _triggerSos,
                      child: AnimatedBuilder(
                        animation: _scaleAnimation,
                        builder: (context, child) {
                          return SizedBox(
                            width: 232,
                            height: 232,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                // Outer pulsing aura
                                Transform.scale(
                                  scale: _scaleAnimation.value,
                                  child: Container(
                                    width: 210,
                                    height: 210,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: AppColors.brandCrimson.withValues(alpha: 0.14),
                                      border: Border.all(
                                        color: AppColors.brandCrimson.withValues(alpha: 0.25),
                                        width: 1.5,
                                      ),
                                    ),
                                  ),
                                ),
                                // Middle ring
                                Container(
                                  width: 184,
                                  height: 184,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: AppColors.brandCrimson.withValues(alpha: 0.22),
                                  ),
                                ),
                                // Core SOS Button
                                Container(
                                  width: 156,
                                  height: 156,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: const LinearGradient(
                                      colors: [Color(0xFFFB7185), Color(0xFFE11D48), Color(0xFF9F1239)],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    border: Border.all(
                                      color: Colors.white.withValues(alpha: 0.35),
                                      width: 2.5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.brandCrimson.withValues(alpha: 0.55),
                                        blurRadius: 28,
                                        spreadRadius: 4,
                                        offset: const Offset(0, 6),
                                      ),
                                    ],
                                  ),
                                  child: const Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.emergency,
                                        size: 46,
                                        color: Colors.white,
                                      ),
                                      SizedBox(height: 6),
                                      Text(
                                        'SOS',
                                        style: TextStyle(
                                          fontSize: 32,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 3,
                                          color: Colors.white,
                                          height: 1.0,
                                        ),
                                      ),
                                      SizedBox(height: 4),
                                      Text(
                                        'TAP FOR HELP',
                                        style: TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 1.5,
                                          color: Colors.white70,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.md),

                  Text(
                    'Triggers loud siren alarm, strobe light, GPS location broadcast & direct guardian alerts.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: colorScheme.onSurfaceVariant,
                      fontSize: 12.5,
                      height: 1.4,
                    ),
                  ),

                  const SizedBox(height: AppSpacing.xl),

                  // Instant De-Escalation & Evidence Tools
                  Text(
                    'De-Escalation & Covert Tools',
                    style: context.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),

                  Row(
                    children: [
                      Expanded(
                        child: _CovertToolCard(
                          icon: Icons.phone_callback_rounded,
                          label: 'Fake Call',
                          subtitle: 'Escape safely',
                          accentColor: const Color(0xFF10B981),
                          onTap: () => showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            shape: const RoundedRectangleBorder(
                              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                            ),
                            builder: (_) => const FakeCallSetupDialog(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _CovertToolCard(
                          icon: Icons.mic_none_rounded,
                          label: 'Evidence',
                          subtitle: 'Audio & photo',
                          accentColor: const Color(0xFFF59E0B),
                          onTap: () => showDialog(
                            context: context,
                            builder: (_) => const EvidenceCaptureDialog(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _CovertToolCard(
                          icon: Icons.gavel_rounded,
                          label: 'Helplines',
                          subtitle: '112 & Rights',
                          accentColor: const Color(0xFF3B82F6),
                          onTap: () => context.go('/resources'),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  // Quick Management Section
                  Text(
                    'Safety Network Management',
                    style: context.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),

                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 2.35,
                    children: [
                      _QuickManageTile(
                        icon: Icons.people_alt_outlined,
                        label: 'Guardians',
                        subtitle: 'Trusted contacts',
                        color: const Color(0xFF60A5FA),
                        onTap: () => context.push('/contacts'),
                      ),
                      _QuickManageTile(
                        icon: Icons.report_gmailerrorred_outlined,
                        label: 'Incidents',
                        subtitle: 'Report & history',
                        color: const Color(0xFFFB923C),
                        onTap: () => context.push('/incidents'),
                      ),
                      _QuickManageTile(
                        icon: Icons.badge_outlined,
                        label: 'Medical Card',
                        subtitle: 'ID & blood group',
                        color: const Color(0xFFF472B6),
                        onTap: () => context.push('/profile'),
                      ),
                      _QuickManageTile(
                        icon: Icons.settings_outlined,
                        label: 'Preferences',
                        subtitle: 'PIN, sound & map',
                        color: const Color(0xFFA78BFA),
                        onTap: () => context.push('/settings'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Reactive Full-Screen SOS Countdown Overlay
          if (sosState.status == SosStatus.countdown ||
              sosState.status == SosStatus.activating)
            const SosCountdownOverlay(),
        ],
      ),
    );
  }
}

class _CovertToolCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final Color accentColor;
  final VoidCallback onTap;

  const _CovertToolCard({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.baseRadius,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: isDark ? 0.18 : 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 22, color: accentColor),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickManageTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _QuickManageTile({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.baseRadius,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: isDark ? 0.16 : 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 20, color: color),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
