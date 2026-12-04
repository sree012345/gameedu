import 'package:flutter/material.dart';
import 'package:game_edu/common/theme/app_palette.dart';

import '../../bloc/submission_bloc.dart';
import 'study_notes_section.dart';

/// Status line, plus marks and feedback once the result is published.
class SubmissionStatusCard extends StatelessWidget {
  const SubmissionStatusCard({
    super.key,
    required this.state,
    required this.onRetry,
  });

  final SubmissionState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final result = state.result;
    final color = result != null
        ? AppPalette.successColor
        : AppPalette.primaryBlue;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: classCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            state.statusLabel,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          if (state.submission != null) ...[
            const SizedBox(height: 4),
            Text('File: ${state.submission!.fileName}'),
          ],
          if (result != null) ...[
            const SizedBox(height: 8),
            Text(
              'Marks: ${result.marksObtained} / ${result.totalMarks}',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppPalette.authTextPrimaryColor,
              ),
            ),
            if (result.feedback.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text('Teacher feedback: ${result.feedback}'),
            ],
          ],
          if (state.load == SubmissionLoad.failure || state.resultFailed)
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(
                state.resultFailed
                    ? 'Could not check the result. Retry'
                    : 'Could not load the status. Retry',
              ),
            ),
        ],
      ),
    );
  }
}