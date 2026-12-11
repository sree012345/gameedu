import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:game_edu/common/theme/app_palette.dart';
import 'package:game_edu/init_dependencies.dart';
import 'package:game_edu/student_module/classes/presentation/widgets/file_assignment_page.dart';
import 'package:url_launcher/url_launcher.dart';

import '../bloc/lesson_bloc.dart';
import '../bloc/submission_bloc.dart';
import '../models/lesson.dart';
import '../services/assignment_submission_service.dart';
import '../services/class_detail_service.dart';
import 'lesson_video_page.dart';
import 'widgets/class_card.dart';
import 'widgets/class_labels.dart';
import 'widgets/file_actions.dart';
import 'widgets/gradient_header.dart';
import 'widgets/lesson_video.dart';
import 'widgets/lesson_widgets.dart';
import 'widgets/study_notes_section.dart';
import 'widgets/submission_status.dart';

/// picture -> title -> Meet -> About -> videos -> notes -> assignment.
class LessonPage extends StatelessWidget {
  const LessonPage({
    super.key,
    required this.classId,
    required this.lesson,
    required this.number,
    required this.videoDone,
    this.thumbnailKey,
  });

  final String classId;
  final Lesson lesson;
  final int number;
  final bool videoDone;
  final String? thumbnailKey;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<LessonBloc>(
          create: (_) => LessonBloc(
            service: serviceLocator<ClassDetailService>(),
            classId: classId,
            lessonId: lesson.id,
            videoIds: lesson.playlist.map((v) => v.id).toList(),
            videoDone: videoDone,
          )..add(const LessonStarted()),
        ),
        BlocProvider<SubmissionBloc>(
          // not lazy: the saved status loads as soon as the screen opens
          lazy: false,
          create: (_) => SubmissionBloc(
            service: serviceLocator<AssignmentSubmissionService>(),
            classId: classId,
            lessonId: lesson.id,
          )..add(const SubmissionStarted()),
        ),
      ],
      child: _LessonView(
        lesson: lesson,
        number: number,
        // lesson picture first, then the course thumbnail
        cover: lesson.imageUrl.isNotEmpty ? lesson.imageUrl : thumbnailKey,
      ),
    );
  }
}

class _LessonView extends StatelessWidget {
  const _LessonView({
    required this.lesson,
    required this.number,
    required this.cover,
  });

  final Lesson lesson;
  final int number;
  final String? cover;

  void _openVideo(BuildContext context, List<LessonVideo> videos, int index) {
    final bloc = context.read<LessonBloc>();

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider<LessonBloc>.value(
          value: bloc,
          child: LessonVideoPage(
            video: videos[index],
            index: index,
            total: videos.length,
          ),
        ),
      ),
    );
  }

  void _openAssignment(BuildContext context, LessonAssignmentFile assignment) {
    final bloc = context.read<SubmissionBloc>();

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider<SubmissionBloc>.value(
          value: bloc,
          child: FileAssignmentPage(assignment: assignment),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final videos = lesson.playlist;

    // Only an assignment the teacher turned on (isActive == true).
    final assignment = lesson.activeAssignment;

    return BlocListener<LessonBloc, LessonState>(
      listenWhen: (p, c) => c.message != null && p.message != c.message,
      listener: (context, state) =>
          showClassSnack(ScaffoldMessenger.of(context), state.message!),
      child: BlocListener<LessonBloc, LessonState>(
        listenWhen: (p, c) => !p.videoDone && c.videoDone,
        listener: (context, state) => showClassSnack(
          ScaffoldMessenger.of(context),
          'All videos completed 🎉',
        ),
        child: BlocBuilder<SubmissionBloc, SubmissionState>(
          builder: (context, submission) => PopScope(
            // leaving this screen would lose track of a running upload
            canPop: !submission.uploading,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) {
                showClassSnack(
                  ScaffoldMessenger.of(context),
                  'Please wait for the upload to finish',
                );
              }
            },
            child: Scaffold(
              backgroundColor: AppPalette.infoSurfaceColor,
              body: Column(
                children: [
                  GradientHeader(
                    title: '$kClassSingular $number',
                    onBack: () => Navigator.of(context).maybePop(),
                  ),
                  Expanded(
                    child: BlocBuilder<LessonBloc, LessonState>(
                      builder: (context, state) => SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(
                          16,
                          16,
                          16,
                          28 + MediaQuery.of(context).padding.bottom,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (cover != null) ...[
                              _Hero(thumbnailKey: cover!),
                              const SizedBox(height: 16),
                            ],
                            Text(
                              lesson.title.isEmpty
                                  ? 'Untitled ${kClassSingular.toLowerCase()}'
                                  : lesson.title,
                              style: const TextStyle(
                                fontSize: 28,
                                height: 1.15,
                                fontWeight: FontWeight.w800,
                                color: AppPalette.authTextPrimaryColor,
                              ),
                            ),
                            const SizedBox(height: 14),
                            _MeetSection(link: lesson.meetLink),
                            if (lesson.description.isNotEmpty) ...[
                              const SizedBox(height: 18),
                              LessonSectionTitle(
                                title: 'About This $kClassSingular',
                              ),
                              const SizedBox(height: 6),
                              Text(
                                lesson.description,
                                style: const TextStyle(
                                  fontSize: 15.5,
                                  height: 1.4,
                                  color: AppPalette.authTextSecondaryColor,
                                ),
                              ),
                            ],
                            const SizedBox(height: 20),
                            LessonSectionTitle(
                              title: 'Lesson Videos',
                              trailing: videos.length > 1
                                  ? '${state.watchedVideoIds.length}/${videos.length} watched'
                                  : null,
                            ),
                            const SizedBox(height: 10),
                            _VideosCard(
                              videos: videos,
                              watched: state.watchedVideoIds,
                              onOpen: (i) => _openVideo(context, videos, i),
                            ),
                            const SizedBox(height: 20),
                            ..._notes(context, state),
                            const SizedBox(height: 10),
                            const LessonSectionTitle(title: 'Assignment'),
                            const SizedBox(height: 10),
                            if (assignment == null)
                              const LessonInfoCard(
                                icon: Icons.assignment_outlined,
                                title: 'No assignment added yet',
                              )
                            else ...[
                              SubmissionStatusCard(
                                state: submission,
                                onRetry: () => context
                                    .read<SubmissionBloc>()
                                    .add(const SubmissionStarted()),
                              ),
                              const SizedBox(height: 12),
                              LessonPrimaryButton(
                                label: 'View Assignment',
                                enabled: true,
                                onTap: () =>
                                    _openAssignment(context, assignment),
                                trailingIcon: Icons.arrow_forward_rounded,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _notes(BuildContext context, LessonState state) {
    final materials = state.materials.where((m) => m.isValid).toList();
    final loaded = state.status == LessonStatus.loaded;

    return [
      const LessonSectionTitle(title: 'Study Notes'),
      const SizedBox(height: 10),
      if (lesson.takeaways.isNotEmpty) ...[
        TakeawaysCard(items: lesson.takeaways),
        const SizedBox(height: 12),
      ],
      if (state.status == LessonStatus.loading)
        const Center(child: CircularProgressIndicator())
      else if (state.status == LessonStatus.failure)
        LessonInfoCard(
          icon: Icons.cloud_off_outlined,
          title: state.error ?? 'Could not load the study notes',
          isError: true,
          actionLabel: 'Retry',
          onAction: () => context.read<LessonBloc>().add(const LessonStarted()),
        ),
      if (loaded)
        for (final material in materials) MaterialTile(material: material),
      if (loaded && materials.isEmpty && lesson.takeaways.isEmpty)
        const LessonInfoCard(
          icon: Icons.notes_rounded,
          title: 'No study notes added yet',
        ),
    ];
  }
}

class _MeetSection extends StatelessWidget {
  const _MeetSection({required this.link});

  final String link;

  Uri? get _uri {
    var text = link.trim();
    if (text.startsWith('meet.google.com/')) text = 'https://$text';
    final uri = Uri.tryParse(text);
    if (uri == null || !uri.isScheme('https') || uri.host != 'meet.google.com') {
      return null;
    }
    return uri;
  }

  Future<void> _join(BuildContext context, Uri uri) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) showClassSnack(messenger, 'Could not open Google Meet');
    } catch (_) {
      showClassSnack(messenger, 'Could not open Google Meet');
    }
  }

  @override
  Widget build(BuildContext context) {
    final uri = _uri;
    if (uri == null) {
      return const LessonInfoCard(
        icon: Icons.videocam_off_outlined,
        title: 'Meeting link will be available here.',
      );
    }
    return LessonPrimaryButton(
      label: 'Join Google Meet',
      enabled: true,
      onTap: () => _join(context, uri),
      trailingIcon: Icons.video_call_rounded,
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.thumbnailKey});

  final String thumbnailKey;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: SizedBox(
        height: 190,
        width: double.infinity,
        child: FittedBox(
          fit: BoxFit.cover,
          clipBehavior: Clip.hardEdge,
          child: ClassThumbTile(thumbnailKey: thumbnailKey, size: 400),
        ),
      ),
    );
  }
}

class _VideosCard extends StatelessWidget {
  const _VideosCard({
    required this.videos,
    required this.watched,
    required this.onOpen,
  });

  final List<LessonVideo> videos;
  final Set<String> watched;
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) {
    if (videos.isEmpty) {
      return const LessonInfoCard(
        icon: Icons.videocam_off_outlined,
        title: 'Video not added yet',
      );
    }

    return Container(
      decoration: classCardDecoration(),
      child: Material(
        color: Colors.transparent,
        child: Column(
          children: [
            for (int i = 0; i < videos.length; i++) ...[
              if (i > 0)
                const Divider(height: 1, color: AppPalette.authDividerColor),
              _VideoRow(
                video: videos[i],
                watched: watched.contains(videos[i].id),
                onTap: () => onOpen(i),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _VideoRow extends StatelessWidget {
  const _VideoRow({
    required this.video,
    required this.watched,
    required this.onTap,
  });

  final LessonVideo video;
  final bool watched;
  final VoidCallback onTap;

  static const Widget _placeholder = ColoredBox(color: Color(0xFF1B2A4A));

  @override
  Widget build(BuildContext context) {
    final ytId = LessonVideoSource.youtubeId(video.url);
    final thumb = video.thumbnailUrl.isNotEmpty
        ? video.thumbnailUrl
        : ytId != null
        ? 'https://img.youtube.com/vi/$ytId/hqdefault.jpg'
        : null;

    return ListTile(
      contentPadding: const EdgeInsets.all(12),
      onTap: onTap,
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 96,
          height: 56,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (thumb != null)
                Image.network(
                  thumb,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _placeholder,
                )
              else
                _placeholder,
              const Icon(Icons.play_circle_outline, color: Colors.white),
            ],
          ),
        ),
      ),
      title: Text(
        video.title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontWeight: FontWeight.w800,
          color: AppPalette.authTextPrimaryColor,
        ),
      ),
      subtitle: video.durationLabel.isEmpty ? null : Text(video.durationLabel),
      trailing: Icon(
        watched ? Icons.check_circle_rounded : Icons.chevron_right_rounded,
        color: watched ? AppPalette.successColor : AppPalette.primaryBlue,
      ),
    );
  }
}