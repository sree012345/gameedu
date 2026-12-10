import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:game_edu/common/theme/app_palette.dart';

import 'package:game_edu/student_module/auth/data/college_model.dart';
import 'package:game_edu/core/widgets/base/base_dropdown.dart';

import '../../bloc/create_profile_bloc.dart';
import '../../constants/profile_constants.dart';
import '../widgets/profile_widgets.dart';

class CollegeDetailsStep extends StatelessWidget {
  const CollegeDetailsStep({
    super.key,
    required this.state,
    required this.collegeController,
    required this.departmentController,
    required this.studentIdController,
  });

  final CreateProfileState state;

  final TextEditingController collegeController;
  final TextEditingController departmentController;
  final TextEditingController studentIdController;

  static String _yearLabel(int y) => switch (y) {
    1 => '1st Year',
    2 => '2nd Year',
    3 => '3rd Year',
    _ => '${y}th Year',
  };

  // ─────────────────────────────────────
  // Prepare unique dropdown items
  // ─────────────────────────────────────

  Map<String, CollegeModel> _collegeOptions() {
    final options = <String, CollegeModel>{};

    for (final college in state.colleges) {
      final sameNameCount = state.colleges.where(
        (item) => item.name == college.name,
      ).length;

      String label = college.name;

      // Handle colleges having the same name.
      if (sameNameCount > 1) {
        label = '${college.name} (${college.code})';
      }

      // Handle identical name and code.
      if (options.containsKey(label)) {
        label = '$label - ${college.id}';
      }

      options[label] = college;
    }

    return options;
  }

  // ─────────────────────────────────────
  // Find selected dropdown value
  // ─────────────────────────────────────

  String? _selectedValue(
    Map<String, CollegeModel> options,
  ) {
    for (final entry in options.entries) {
      if (entry.value.id == state.collegeId) {
        return entry.key;
      }
    }

    return null;
  }

  // ─────────────────────────────────────
  // College dropdown
  // ─────────────────────────────────────

Widget _buildCollegeDropdown(BuildContext context) {
  final bloc = context.read<CreateProfileBloc>();

  final options = _collegeOptions();
  final selectedValue = _selectedValue(options);

  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const ProfileLabel('College'),

      const SizedBox(height: 10),

      SizedBox(
        width: double.infinity,
        child: BaseDropdown(
  items: options.keys.toList(),
  selectedValue: selectedValue,

  hintText: state.isCollegesLoading
      ? 'Loading colleges...'
      : 'Select your college',

  enabled: !state.isSaving &&
      !state.isCollegesLoading &&
      state.collegesError == null,

  prefixIcon: const Icon(
    Icons.school_outlined,
    color: AppPalette.inputIconColor,
  ),

  errorText: state.collegeError,

  overlayHeight: 300,
  overlayBorderRadius: 28,
  overlayOffset: const Offset(-32, -6),

  onChanged: (value) {
    if (value == null) return;

    final college = options[value];

    if (college == null) return;

    collegeController.text = college.name;

    bloc.add(
      ProfileCollegeChanged(college),
    );
  },
)
      ),

      if (state.collegesError != null) ...[
        const SizedBox(height: 6),

        ProfileErrorText(
          state.collegesError!,
        ),

        TextButton(
          onPressed: state.isSaving
              ? null
              : () {
                  bloc.add(
                    const ProfileCollegesRequested(),
                  );
                },
          child: const Text('Retry'),
        ),
      ],
    ],
  );
}

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<CreateProfileBloc>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ProfileTitle(
          title: 'Your college details',
          subtitle:
              'Confirm your college and student details',
        ),

        const SizedBox(height: 20),

        // ─────────────────────────────
        // College dropdown
        // ─────────────────────────────

        _buildCollegeDropdown(context),

        const SizedBox(height: 16),

        // ─────────────────────────────
        // Department
        // ─────────────────────────────

        ProfileTextField(
          label: 'Department',
          hint: 'e.g. Computer Science & Engg.',
          prefixIcon: Icons.menu_book_outlined,
          controller: departmentController,
          textInputAction: TextInputAction.next,

          inputFormatters: [
            LengthLimitingTextInputFormatter(
              ProfileConstants.departmentMaxLength,
            ),
          ],

          errorText: state.departmentError,

          onChanged: (value) {
            bloc.add(
              ProfileDepartmentChanged(value),
            );
          },
        ),

        const SizedBox(height: 16),

        // ─────────────────────────────
        // Year of study
        // ─────────────────────────────

        const ProfileLabel('Year of Study'),

        const SizedBox(height: 10),

        Row(
          children: [
            for (
              int i = 0;
              i < ProfileConstants.years.length;
              i++
            ) ...[
              if (i > 0)
                const SizedBox(width: 8),

              Expanded(
                child: ProfileChoicePill(
                  label: _yearLabel(
                    ProfileConstants.years[i],
                  ),

                  selected: state.yearOfStudy ==
                      ProfileConstants.years[i],

                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 12,
                  ),

                  onTap: () {
                    bloc.add(
                      ProfileYearSelected(
                        ProfileConstants.years[i],
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        ),

        if (state.yearError != null)
          ProfileErrorText(
            state.yearError!,
          ),

        const SizedBox(height: 16),

        // ─────────────────────────────
        // Student ID
        // ─────────────────────────────

        ProfileTextField(
          label: 'Student ID',
          hint: 'Enter your student ID',
          prefixIcon: Icons.assignment_outlined,
          controller: studentIdController,
          textInputAction: TextInputAction.done,

          inputFormatters: [
            FilteringTextInputFormatter.allow(
              RegExp(r'[A-Za-z0-9\-/]'),
            ),

            LengthLimitingTextInputFormatter(
              ProfileConstants.studentIdMaxLength,
            ),
          ],

          errorText: state.studentIdError,

          onChanged: (value) {
            bloc.add(
              ProfileStudentIdChanged(value),
            );
          },

          onSubmitted: (_) {
            FocusScope.of(context).unfocus();
          },
        ),
      ],
    );
  }
}