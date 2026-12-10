import 'package:flutter/material.dart';
import 'package:game_edu/common/theme/app_palette.dart';
import 'package:game_edu/core/widgets/popup/base_dialog.dart';
import 'package:game_edu/student_module/auth/data/user_model.dart';

import '../service/student_listing_service.dart';

/// Popup listing the classes one student has registered for.
class RegisteredClassesDialog extends StatefulWidget {
  const RegisteredClassesDialog({
    super.key,
    required this.student,
    required this.load,
  });

  final UserModel student;
  final Future<List<RegisteredClass>> Function() load;

  @override
  State<RegisteredClassesDialog> createState() =>
      _RegisteredClassesDialogState();
}

class _RegisteredClassesDialogState extends State<RegisteredClassesDialog> {
  // Created once, so a rebuild does not read Firestore again.
  late final Future<List<RegisteredClass>> _future = widget.load();

  @override
  Widget build(BuildContext context) {
    final name = widget.student.fullName.trim();

    return FutureBuilder<List<RegisteredClass>>(
      future: _future,
      builder: (context, snapshot) {
        final loading = snapshot.connectionState != ConnectionState.done;
        final error = snapshot.error;
        final classes = snapshot.data ?? const <RegisteredClass>[];

        return BaseDialog(
          title: 'Registered classes',
          actionLabel: 'Done',
          onAction: () => Navigator.of(context).pop(),
          isLoading: loading,
          errorText: error == null
              ? null
              : error is StudentListingFailure
                  ? error.message
                  : 'Could not load classes.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                name.isEmpty ? 'Unnamed student' : name,
                style: const TextStyle(
                  color: AppPalette.authTextSecondaryColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              if (!loading && error == null && classes.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    'No registered classes.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppPalette.authTextSecondaryColor),
                  ),
                ),
              // BaseDialog already scrolls, so no ListView here.
              for (final item in classes) _ClassTile(item: item),
            ],
          ),
        );
      },
    );
  }
}

class _ClassTile extends StatelessWidget {
  const _ClassTile({required this.item});

  final RegisteredClass item;

  String _schedule(BuildContext context) {
    final start = item.startsAt;
    if (start == null) return 'Schedule not available';

    final l = MaterialLocalizations.of(context);
    String time(DateTime d) => l.formatTimeOfDay(TimeOfDay.fromDateTime(d));

    final end = item.endsAt;
    final range = end == null ? time(start) : '${time(start)} - ${time(end)}';
    return '${l.formatMediumDate(start)}, $range';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppPalette.infoSurfaceColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.menu_book_rounded, color: AppPalette.primaryBlue),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: const TextStyle(
                    color: AppPalette.authTextPrimaryColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _schedule(context),
                  style: const TextStyle(
                    color: AppPalette.authTextSecondaryColor,
                    fontSize: 13,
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