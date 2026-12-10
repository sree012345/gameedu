import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:game_edu/common/theme/app_palette.dart';
import 'package:game_edu/core/widgets/base/base_textfield.dart';
import 'package:game_edu/student_module/auth/data/college_model.dart';

import '../../bloc/auth_bloc.dart';

Future<CollegeModel?> showCollegePickerSheet(
  BuildContext context, {
  String? selected,
}) {
  final bloc = context.read<AuthBloc>();

  bloc.add(const CollegesRequested());

  return showModalBottomSheet<CollegeModel>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppPalette.transparentColor,
    builder: (_) => BlocProvider.value(
      value: bloc,
      child: _CollegePickerSheet(
        selected: selected,
      ),
    ),
  );
}

class _CollegePickerSheet extends StatefulWidget {
  const _CollegePickerSheet({
    this.selected,
  });

  final String? selected;

  @override
  State<_CollegePickerSheet> createState() =>
      _CollegePickerSheetState();
}

class _CollegePickerSheetState
    extends State<_CollegePickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Container(
        height: MediaQuery.sizeOf(context).height * 0.7,
        padding: const EdgeInsets.fromLTRB(
          20,
          12,
          20,
          0,
        ),
        decoration: const BoxDecoration(
          color: AppPalette.authCardSurfaceColor,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(28),
          ),
        ),
        child: Column(
          children: [
            Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: AppPalette.inputBorderColor,
                borderRadius: BorderRadius.circular(3),
              ),
            ),

            const SizedBox(height: 16),

            const Text(
              'Select your college',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppPalette.authTextPrimaryColor,
              ),
            ),

            const SizedBox(height: 14),

            BaseTextfield(
              hintText: 'Search college',
              onChanged: (value) {
                setState(() {
                  _query = value;
                });
              },
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppPalette.inputIconColor,
              ),
            ),

            const SizedBox(height: 8),

            Expanded(
              child: BlocBuilder<AuthBloc, AuthState>(
                buildWhen: (previous, current) {
                  return previous.colleges !=
                          current.colleges ||
                      previous.collegesStatus !=
                          current.collegesStatus ||
                      previous.collegesError !=
                          current.collegesError;
                },
                builder: (context, state) {
                  return _List(
                    state: state,
                    query: _query,
                    selected: widget.selected,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _List extends StatelessWidget {
  const _List({
    required this.state,
    required this.query,
    required this.selected,
  });

  final AuthState state;
  final String query;

  /// Selected college document ID.
  final String? selected;

  @override
  Widget build(BuildContext context) {
    // Loading

    if (state.collegesStatus == CollegesStatus.loading ||
        state.collegesStatus == CollegesStatus.idle) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    // Error

    if (state.collegesStatus == CollegesStatus.failure) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              state.collegesError ??
                  'Could not load colleges',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                color: AppPalette.errorText,
              ),
            ),

            const SizedBox(height: 8),

            TextButton(
              onPressed: () {
                context.read<AuthBloc>().add(
                  const CollegesRequested(),
                );
              },
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    // Search

    final q = query.trim().toLowerCase();

    final colleges = [
      for (final college in state.colleges)
        if (q.isEmpty ||
            college.name.toLowerCase().contains(q) ||
            college.code.toLowerCase().contains(q) ||
            college.city.toLowerCase().contains(q))
          college,
    ];

    // Empty

    if (colleges.isEmpty) {
      return Center(
        child: Text(
          state.colleges.isEmpty
              ? 'No colleges added yet'
              : 'No colleges found',
          style: const TextStyle(
            color: AppPalette.authTextSecondaryColor,
          ),
        ),
      );
    }

    // College listing

    return ListView.separated(
      keyboardDismissBehavior:
          ScrollViewKeyboardDismissBehavior.onDrag,
      itemCount: colleges.length,
      separatorBuilder: (_, __) => const Divider(
        height: 1,
        color: AppPalette.authDividerColor,
      ),
      itemBuilder: (context, index) {
        final college = colleges[index];

        // Compare college ID instead of name.
        final isSelected = college.id == selected;

        return ListTile(
          contentPadding: EdgeInsets.zero,

          leading: const Icon(
            Icons.school_outlined,
            color: AppPalette.primaryBlue,
          ),

          title: Text(
            college.name,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppPalette.authTextPrimaryColor,
            ),
          ),

          subtitle: college.subtitle.isEmpty
              ? null
              : Text(
                  college.subtitle,
                  style: const TextStyle(
                    fontSize: 13,
                    color:
                        AppPalette.authTextSecondaryColor,
                  ),
                ),

          trailing: isSelected
              ? const Icon(
                  Icons.check_circle_rounded,
                  color: AppPalette.successColor,
                )
              : null,

          onTap: () {
            Navigator.of(context).pop(college);
          },
        );
      },
    );
  }
}