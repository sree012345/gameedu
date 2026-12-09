import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:game_edu/common/theme/app_palette.dart';
import 'package:game_edu/core/widgets/popup/base_dialog.dart';
import 'package:game_edu/student_module/classes/bloc/classes_bloc.dart';
import 'package:game_edu/student_module/classes/models/class_item.dart';


/// Registration popup (built on [BaseDialog]).
/// Needs a [ClassesBloc] above [context].
Future<void> showClassRegisterDialog(BuildContext context, ClassItem item) {
  final bloc = context.read<ClassesBloc>()
    ..add(const ClassesRegisterErrorCleared());

  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => BlocProvider.value(
      value: bloc,
      child: _RegisterDialog(item: item),
    ),
  );
}

class _RegisterDialog extends StatelessWidget {
  const _RegisterDialog({required this.item});

  final ClassItem item;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ClassesBloc, ClassesState>(
      // Registered -> close the popup, the card now shows "View Details".
      listenWhen: (p, c) =>
          !p.isRegistered(item.id) && c.isRegistered(item.id),
      listener: (context, state) {
        final messenger = ScaffoldMessenger.of(context);
        Navigator.of(context).pop();
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(content: Text('You are registered for this class.')),
          );
      },
      builder: (context, state) {
        final bloc = context.read<ClassesBloc>();

        return BaseDialog(
          title: 'Register for class',
          actionLabel: 'Register',
          isBusy: state.registeringId == item.id,
          errorText: state.registerError,
          onClose: () {
            bloc.add(const ClassesRegisterErrorCleared());
            Navigator.of(context).pop();
          },
          onAction: () => bloc.add(ClassesRegisterRequested(item)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── class summary ──
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppPalette.infoSurfaceColor,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppPalette.authTextPrimaryColor,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (item.mentorName.isNotEmpty)
                      _InfoRow(Icons.person_outline_rounded, item.mentorName),
                    _InfoRow(
                      Icons.calendar_today_outlined,
                      _date(item.startsAt),
                    ),
                    _InfoRow(
                      Icons.schedule_rounded,
                      '${_time(item.startsAt)} - ${_time(item.endsAt)}',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'After registering you can view the class details. '
                'You can enter only when the class is live.',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: AppPalette.authTextSecondaryColor,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppPalette.primaryBlue),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppPalette.authTextPrimaryColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// "Tue, 8 Dec 2026"
String _date(DateTime value) {
  final d = value.toLocal();
  return '${_weekdays[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]} ${d.year}';
}

/// "6:30 PM"
String _time(DateTime value) {
  final d = value.toLocal();
  final hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final minute = d.minute.toString().padLeft(2, '0');
  return '$hour:$minute ${d.hour >= 12 ? 'PM' : 'AM'}';
}