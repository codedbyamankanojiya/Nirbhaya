import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nirbhaya/app/theme.dart';
import 'package:nirbhaya/features/dashboard/providers/dashboard_provider.dart';
import 'package:nirbhaya/features/dashboard/domain/dashboard_model.dart';
import 'package:nirbhaya/shared/extensions/context_extensions.dart';
import 'package:nirbhaya/shared/widgets/nirbhaya_ui.dart';

class DashboardStatsWidget extends ConsumerWidget {
  const DashboardStatsWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(dashboardProvider);

    return statsAsync.when(
      data: (stats) => _buildStatsRow(context, stats),
      loading: () => _buildLoadingShimmer(context),
      error: (error, stack) => _buildErrorCard(context, ref, error),
    );
  }

  Widget _buildStatsRow(BuildContext context, UserStats stats) {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            icon: Icons.security_rounded,
            count: stats.sosCount,
            label: 'SOS Alerts',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatCard(
            icon: Icons.assignment_late_rounded,
            count: stats.incidentsCount,
            label: 'Incidents',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatCard(
            icon: Icons.people_alt_rounded,
            count: stats.contactsCount,
            label: 'Guardians',
          ),
        ),
      ],
    );
  }

  Widget _buildLoadingShimmer(BuildContext context) {
    return Row(
      children: List.generate(
        3,
        (index) => Expanded(
          child: Padding(
            padding: EdgeInsets.only(left: index == 0 ? 0 : 10),
            child: Container(
              height: 98,
              decoration: BoxDecoration(
                color: context.surfaceCard,
                borderRadius: AppRadius.baseRadius,
                border: Border.all(color: context.hairlineBorder),
              ),
              child: const Center(
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorCard(BuildContext context, WidgetRef ref, Object error) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Icon(Icons.error_outline, color: AppColors.emergencyRed),
            const SizedBox(height: 8),
            Text(
              'Failed to load stats',
              style: context.textTheme.bodyMedium,
            ),
            TextButton(
              onPressed: () => ref.read(dashboardProvider.notifier).loadStats(),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final int count;
  final String label;

  const _StatCard({
    required this.icon,
    required this.count,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MonochromeIconBox(
              icon: icon,
              boxSize: 34,
              size: 17,
            ),
            const SizedBox(height: 8),
            Text(
              count.toString(),
              style: context.textTheme.titleLarge?.copyWith(
                color: context.ink,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.textTheme.labelSmall?.copyWith(
                color: context.mutedInk,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
