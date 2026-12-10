import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:game_edu/common/theme/app_palette.dart';
import 'package:game_edu/core/enum/dashboard_tap_enum.dart';
import 'package:game_edu/student_module/classes/models/class_item.dart';
import '../../bloc/dashboard_bloc.dart';

List<BoxShadow> _cardShadow() => [
  BoxShadow(
    color: AppPalette.buttonShadowColor.withValues(alpha: 0.7),
    blurRadius: 14,
    offset: const Offset(0, 5),
  ),
];

// ───────────── helpers ─────────────

String _two(int n) => n.toString().padLeft(2, '0');

String _fmtTime(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  return '$h:${_two(d.minute)} ${d.hour >= 12 ? 'PM' : 'AM'}';
}

String _fmtDate(DateTime d) {
  const m = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${d.day} ${m[d.month - 1]}, ${_fmtTime(d)}';
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

IconData _eventIcon(String category) {
  switch (category.toLowerCase()) {
    case 'racing':
      return Icons.sports_motorsports_rounded;
    case 'game_dev':
      return Icons.code_rounded;
    case 'hackathon':
      return Icons.lightbulb_rounded;
    case 'esports':
      return Icons.sports_esports_rounded;
    default:
      return Icons.event_rounded;
  }
}

// ───────────── Home tab ─────────────

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  @override
  void initState() {
    super.initState();
    context.read<DashboardBloc>().add(const DashboardHomeRefreshed());
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DashboardBloc, DashboardState>(
      builder: (context, state) {
        final bloc = context.read<DashboardBloc>();
        final user = state.user;

        void goTab(DashboardTab tab) => bloc.add(DashboardTabChanged(tab));

        return RefreshIndicator(
          onRefresh: () async {
            bloc.add(const DashboardHomeRefreshed());
            await Future<void>.delayed(const Duration(milliseconds: 600));
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user == null ? 'Hi there' : 'Hi, ${user.firstName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: AppPalette.authTextPrimaryColor,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Ready to learn something new?',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppPalette.authTextSecondaryColor,
                  ),
                ),
                if (user != null && user.college.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  _CollegeChip(name: user.college, code: user.collegeCode),
                ],
                const SizedBox(height: 16),
                _ContinueLearningCard(
                  onBrowse: () => goTab(DashboardTab.classes),
                ),
                const SizedBox(height: 22),

                // ───── Live Class Today ─────
                _SectionHeader(
                  title: 'Live Class Today',
                  onViewAll: () => goTab(DashboardTab.classes),
                ),
                const SizedBox(height: 10),
                _LiveClassSection(
                  classes: state.activeClasses,
                  loading: state.homeLoading,
                  onOpen: (_) => goTab(DashboardTab.classes),
                ),

                const SizedBox(height: 22),

                // ───── Upcoming Events (2) ─────
                _SectionHeader(
                  title: 'Upcoming Events',
                  onViewAll: () => goTab(DashboardTab.events),
                ),
                const SizedBox(height: 10),
                if (state.homeLoading && state.upcomingEvents.isEmpty)
                  const Center(child: CircularProgressIndicator())
                else if (state.upcomingEvents.isEmpty)
                  const _EmptyCard(
                    icon: Icons.event_busy_outlined,
                    title: 'No upcoming events',
                    subtitle: 'Events and hackathons will show up here.',
                  )
                else
                  ...state.upcomingEvents.map(
                    (e) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _InfoCard(
                        icon: _eventIcon(e.category),
                        title: e.title,
                        subtitle:
                            '${_fmtDate(e.eventDate)}${e.venue.isEmpty ? '' : ' • ${e.venue}'}',
                        onTap: () => goTab(DashboardTab.events),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ───────────── Live class section ─────────────

class _LiveClassSection extends StatelessWidget {
  const _LiveClassSection({
    required this.classes,
    required this.loading,
    required this.onOpen,
  });

  final List<ClassItem> classes;
  final bool loading;
  final void Function(ClassItem) onOpen;

  @override
  Widget build(BuildContext context) {
    if (loading && classes.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    final now = DateTime.now();
    final live = classes
        .where((c) => c.statusAt(now) == ClassStatus.live)
        .toList();
    final nextToday = classes
        .where(
          (c) =>
              c.statusAt(now) == ClassStatus.upcoming &&
              _sameDay(c.startsAt, now),
        )
        .toList();

    if (live.isEmpty && nextToday.isEmpty) {
      return const _EmptyCard(
        icon: Icons.videocam_off_outlined,
        title: 'No live classes today',
        subtitle: 'Classes scheduled for you will show up here.',
      );
    }

    return Column(
      children: [
        // Live right now
        ...live.map(
          (c) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _InfoCard(
              icon: Icons.videocam_rounded,
              title: c.title,
              subtitle:
                  '${c.mentorName} • ${_fmtTime(c.startsAt)} - ${_fmtTime(c.endsAt)}',
              badge: 'LIVE',
              onTap: () => onOpen(c),
            ),
          ),
        ),
        // Nothing live -> next class today
        if (live.isEmpty)
          _InfoCard(
            icon: Icons.schedule_rounded,
            title: nextToday.first.title,
            subtitle:
                'Starts at ${_fmtTime(nextToday.first.startsAt)} • ${nextToday.first.mentorName}',
            onTap: () => onOpen(nextToday.first),
          ),
      ],
    );
  }
}

// ───────────── Info card ─────────────

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.badge,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? badge;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppPalette.authCardSurfaceColor,
          borderRadius: BorderRadius.circular(20),
          boxShadow: _cardShadow(),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppPalette.primaryBlue.withValues(alpha: 0.10),
              ),
              child: Icon(icon, color: AppPalette.primaryBlue, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppPalette.authTextPrimaryColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppPalette.authTextSecondaryColor,
                    ),
                  ),
                ],
              ),
            ),
            if (badge != null) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  badge!,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
            if (onTap != null) ...[
              const SizedBox(width: 6),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppPalette.authTextSecondaryColor,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ───────────── your original widgets (unchanged) ─────────────

class _CollegeChip extends StatelessWidget {
  const _CollegeChip({required this.name, this.code = ''});

  final String name;
  final String code;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),

      decoration: BoxDecoration(
        color: AppPalette.authCardSurfaceColor,

        borderRadius: BorderRadius.circular(18),

        boxShadow: _cardShadow(),
      ),

      child: Row(
        children: [
          // College icon
          Container(
            width: 40,
            height: 40,

            decoration: BoxDecoration(
              shape: BoxShape.circle,

              color: AppPalette.primaryBlue.withValues(alpha: 0.12),
            ),

            child: const Icon(
              Icons.school_rounded,
              size: 22,
              color: AppPalette.primaryBlue,
            ),
          ),

          const SizedBox(width: 12),

          // College name and code
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              mainAxisSize: MainAxisSize.min,

              children: [
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,

                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppPalette.authTextPrimaryColor,
                  ),
                ),

                if (code.isNotEmpty) ...[
                  const SizedBox(height: 3),

                  Text(
                    'College Code: $code',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,

                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppPalette.authTextSecondaryColor,
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(width: 8),
        ],
      ),
    );
  }
}

class _ContinueLearningCard extends StatelessWidget {
  const _ContinueLearningCard({required this.onBrowse});

  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppPalette.primaryButtonGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: _cardShadow(),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Continue Learning',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppPalette.white.withValues(alpha: 0.85),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'No Classes in progress',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppPalette.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Start a course and pick up where you left off.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppPalette.white.withValues(alpha: 0.8),
                  ),
                ),
                const SizedBox(height: 14),
                Material(
                  color: AppPalette.white,
                  shape: const StadiumBorder(),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: onBrowse,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 8,
                      ),
                      child: Text(
                        'Browse Classes',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppPalette.primaryBlue,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 78,
            height: 78,
            decoration: BoxDecoration(
              color: AppPalette.overlayWhite20,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(
              Icons.view_in_ar_rounded,
              size: 42,
              color: AppPalette.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.onViewAll});

  final String title;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppPalette.authTextPrimaryColor,
            ),
          ),
        ),
        InkWell(
          onTap: onViewAll,
          borderRadius: BorderRadius.circular(8),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Text(
              'View all',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppPalette.primaryBlue,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppPalette.authCardSurfaceColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: _cardShadow(),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppPalette.primaryBlue.withValues(alpha: 0.10),
            ),
            child: Icon(icon, color: AppPalette.primaryBlue, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppPalette.authTextPrimaryColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppPalette.authTextSecondaryColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
