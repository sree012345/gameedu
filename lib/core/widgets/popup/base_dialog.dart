import 'package:flutter/material.dart';
import 'package:game_edu/common/theme/app_palette.dart';

/// Common popup: title, scrollable content and a pinned action button.
///
/// Built on [Dialog], not AlertDialog, because BaseDropdown uses a
/// LayoutBuilder, which AlertDialog cannot measure.
class BaseDialog extends StatelessWidget {
  const BaseDialog({
    super.key,
    required this.title,
    required this.child,
    required this.actionLabel,
    required this.onAction,
    this.onClose,
    this.errorText,
    this.isLoading = false,
    this.isBusy = false,
    this.maxWidth = 480,
  });

  final String title;
  final Widget child;
  final String actionLabel;

  /// Null disables the button.
  final VoidCallback? onAction;

  /// Defaults to closing the popup.
  final VoidCallback? onClose;
  final String? errorText;

  /// Shows a progress bar under the title.
  final bool isLoading;

  /// Shows a spinner in the button and blocks closing.
  final bool isBusy;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final close = onClose ?? () => Navigator.of(context).pop();

    return PopScope(
      canPop: !isBusy,
      child: Dialog(
        backgroundColor: AppPalette.authCardSurfaceColor,
        insetPadding: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 10, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          color: AppPalette.authTextPrimaryColor,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      color: AppPalette.authTextSecondaryColor,
                      onPressed: isBusy ? null : close,
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              if (isLoading)
                const LinearProgressIndicator(color: AppPalette.primaryBlue),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: child,
                ),
              ),
              if (errorText != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: Text(
                    errorText!,
                    style: const TextStyle(color: AppPalette.errorText),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    backgroundColor: AppPalette.primaryBlue,
                    foregroundColor: AppPalette.authButtonTextColor,
                    disabledBackgroundColor: AppPalette.authDisabledColor,
                    shape: const StadiumBorder(),
                  ),
                  onPressed: isBusy ? null : onAction,
                  child: isBusy
                      ? const SizedBox.square(
                          dimension: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppPalette.white,
                          ),
                        )
                      : Text(actionLabel),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}