import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:game_edu/common/theme/app_palette.dart';
import 'package:game_edu/core/widgets/base/base_dropdown.dart';
import 'package:game_edu/core/widgets/base/base_textfield.dart';
import 'package:game_edu/core/widgets/popup/base_dialog.dart';

import '../bloc/faculty_bloc.dart';
import '../bloc/faculty_event.dart';
import '../bloc/faculty_state.dart';

/// One popup for both create and edit.
class FacultyFormDialog extends StatelessWidget {
  const FacultyFormDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<FacultyBloc, FacultyState>(
      listenWhen: (previous, current) =>
          previous.formStatus != current.formStatus &&
          current.formStatus == FacultyFormStatus.saved,
      listener: (context, state) => Navigator.of(context).pop(),
      builder: (context, state) {
        final bloc = context.read<FacultyBloc>();
        final enabled = state.formStatus == FacultyFormStatus.editing;

        Widget text(
          FacultyField field,
          String label,
          IconData icon, {
          TextInputType keyboard = TextInputType.text,
          bool readOnly = false,
          bool isPassword = false,
        }) {
          return _Labelled(
            label: label,
            child: _FacultyTextField(
              // A new key reloads the value when another form is opened.
              key: ValueKey('${state.formSession}-${field.name}'),
              initialValue: state.form[field],
              hintText: 'Enter ${label.toLowerCase()}',
              errorText: state.fieldErrors[field],
              icon: icon,
              keyboardType: keyboard,
              enabled: enabled,
              readOnly: readOnly,
              isPassword: isPassword,
              onChanged: (value) =>
                  bloc.add(FacultyFieldChanged(field, value)),
            ),
          );
        }

        Widget collegeDropdown() {
          // BaseDropdown works with strings, so map each label to its ID.
          // Repeated names get a number so that each stays selectable.
          final ids = <String, String>{};
          for (final college in state.colleges) {
            var name = college.name;
            for (var n = 2; ids.containsKey(name); n++) {
              name = '${college.name} ($n)';
            }
            ids[name] = college.id;
          }
          String? selected;
          for (final entry in ids.entries) {
            if (entry.value == state.form[FacultyField.collegeId]) {
              selected = entry.key;
            }
          }

          return _Labelled(
            label: 'College',
            child: BaseDropdown(
              items: ids.keys.toList(),
              selectedValue: selected,
              hintText: 'Select college',
              errorText: state.fieldErrors[FacultyField.collegeId],
              errorMaxLines: 2,
              enabled: enabled,
              prefixIcon: const Icon(
                Icons.school_outlined,
                color: AppPalette.inputIconColor,
              ),
              onChanged: (name) {
                final id = ids[name];
                if (id != null) {
                  bloc.add(FacultyFieldChanged(FacultyField.collegeId, id));
                }
              },
            ),
          );
        }

        return BaseDialog(
          title: state.isEditing ? 'Edit Faculty' : 'Add Faculty',
          actionLabel: state.isEditing ? 'Save Changes' : 'Create Faculty',
          isLoading: state.optionsLoading,
          isBusy: state.isSaving,
          errorText: state.formError,
          onAction: enabled && !state.optionsLoading
              ? () => bloc.add(const FacultyFormSubmitted())
              : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              text(FacultyField.fullName, 'Full name', Icons.person_outline),
              text(
                FacultyField.email,
                'Email',
                Icons.email_outlined,
                keyboard: TextInputType.emailAddress,
                readOnly: state.isEditing,
              ),
              if (!state.isEditing)
                text(
                  FacultyField.password,
                  'Password',
                  Icons.lock_outline,
                  keyboard: TextInputType.visiblePassword,
                  isPassword: true,
                ),
              text(
                FacultyField.phone,
                'Phone',
                Icons.phone_outlined,
                keyboard: TextInputType.phone,
              ),
              if (state.optionsFailed)
                TextButton.icon(
                  onPressed: () => bloc.add(const FacultyOptionsRetried()),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Could not load colleges. Retry'),
                ),
              collegeDropdown(),
              text(FacultyField.department, 'Department',
                  Icons.apartment_outlined),
              text(FacultyField.designation, 'Designation',
                  Icons.badge_outlined),
            ],
          ),
        );
      },
    );
  }
}

class _Labelled extends StatelessWidget {
  const _Labelled({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppPalette.authTextPrimaryColor,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }
}

/// Holds the controller that BaseTextfield needs to show a saved value.
class _FacultyTextField extends StatefulWidget {
  const _FacultyTextField({
    super.key,
    required this.initialValue,
    required this.hintText,
    required this.errorText,
    required this.icon,
    required this.keyboardType,
    required this.enabled,
    required this.readOnly,
    required this.isPassword,
    required this.onChanged,
  });

  final String initialValue;
  final String hintText;
  final String? errorText;
  final IconData icon;
  final TextInputType keyboardType;
  final bool enabled;
  final bool readOnly;
  final bool isPassword;
  final ValueChanged<String> onChanged;

  @override
  State<_FacultyTextField> createState() => _FacultyTextFieldState();
}

class _FacultyTextFieldState extends State<_FacultyTextField> {
  late final _controller = TextEditingController(text: widget.initialValue);

  bool _hidden = true;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final error = widget.errorText;
    final errorColor = error == null ? null : AppPalette.errorBorderColor;
    final note = error ??
        (widget.readOnly ? 'Login email cannot be changed.' : null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The message is drawn below, because BaseTextfield's rounded
        // clipping can cut off its own errorText.
        BaseTextfield(
          controller: _controller,
          hintText: widget.hintText,
          prefixIcon: Icon(widget.icon, color: AppPalette.inputIconColor),
          keyboardType: widget.keyboardType,
          textInputAction: TextInputAction.next,
          enabled: widget.enabled,
          readOnly: widget.readOnly,
          obscureText: widget.isPassword && _hidden,
          isSuffixIcon: widget.isPassword,
          suffixIcon: _hidden ? Icons.visibility_off : Icons.visibility,
          suffixIconConstraints:
              const BoxConstraints(minWidth: 48, minHeight: 48),
          onSuffixIconTapped: () => setState(() => _hidden = !_hidden),
          borderColor: errorColor,
          focusedBorderColor: errorColor,
          onChanged: widget.onChanged,
        ),
        if (note != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: Text(
              note,
              style: TextStyle(
                fontSize: 12,
                color: error == null
                    ? AppPalette.authTextSecondaryColor
                    : AppPalette.errorText,
              ),
            ),
          ),
      ],
    );
  }
}