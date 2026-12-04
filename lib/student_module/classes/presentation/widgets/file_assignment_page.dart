import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:game_edu/common/theme/app_palette.dart';
import 'package:game_edu/student_module/classes/bloc/submission_bloc.dart';
import 'package:game_edu/student_module/classes/models/lesson.dart';
import 'package:game_edu/student_module/classes/models/submission_model.dart';
import 'package:game_edu/student_module/classes/presentation/widgets/file_actions.dart';
import 'package:game_edu/student_module/classes/presentation/widgets/gradient_header.dart';
import 'package:game_edu/student_module/classes/presentation/widgets/lesson_widgets.dart';
import 'package:game_edu/student_module/classes/presentation/widgets/study_notes_section.dart';
import 'package:game_edu/student_module/classes/presentation/widgets/submission_status.dart';

const int _maxBytes = 20 * 1024 * 1024;

const List<String> _allowedExtensions = [
  'pdf', 'doc', 'docx', 'ppt', 'pptx', 'xls', 'xlsx',
  'txt', 'zip', 'jpg', 'jpeg', 'png',
];

const _headingStyle = TextStyle(
  color: AppPalette.authTextPrimaryColor,
  fontSize: 18,
  fontWeight: FontWeight.w700,
);

const _bodyStyle = TextStyle(
  color: AppPalette.authTextPrimaryColor,
  fontSize: 15,
  height: 1.45,
);

const _helperStyle = TextStyle(
  color: AppPalette.authTextSecondaryColor,
  fontSize: 13,
  height: 1.4,
);

class FileAssignmentPage extends StatelessWidget {
  const FileAssignmentPage({
    super.key,
    required this.assignment,
  });

  final LessonAssignmentFile assignment;

  Future<void> _pick(BuildContext context) async {
    final bloc = context.read<SubmissionBloc>();
    final messenger = ScaffoldMessenger.of(context);

    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: _allowedExtensions,
        allowMultiple: false,
      );

      if (!context.mounted || picked == null || picked.files.isEmpty) {
        return;
      }

      final file = picked.files.single;
      final path = file.path;

      if (path == null || path.isEmpty || file.size == 0) {
        showClassSnack(messenger, 'Could not read this file.');
        return;
      }

      if (file.size >= _maxBytes) {
        showClassSnack(messenger, 'Choose a file smaller than 20 MB.');
        return;
      }

      if (bloc.isClosed || bloc.state.uploading || bloc.state.isSubmitted) {
        return;
      }

      bloc.add(
        SubmissionFileSelected(
          PickedWork(
            name: file.name,
            path: path,
            size: file.size,
          ),
        ),
      );
    } catch (_) {
      if (context.mounted) {
        showClassSnack(messenger, 'Could not select the file. Try again.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppPalette.white,
      body: Column(
        children: [
          GradientHeader(
            title: 'Assignment',
            onBack: () => Navigator.of(context).maybePop(),
          ),
          Expanded(
            child: SafeArea(
              top: false,
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
                    children: [
                      _AssignmentCard(assignment: assignment),
                      const SizedBox(height: 16),
                      BlocBuilder<SubmissionBloc, SubmissionState>(
                        builder: (context, state) {
                          final bloc = context.read<SubmissionBloc>();

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SubmissionStatusCard(
                                state: state,
                                onRetry: () {
                                  bloc.add(const SubmissionStarted());
                                },
                              ),
                              if (!state.isSubmitted) ...[
                                const SizedBox(height: 16),
                                _UploadCard(
                                  state: state,
                                  onPick: () => _pick(context),
                                  onSubmit: () {
                                    bloc.add(const SubmissionRequested());
                                  },
                                ),
                              ],
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AssignmentCard extends StatelessWidget {
  const _AssignmentCard({required this.assignment});

  final LessonAssignmentFile assignment;

  String _dueLabel(BuildContext context, DateTime dueDate) {
    final local = dueDate.toLocal();
    final material = MaterialLocalizations.of(context);
    final date = material.formatMediumDate(local);
    final time = material.formatTimeOfDay(
      TimeOfDay.fromDateTime(local),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );

    return 'Due $date · $time';
  }

  @override
  Widget build(BuildContext context) {
    final dueDate = assignment.dueDate;
    final instructions = assignment.instructions.trim();

    return _ClassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppPalette.primaryBlue,
                      AppPalette.accentCyan,
                    ],
                  ),
                ),
                child: const Icon(
                  Icons.assignment_outlined,
                  color: AppPalette.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(assignment.title, style: _headingStyle),
                    if (dueDate != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        _dueLabel(context, dueDate),
                        style: const TextStyle(
                          color: AppPalette.primaryBlueDark,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Text(
            'Instructions',
            style: TextStyle(
              color: AppPalette.authTextPrimaryColor,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            instructions.isEmpty
                ? 'No written instructions provided.'
                : instructions,
            style: _bodyStyle,
          ),
          const Divider(height: 24, color: AppPalette.authDividerColor),
          if (assignment.hasFile)
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppPalette.primaryBlueDark,
                backgroundColor: AppPalette.secondaryButtonBgColor,
                side: const BorderSide(color: AppPalette.inputBorderColor),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () => downloadFile(
                context,
                source: assignment.url,
                title: assignment.title,
                type: assignment.type,
              ),
              icon: const Icon(Icons.file_download_outlined, size: 19),
              label: const Text('Download assignment'),
            )
          else
            const Row(
              children: [
                Icon(
                  Icons.attach_file_rounded,
                  size: 17,
                  color: AppPalette.authTextSecondaryColor,
                ),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'No assignment file attached.',
                    style: _helperStyle,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _UploadCard extends StatelessWidget {
  const _UploadCard({
    required this.state,
    required this.onPick,
    required this.onSubmit,
  });

  final SubmissionState state;
  final VoidCallback onPick;
  final VoidCallback onSubmit;

  String _fileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).ceil()} KB';

    final mb = bytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final selected = state.selected;
    final progress = state.progress.clamp(0.0, 1.0).toDouble();
    final error = state.uploadError;
    final canSubmit = state.canSubmit && !state.uploading;

    return _ClassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Your submission', style: _headingStyle),
          const SizedBox(height: 4),
          const Text(
            'Upload one file under 20 MB.',
            style: _helperStyle,
          ),
          const SizedBox(height: 14),

          // The same row opens the picker and shows the selected file.
          Material(
            color: AppPalette.infoSurfaceColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: AppPalette.inputBorderColor),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: state.uploading ? null : onPick,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    Icon(
                      selected == null
                          ? Icons.upload_file_rounded
                          : Icons.description_outlined,
                      color: AppPalette.primaryBlue,
                      size: 26,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            selected?.name ?? 'Select file',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppPalette.authTextPrimaryColor,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            selected == null
                                ? 'Document, image, or ZIP'
                                : _fileSize(selected.size),
                            style: _helperStyle,
                          ),
                        ],
                      ),
                    ),
                    if (!state.uploading)
                      Icon(
                        selected == null
                            ? Icons.chevron_right_rounded
                            : Icons.edit_outlined,
                        semanticLabel: selected == null ? null : 'Change file',
                        color: AppPalette.primaryBlue,
                        size: 20,
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (state.uploading) ...[
            const SizedBox(height: 14),
            LinearProgressIndicator(
              value: progress < 1 ? progress : null,
              minHeight: 5,
              borderRadius: BorderRadius.circular(8),
              color: AppPalette.primaryBlue,
              backgroundColor: AppPalette.infoSurfaceColor,
            ),
            const SizedBox(height: 6),
            Text(
              progress < 1
                  ? 'Uploading ${(progress * 100).floor()}%'
                  : 'Saving submission…',
              style: _helperStyle,
            ),
          ],
          if (error != null && error.isNotEmpty) ...[
            const SizedBox(height: 10),
            Semantics(
              liveRegion: true,
              child: Text(
                error,
                style: const TextStyle(color: AppPalette.errorText),
              ),
            ),
          ],
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: canSubmit ? onSubmit : null,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              backgroundColor: AppPalette.primaryBlue,
              foregroundColor: AppPalette.textOnPrimaryColor,
              disabledBackgroundColor: AppPalette.infoSurfaceColor,
              disabledForegroundColor: AppPalette.authTextSecondaryColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.file_upload_outlined, size: 20),
            label: Text(
              error != null ? 'Retry submission' : 'Submit assignment',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _ClassCard extends StatelessWidget {
  const _ClassCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppPalette.authCardSurfaceColor,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppPalette.buttonShadowColor.withValues(alpha: 0.55),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}