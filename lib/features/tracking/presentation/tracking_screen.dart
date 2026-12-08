import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:nirbhaya/app/theme.dart';
import 'package:nirbhaya/shared/extensions/context_extensions.dart';
import 'package:nirbhaya/shared/widgets/app_header.dart';
import 'package:nirbhaya/shared/widgets/nirbhaya_ui.dart';
import 'package:nirbhaya/features/tracking/domain/tracking_model.dart';
import 'package:nirbhaya/features/tracking/providers/tracking_provider.dart';

class TrackingScreen extends ConsumerWidget {
  const TrackingScreen({super.key});

  String _formatDuration(int seconds) {
    final hours = seconds ~/ 3600;
    final minutes = ((seconds % 3600) ~/ 60);
    final remainingSeconds = seconds % 60;

    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
    }
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  Future<void> _shareLiveLocation(TrackingState state, BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final pos = state.currentPosition;
    if (pos == null) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Waiting for GPS coordinates...'),
          backgroundColor: AppColors.emergencyRed,
        ),
      );
      return;
    }

    final now = DateTime.now();
    final timeStr = DateFormat('h:mm a').format(now);
    final mapLink = 'https://maps.google.com/?q=${pos.latitude},${pos.longitude}';
    final text = 'I am tracking my journey on Nirbhaya. My live location at $timeStr: $mapLink';

    final uri = Uri.parse('sms:?body=${Uri.encodeComponent(text)}');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Location link: $mapLink'),
          backgroundColor: AppColors.darkCardElevated,
        ),
      );
    }
  }

  Future<void> _startJourneySafely(
    BuildContext context,
    WidgetRef ref,
    TrackingNotifier notifier,
  ) async {
    final started = await notifier.startJourney();
    if (!started && context.mounted) {
      final msg = ref.read(trackingProvider).errorMessage ??
          'Unable to start location tracking. Check GPS settings.';
      context.showSnackBar(msg, isError: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(trackingProvider);
    final notifier = ref.read(trackingProvider.notifier);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: const AppHeader(title: 'Journey Tracking'),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!state.isTracking)
                _buildStartJourneyCard(context, ref, notifier)
              else
                _buildActiveJourneyCard(context, state, notifier),

              const SizedBox(height: AppSpacing.xl),

              const AppSectionLabel('Past Journeys'),
              const SizedBox(height: AppSpacing.xs),

              if (state.history.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: Text(
                      'No recorded journeys yet.',
                      style: context.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                )
              else
                ...state.history.map(
                  (journey) => _buildHistoryCard(context, journey),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStartJourneyCard(
    BuildContext context,
    WidgetRef ref,
    TrackingNotifier notifier,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          children: [
            const MonochromeIconBox(
              icon: Icons.navigation_outlined,
              boxSize: 68,
              size: 32,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Real-Time Journey Tracking',
              textAlign: TextAlign.center,
              style: context.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Continuously logs GPS waypoints and lets you broadcast live location updates with a single tap.',
              textAlign: TextAlign.center,
              style: context.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => _startJourneySafely(context, ref, notifier),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.brandCrimson,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                icon: const Icon(Icons.play_arrow),
                label: const Text('Start Journey', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveJourneyCard(
    BuildContext context,
    TrackingState state,
    TrackingNotifier notifier,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const _PulsingLiveDot(),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      'Live Journey Active',
                      style: context.textTheme.titleMedium?.copyWith(
                        color: context.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: context.surfaceElevated,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: context.hairlineBorder),
                  ),
                  child: Text(
                    'GPS ACTIVE',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: context.mutedInk,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              _formatDuration(state.elapsedDuration),
              style: context.textTheme.displaySmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (state.currentPosition != null)
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: context.surfaceElevated,
                  borderRadius: AppRadius.baseRadius,
                  border: Border.all(color: context.hairlineBorder),
                ),
                child: Row(
                  children: [
                    const MonochromeIconBox(
                      icon: Icons.my_location_outlined,
                      boxSize: 38,
                      size: 19,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Lat: ${state.currentPosition!.latitude.toStringAsFixed(5)}',
                            style: context.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurface,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            'Lng: ${state.currentPosition!.longitude.toStringAsFixed(5)}',
                            style: context.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurface,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      children: [
                        Text(
                          'Waypoints',
                          style: context.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          '${state.currentJourney?.waypoints.length ?? 0}',
                          style: context.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _shareLiveLocation(state, context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: context.ink,
                      side: BorderSide(color: context.hairlineBorder),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.share_location, size: 18),
                    label: const Text('Share'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => notifier.stopJourney(),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.brandCrimson,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.stop, size: 18),
                    label: const Text('End Journey'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryCard(BuildContext context, Journey journey) {
    final duration = journey.endTime != null
        ? journey.endTime!.difference(journey.startTime)
        : const Duration(seconds: 0);

    final dateFormat = DateFormat('MMM d, yyyy • h:mm a');
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: ListTile(
        leading: const MonochromeIconBox(
          icon: Icons.route_outlined,
          boxSize: 38,
          size: 19,
        ),
        title: Text(
          dateFormat.format(journey.startTime),
          style: context.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: colorScheme.onSurface,
          ),
        ),
        subtitle: Text(
          'Duration: ${_formatDuration(duration.inSeconds)} • ${journey.waypoints.length} waypoints',
          style: context.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _PulsingLiveDot extends StatefulWidget {
  const _PulsingLiveDot();

  @override
  State<_PulsingLiveDot> createState() => _PulsingLiveDotState();
}

class _PulsingLiveDotState extends State<_PulsingLiveDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final v = 0.5 + (_controller.value * 0.5);
        return Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.brandRose.withValues(alpha: v),
            boxShadow: [
              BoxShadow(
                color: AppColors.brandRose.withValues(alpha: 0.4),
                blurRadius: 6 * v,
                spreadRadius: 1.5 * v,
              ),
            ],
          ),
        );
      },
    );
  }
}
