import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_edu/common/theme/app_palette.dart';

import '../../models/class_item.dart';
import 'class_formatters.dart';

List<BoxShadow> classCardShadow() => [
      BoxShadow(
        color: AppPalette.buttonShadowColor.withValues(alpha: 0.7),
        blurRadius: 14,
        offset: const Offset(0, 5),
      ),
    ];

class ClassThumbTile extends StatelessWidget {
  const ClassThumbTile({
    super.key,
    required this.thumbnailKey,
    this.size = 92,
  });

  final String thumbnailKey;
  final double size;

  @override
  Widget build(BuildContext context) {
    final key = thumbnailKey.trim();
    final thumb = ClassThumbnails.of(key);
    final uri = Uri.tryParse(key);

    final hasImageUrl = uri != null &&
        (uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.host.isNotEmpty;

    final fallback = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: thumb.colors),
      ),
      child: Icon(
        thumb.icon,
        color: AppPalette.white,
        size: size * 0.46,
      ),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.24),
      child: SizedBox.square(
        dimension: size,
        child: hasImageUrl
            ? Image.network(
                key,
                fit: BoxFit.cover,
                errorBuilder: (_, error, stackTrace) => fallback,
              )
            : fallback,
      ),
    );
  }
}

class ClassCard extends StatefulWidget {
  const ClassCard({
    super.key,
    required this.item,
    required this.registered,
    required this.onRegister,
    required this.onView,
  });

  final ClassItem item;

  /// The student already registered for this class.
  final bool registered;

  /// Opens the registration popup.
  final VoidCallback onRegister;

  /// Opens class details for a registered student at any class stage.
  final VoidCallback onView;

  @override
  State<ClassCard> createState() => _ClassCardState();
}

class _ClassCardState extends State<ClassCard> with WidgetsBindingObserver {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _syncTimer();
  }

  @override
  void didUpdateWidget(covariant ClassCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncTimer();
  }

  void _syncTimer() {
    if (!DateTime.now().isBefore(widget.item.endsAt)) {
      _timer?.cancel();
      _timer = null;
      return;
    }

    _timer ??= Timer.periodic(const Duration(seconds: 1), (_) {
      _syncTimer();
      setState(() {});
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncTimer();
      setState(() {});
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Widget _action() {
    if (widget.registered) {
      return _ActionButton(
        label: 'View Details',
        icon: Icons.arrow_forward_rounded,
        onPressed: widget.onView,
      );
    }

    return _ActionButton(
      label: 'Register',
      icon: Icons.how_to_reg_rounded,
      onPressed: widget.onRegister,
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final now = DateTime.now();
    final status = item.statusAt(now);

    final showCollege = !item.isGeneral && item.college != null;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppPalette.authCardSurfaceColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppPalette.inputBorderColor, width: 1),
        boxShadow: classCardShadow(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header: thumbnail + title + status ──
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              ClassThumbTile(thumbnailKey: item.thumbnailKey, size: 60),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        height: 1.25,
                        fontWeight: FontWeight.w800,
                        color: AppPalette.authTextPrimaryColor,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _StatusBadge(status: status),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // ── Info panel ──
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppPalette.infoSurfaceColor,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                _InfoRow(
                  icon: Icons.calendar_today_rounded,
                  text: '${formatDate(item.startsAt)}'
                      '  ·  ${formatTime(item.startsAt)} IST',
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _InfoRow(
                        icon: Icons.schedule_rounded,
                        text: formatDuration(item.duration),
                      ),
                    ),
                    Expanded(
                      child: _InfoRow(
                        icon: Icons.menu_book_rounded,
                        text: '${item.classCount?.toString() ?? '—'} Classes',
                      ),
                    ),
                  ],
                ),
                if (showCollege) ...[
                  const SizedBox(height: 10),
                  _InfoRow(
                    icon: Icons.school_rounded,
                    text: '${item.college} only',
                  ),
                ],
              ],
            ),
          ),

          // ── Countdown ──
          if (status == ClassStatus.upcoming)
            _CountdownBanner(
              label: 'Starts in',
              value: formatCountdown(item.startsAt.difference(now)),
              color: AppPalette.primaryBlue,
            ),
          if (status == ClassStatus.live)
            _CountdownBanner(
              label: 'Ends in',
              value: formatCountdown(item.endsAt.difference(now)),
              color: AppPalette.errorText,
            ),

          const SizedBox(height: 14),

          // ── Footer: topic chip + action ──
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: item.topicLabel.isNotEmpty
                      ? _TopicChip(label: item.topicLabel)
                      : const SizedBox.shrink(),
                ),
              ),
              const SizedBox(width: 8),
              _action(),
            ],
          ),
        ],
      ),
    );
  }
}

/// Register or open class details.
class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;

  /// Null = disabled.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: AppPalette.primaryBlue,
        foregroundColor: AppPalette.authButtonTextColor,
        disabledBackgroundColor: AppPalette.inputBorderColor,
        disabledForegroundColor: AppPalette.authTextSecondaryColor,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        textStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          const SizedBox(width: 6),
          Icon(icon, size: 16),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final ClassStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      ClassStatus.upcoming => ('Upcoming', AppPalette.primaryBlue),
      ClassStatus.live => ('LIVE', AppPalette.errorText),
      ClassStatus.ended => ('Past', AppPalette.authTextSecondaryColor),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppPalette.inputIconColor),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppPalette.authTextPrimaryColor,
            ),
          ),
        ),
      ],
    );
  }
}

class _CountdownBanner extends StatelessWidget {
  const _CountdownBanner({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(Icons.timer_outlined, size: 18, color: color),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppPalette.authTextSecondaryColor,
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _TopicChip extends StatelessWidget {
  const _TopicChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: AppPalette.primaryBlue.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: AppPalette.primaryBlue,
        ),
      ),
    );
  }
}