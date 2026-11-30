import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:game_edu/common/theme/app_palette.dart';
import 'package:game_edu/core/widgets/base/base_textfield.dart';
import 'package:game_edu/core/widgets/buttons/medium_button.dart';
import 'package:game_edu/student_module/classes/presentation/widgets/gradient_header.dart';

import '../bloc/contact_bloc.dart';

/// "Contact Us": subject + message -> saved in Firestore.
///
///   Navigator.of(context).push(
///     MaterialPageRoute(builder: (_) => const ContactUsPage()));
class ContactUsPage extends StatelessWidget {
  const ContactUsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ContactBloc>(
      create: (_) => ContactBloc(),
      child: const _ContactView(),
    );
  }
}

class _ContactView extends StatefulWidget {
  const _ContactView();

  @override
  State<_ContactView> createState() => _ContactViewState();
}

class _ContactViewState extends State<_ContactView> {
  final TextEditingController _subject = TextEditingController();
  final TextEditingController _message = TextEditingController();

  @override
  void dispose() {
    _subject.dispose();
    _message.dispose();
    super.dispose();
  }

  void _toast(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppPalette.authTextPrimaryColor,
        ),
      );
  }

  void _send() {
    FocusScope.of(context).unfocus();
    context.read<ContactBloc>().add(
      ContactSubmitted(subject: _subject.text, message: _message.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ContactBloc, ContactState>(
      listenWhen: (p, c) =>
          (c.message != null && p.message != c.message) ||
          (p.status != c.status && c.status == ContactStatus.success),
      listener: (context, state) {
        if (state.message != null) _toast(state.message!);

        if (state.status == ContactStatus.success) {
          _toast('Message sent. We will get back to you soon.');
          Navigator.of(context).pop(true);
        }
      },
      builder: (context, state) {
        final bottom = MediaQuery.of(context).padding.bottom;

        return Scaffold(
          backgroundColor: AppPalette.authCardSurfaceColor,
          body: Column(
            children: [
              GradientHeader(
                title: 'Contact Us',
                onBack: () => Navigator.of(context).maybePop(),
              ),
              Expanded(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.fromLTRB(20, 40, 20, 24 + bottom),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 76,
                          height: 76,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppPalette.primaryBlue,
                          ),
                          child: const Icon(
                            Icons.mail_outline_rounded,
                            size: 38,
                            color: AppPalette.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'How can we help?',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 34,
                          height: 1.1,
                          fontWeight: FontWeight.w800,
                          color: AppPalette.authTextPrimaryColor,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Have a question? Send us a message.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 17,
                          color: AppPalette.authTextPrimaryColor,
                        ),
                      ),
                      const SizedBox(height: 34),
                      const _Label('Subject'),
                      const SizedBox(height: 8),
                      _Field(
                        controller: _subject,
                        hint: 'Enter subject',
                        error: state.subjectError,
                        enabled: !state.sending,
                        maxLength: 150,
                        textInputAction: TextInputAction.next,
                        onChanged: (_) => context.read<ContactBloc>().add(
                          const ContactSubjectChanged(),
                        ),
                      ),
                      const SizedBox(height: 22),
                      const _Label('Message'),
                      const SizedBox(height: 8),
                      _Field(
                        controller: _message,
                        hint: 'Write your message',
                        error: state.messageError,
                        enabled: !state.sending,
                        maxLength: 2000,
                        minLines: 6,
                        maxLines: 10,
                        keyboardType: TextInputType.multiline,
                        textInputAction: TextInputAction.newline,
                        onChanged: (_) => context.read<ContactBloc>().add(
                          const ContactMessageChanged(),
                        ),
                      ),
                      const SizedBox(height: 26),
                      MediumButton( text: 'Send Message', onPressed:_send ,isLoading: state.sending,),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.w800,
        color: AppPalette.authTextPrimaryColor,
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.hint,
    required this.onChanged,
    required this.enabled,
    required this.maxLength,
    this.error,
    this.minLines = 1,
    this.maxLines = 1,
    this.keyboardType,
    this.textInputAction,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  final bool enabled;
  final int maxLength;
  final String? error;
  final int minLines;
  final int maxLines;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;

  @override
  Widget build(BuildContext context) {
    final hasError = error != null && error!.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BaseTextfield(
          controller: controller,
          onChanged: onChanged,
          enabled: enabled,
          minLines: minLines,
          hintText: hint,
          maxLines: maxLines,
          maxLength: maxLength,
          keyboardType: keyboardType ??
              (maxLines > 1 ? TextInputType.multiline : TextInputType.text),
          textInputAction: textInputAction,
          // If BaseTextfield has a hint parameter, add it here, e.g.
          // hintText: hint,
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Text(
              error!,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.red,
              ),
            ),
          ),
      ],
    );
  }
}