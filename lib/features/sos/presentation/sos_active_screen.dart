import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:nirbhaya/app/theme.dart';
import 'package:nirbhaya/features/contacts/providers/contacts_provider.dart';
import 'package:nirbhaya/features/settings/providers/settings_provider.dart';
import 'package:nirbhaya/features/sos/domain/sos_state.dart';
import 'package:nirbhaya/features/sos/providers/sos_provider.dart';

class SosActiveScreen extends ConsumerStatefulWidget {
  const SosActiveScreen({super.key});

  @override
  ConsumerState<SosActiveScreen> createState() => _SosActiveScreenState();
}

class _SosActiveScreenState extends ConsumerState<SosActiveScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _scaleAnimation;
  Timer? _durationTimer;
  int _secondsActive = 0;
  bool _hasPopped = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 750),
    )..repeat(reverse: true);
    _scaleAnimation = Tween<double>(begin: 0.96, end: 1.14).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _durationTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _secondsActive++;
        });
      }
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _durationTimer?.cancel();
    _durationTimer = null;
    super.dispose();
  }

  String _formatDuration(int seconds) {
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  Future<void> _callEmergency(String number) async {
    final uri = Uri.parse('tel:$number');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _sendEmergencySms(SosState state) async {
    final contactsState = ref.read(contactsProvider);
    final phoneNumbers = contactsState.maybeWhen(
      data: (contacts) => contacts.map((c) => c.phone).where((p) => p.isNotEmpty).toList(),
      orElse: () => <String>[],
    );

    final lat = state.latitude;
    final lng = state.longitude;
    final locationText = (lat != null && lng != null)
        ? 'Live Location: https://maps.google.com/?q=$lat,$lng'
        : 'Acquiring GPS location';

    final message = Uri.encodeComponent(
      'EMERGENCY SOS! I need immediate assistance! $locationText',
    );
    final recipients = phoneNumbers.isNotEmpty ? phoneNumbers.join(';') : '';
    final uri = Uri.parse('sms:$recipients?body=$message');

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No SMS app available on this device.')),
      );
    }
  }

  void _exitScreenSafely() {
    if (_hasPopped || !mounted) return;
    _hasPopped = true;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  Future<bool> _verifySafetyPinIfSet() async {
    final configuredPin = ref.read(safetySettingsProvider).pinCode;
    if (configuredPin == null || configuredPin.isEmpty) {
      return true;
    }

    final controller = TextEditingController();
    String? errorText;

    final verified = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: AppColors.darkCard,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: AppColors.darkBorder),
            ),
            title: const Row(
              children: [
                Icon(Icons.lock_outline, color: AppColors.brandRose, size: 22),
                SizedBox(width: 10),
                Text(
                  'Enter Safety PIN',
                  style: TextStyle(
                    color: AppColors.darkForeground,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Confirm your 4-digit Safety PIN before stopping the emergency broadcast.',
                  style: TextStyle(
                    color: AppColors.darkMutedForeground,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: controller,
                  autofocus: true,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.darkForeground,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 12,
                  ),
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: '••••',
                    errorText: errorText,
                    filled: true,
                    fillColor: AppColors.darkBackground,
                  ),
                  onSubmitted: (_) {
                    if (controller.text.trim() == configuredPin) {
                      Navigator.of(dialogContext).pop(true);
                    } else {
                      setDialogState(() {
                        errorText = 'Incorrect Safety PIN';
                      });
                    }
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Keep Active'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.brandCrimson,
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  if (controller.text.trim() == configuredPin) {
                    Navigator.of(dialogContext).pop(true);
                  } else {
                    setDialogState(() {
                      errorText = 'Incorrect Safety PIN';
                    });
                  }
                },
                child: const Text('Verify PIN'),
              ),
            ],
          );
        },
      ),
    );

    controller.dispose();
    return verified ?? false;
  }

  Future<void> _handleImSafe() async {
    if (!await _verifySafetyPinIfSet()) return;
    await ref.read(sosProvider.notifier).resolveSos();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.safeGreen,
          behavior: SnackBarBehavior.floating,
          content: Text('Distress alert resolved. You are marked safe.'),
        ),
      );
      _exitScreenSafely();
    }
  }

  Future<void> _handleCancel() async {
    if (!await _verifySafetyPinIfSet()) return;
    await ref.read(sosProvider.notifier).cancelSos();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.darkCardElevated,
          behavior: SnackBarBehavior.floating,
          content: Text('Emergency distress cancelled.'),
        ),
      );
      _exitScreenSafely();
    }
  }

  @override
  Widget build(BuildContext context) {
    final sosState = ref.watch(sosProvider);

    // Pop once cleanly if state transitions to idle/resolved externally
    ref.listen<SosState>(sosProvider, (previous, next) {
      final wasActive = previous?.status == SosStatus.active ||
          previous?.status == SosStatus.activating;
      if (wasActive &&
          (next.status == SosStatus.idle || next.status == SosStatus.resolved)) {
        _exitScreenSafely();
      }
    });

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.darkBackground,
        body: Container(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0, -0.25),
              radius: 1.15,
              colors: [
                AppColors.emergencyRed.withValues(alpha: 0.34),
                AppColors.darkBackground,
              ],
            ),
          ),
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight),
                    child: IntrinsicHeight(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
                        child: Column(
                          children: [
                            // Top Live Status Pill
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              decoration: BoxDecoration(
                                color: Colors.red.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(color: Colors.redAccent.withValues(alpha: 0.5)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 10,
                                    height: 10,
                                    decoration: const BoxDecoration(
                                      color: Colors.redAccent,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'SOS LIVE • ${_formatDuration(_secondsActive)}',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.4,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const Spacer(),

                            // Pulsing SOS Beacon
                            ScaleTransition(
                              scale: _scaleAnimation,
                              child: Container(
                                width: 176,
                                height: 176,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: const RadialGradient(
                                    colors: [
                                      AppColors.emergencyRed,
                                      Color(0xFF991B1B),
                                    ],
                                  ),
                                  border: Border.all(
                                    color: AppColors.brandBlush.withValues(alpha: 0.85),
                                    width: 3,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.emergencyRed.withValues(alpha: 0.55),
                                      blurRadius: 42,
                                      spreadRadius: 10,
                                    ),
                                  ],
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      sosState.isSirenActive ? Icons.campaign : Icons.emergency,
                                      color: Colors.white,
                                      size: 56,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      sosState.isStealth
                                          ? 'SILENT SOS'
                                          : (sosState.isSirenActive ? 'ALARM ON' : 'SOS LIVE'),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 1.8,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(height: 24),

                            const Text(
                              'DISTRESS SIGNAL BROADCASTING',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.brandBlush,
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.4,
                              ),
                            ),

                            const SizedBox(height: 10),

                            // Live GPS Coordinates Card
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                              decoration: BoxDecoration(
                                color: AppColors.darkCard.withValues(alpha: 0.85),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppColors.darkBorder),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    (sosState.latitude != null && sosState.longitude != null)
                                        ? Icons.gps_fixed
                                        : Icons.gps_not_fixed,
                                    color: (sosState.latitude != null && sosState.longitude != null)
                                        ? AppColors.safeGreen
                                        : AppColors.warningAmber,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      (sosState.latitude != null && sosState.longitude != null)
                                          ? 'GPS: ${sosState.latitude!.toStringAsFixed(5)}, ${sosState.longitude!.toStringAsFixed(5)}'
                                          : 'Acquiring high-accuracy GPS fix...',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 18),

                            // Hardware Siren & Flashlight Strobe Controls
                            Row(
                              children: [
                                Expanded(
                                  child: _HardwareControlTile(
                                    icon: sosState.isSirenActive
                                        ? Icons.volume_up
                                        : Icons.volume_off,
                                    label: sosState.isSirenActive
                                        ? 'Loud Siren: ON'
                                        : 'Loud Siren: OFF',
                                    isActive: sosState.isSirenActive,
                                    activeColor: AppColors.emergencyRed,
                                    onTap: () => ref.read(sosProvider.notifier).toggleSiren(),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _HardwareControlTile(
                                    icon: sosState.isTorchActive
                                        ? Icons.flashlight_on
                                        : Icons.flashlight_off,
                                    label: sosState.isTorchActive
                                        ? 'Strobe Light: ON'
                                        : 'Strobe Light: OFF',
                                    isActive: sosState.isTorchActive,
                                    activeColor: AppColors.warningAmber,
                                    onTap: () => ref.read(sosProvider.notifier).toggleTorch(),
                                  ),
                                ),
                              ],
                            ),

                            const Spacer(),
                            const SizedBox(height: 16),

                            // Direct Call & SMS Dispatch Row
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: () => _callEmergency('112'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.emergencyRed,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(vertical: 14),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    icon: const Icon(Icons.phone),
                                    label: const Text(
                                      'Call 112',
                                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: () => _sendEmergencySms(sosState),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.brandCrimson,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(vertical: 14),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    icon: const Icon(Icons.sms),
                                    label: const Text(
                                      'Send SMS',
                                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 12),

                            // Safe / Cancel Buttons
                            SizedBox(
                              width: double.infinity,
                              height: 54,
                              child: ElevatedButton.icon(
                                onPressed: _handleImSafe,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.safeGreen,
                                  foregroundColor: Colors.white,
                                  elevation: 4,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                icon: const Icon(Icons.verified_user),
                                label: const Text(
                                  'I am Safe (Stop Siren & Resolve)',
                                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),

                            const SizedBox(height: 6),

                            TextButton(
                              onPressed: _handleCancel,
                              child: const Text(
                                'Cancel Distress (False Alarm)',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _HardwareControlTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final Color activeColor;
  final VoidCallback onTap;

  const _HardwareControlTile({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: isActive ? activeColor.withValues(alpha: 0.25) : Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isActive ? activeColor : Colors.white24,
            width: isActive ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: isActive ? Colors.white : Colors.white60, size: 20),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  color: isActive ? Colors.white : Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
