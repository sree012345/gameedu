import 'package:flutter/material.dart';
import 'package:game_edu/common/theme/app_palette.dart';

import 'class_card.dart';

/// Shared small widgets of the class page.
/// Put this file in: presentation/widgets/lesson_widgets.dart

class LessonSectionTitle extends StatelessWidget {
  const LessonSectionTitle({super.key, required this.title, this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppPalette.authTextPrimaryColor,
            ),
          ),
        ),
        if (trailing != null)
          Text(
            trailing!,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppPalette.authTextSecondaryColor,
            ),
          ),
      ],
    );
  }
}

class LessonInfoCard extends StatelessWidget {
  const LessonInfoCard({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.isError = false,
    this.isSuccess = false,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final bool isError;
  final bool isSuccess;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final iconColor = isSuccess
        ? AppPalette.successColor
        : AppPalette.primaryBlue;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppPalette.authCardSurfaceColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: classCardShadow(),
      ),
      child: Column(
        children: [
          Icon(icon, size: 40, color: iconColor),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: isError
                  ? AppPalette.errorText
                  : AppPalette.authTextPrimaryColor,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: AppPalette.authTextSecondaryColor,
              ),
            ),
          ],
          if (actionLabel != null)
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ),
    );
  }
}

class LessonPrimaryButton extends StatelessWidget {
  const LessonPrimaryButton({
    super.key,
    required this.label,
    required this.enabled,
    required this.onTap,
    this.loading = false,
    this.trailingIcon,
  });

  final String label;
  final bool enabled;
  final bool loading;
  final VoidCallback onTap;
  final IconData? trailingIcon;

  @override
  Widget build(BuildContext context) {
    final textColor = enabled
        ? AppPalette.white
        : AppPalette.authTextSecondaryColor;

    return Material(
      color: enabled
          ? AppPalette.primaryBlue
          : AppPalette.inputBorderColor.withValues(alpha: 0.6),
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: enabled && !loading ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 16),
          child: Center(
            child: loading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: AppPalette.white,
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: textColor,
                          ),
                        ),
                      ),
                      if (trailingIcon != null) ...[
                        const SizedBox(width: 8),
                        Icon(trailingIcon, size: 20, color: textColor),
                      ],
                    ],
                  ),
          ),
        ),
      ),
    );
  }
} 