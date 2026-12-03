import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nirbhaya/app/theme.dart';
import 'package:nirbhaya/features/dashboard/providers/dashboard_provider.dart';
import 'package:nirbhaya/features/dashboard/domain/dashboard_model.dart';
import 'package:nirbhaya/shared/extensions/context_extensions.dart';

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
            iconColor: Colors.redAccent,
            count: stats.sosCount,
            label: 'SOS Alerts',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatCard(
            icon: Icons.assignment_late_rounded,
            iconColor: Colors.orangeAccent,
            count: stats.incidentsCount,
            label: 'Incidents',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatCard(
            icon: Icons.people_alt_rounded,
            iconColor: Colors.blueAccent,
            count: stats.contactsCount,
            label: 'Guardians',
          ),
        ),
      ],
    );
  }

  Widget _buildLoadingShimmer(BuildContext context) {
    final cardColor = Theme.of(context).cardTheme.color ?? AppColors.darkCard;
    return Row(
      children: List.generate(
        3,
        (index) => Expanded(
          child: Padding(
            padding: EdgeInsets.only(left: index == 0 ? 0 : 10),
            child: Container(
              height: 92,
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: AppRadius.baseRadius,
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
            const Icon(Icons.error_outline, color: Colors.redAccent),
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
  final Color iconColor;
  final int count;
  final String label;

  const _StatCard({
    required this.icon,
    required this.iconColor,
    required this.count,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: iconColor, size: 24),
            const SizedBox(height: 6),
            Text(
              count.toString(),
              style: context.textTheme.titleLarge?.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
