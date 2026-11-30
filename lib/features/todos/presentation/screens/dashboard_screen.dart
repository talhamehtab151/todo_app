import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/extensions/context_x.dart';
import '../../../../core/widgets/responsive_center.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../profile/presentation/bloc/profile_bloc.dart';
import '../../domain/entities/todo_entity.dart';
import '../../domain/entities/todo_filter.dart';
import '../../domain/entities/todo_statistics.dart';
import '../bloc/todo_bloc.dart';
import '../widgets/stat_card.dart';
import '../widgets/todo_tile.dart';

/// Home: statistics, completion progress, today's and upcoming tasks.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.onOpenTasks});

  /// Switches to the "Tasks" tab with the given status filter.
  final ValueChanged<TodoStatusFilter> onOpenTasks;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocBuilder<TodoBloc, TodoState>(
        builder: (context, state) {
          return switch (state.status) {
            TodoListStatus.initial ||
            TodoListStatus.loading => const LoadingView(),
            TodoListStatus.failure => ErrorView(
              message: state.errorMessage ?? 'Could not load tasks.',
              onRetry: () =>
                  context.read<TodoBloc>().add(const LoadTodosRequested()),
            ),
            TodoListStatus.success => RefreshIndicator(
              onRefresh: () {
                final completer = Completer<void>();
                context.read<TodoBloc>().add(
                  RefreshTodosRequested(completer: completer),
                );
                return completer.future;
              },
              child: _DashboardContent(
                stats: state.statistics(DateTime.now()),
                onOpenTasks: onOpenTasks,
              ),
            ),
          };
        },
      ),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({required this.stats, required this.onOpenTasks});

  final TodoStatistics stats;
  final ValueChanged<TodoStatusFilter> onOpenTasks;

  @override
  Widget build(BuildContext context) {
    final name = context.select<ProfileBloc, String?>(
      (bloc) => bloc.state.profile?.fullName.split(' ').first,
    );
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 17
        ? 'Good afternoon'
        : 'Good evening';

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverAppBar.large(
          title: Text(
            name == null || name.isEmpty ? greeting : '$greeting, $name',
          ),
        ),
        SliverToBoxAdapter(
          child: ResponsiveCenter(
            maxWidth: 960,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ProgressCard(stats: stats),
                const SizedBox(height: 16),
                _StatsGrid(stats: stats, onOpenTasks: onOpenTasks),
                const SizedBox(height: 28),
                _Section(
                  title: "Today's tasks",
                  emptyText: 'Nothing due today. Enjoy your day!',
                  todos: stats.today,
                ),
                const SizedBox(height: 28),
                _Section(
                  title: 'Upcoming (next 7 days)',
                  emptyText: 'No upcoming deadlines.',
                  todos: stats.upcoming,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.stats});

  final TodoStatistics stats;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Card(
      margin: EdgeInsets.zero,
      color: colors.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            SizedBox(
              width: 72,
              height: 72,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: stats.completionRate),
                duration: const Duration(milliseconds: 800),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) => Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: value,
                      strokeWidth: 8,
                      strokeCap: StrokeCap.round,
                      backgroundColor: colors.surface.withValues(alpha: 0.5),
                    ),
                    Center(
                      child: Text(
                        '${(value * 100).round()}%',
                        style: context.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colors.onPrimaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Completion',
                    style: context.textTheme.titleMedium?.copyWith(
                      color: colors.onPrimaryContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    stats.total == 0
                        ? 'Create a task to start tracking your progress.'
                        : '${stats.completed} of ${stats.total} tasks done',
                    style: context.textTheme.bodyMedium?.copyWith(
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.stats, required this.onOpenTasks});

  final TodoStatistics stats;
  final ValueChanged<TodoStatusFilter> onOpenTasks;

  @override
  Widget build(BuildContext context) {
    final cards = [
      StatCard(
        label: 'Total',
        value: stats.total,
        icon: Icons.list_alt_rounded,
        color: const Color(0xFF6366F1),
        onTap: () => onOpenTasks(TodoStatusFilter.all),
      ),
      StatCard(
        label: 'Completed',
        value: stats.completed,
        icon: Icons.check_circle_rounded,
        color: const Color(0xFF10B981),
        onTap: () => onOpenTasks(TodoStatusFilter.completed),
      ),
      StatCard(
        label: 'Pending',
        value: stats.pending,
        icon: Icons.pending_actions_rounded,
        color: const Color(0xFFF59E0B),
        onTap: () => onOpenTasks(TodoStatusFilter.pending),
      ),
      StatCard(
        label: 'Overdue',
        value: stats.overdue,
        icon: Icons.warning_rounded,
        color: const Color(0xFFEF4444),
        onTap: () => onOpenTasks(TodoStatusFilter.overdue),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 600 ? 4 : 2;
        return GridView.count(
          crossAxisCount: columns,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.35,
          children: cards,
        );
      },
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.emptyText,
    required this.todos,
  });

  final String title;
  final String emptyText;
  final List<TodoEntity> todos;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: context.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: todos.isEmpty
              ? Card(
                  key: const ValueKey('empty'),
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      emptyText,
                      style: context.textTheme.bodyMedium?.copyWith(
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                )
              : TodoTileList(key: const ValueKey('list'), todos: todos),
        ),
      ],
    );
  }
}
