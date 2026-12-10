import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:game_edu/common/theme/app_palette.dart';
import 'package:game_edu/core/widgets/base/base_textfield.dart';
import 'package:game_edu/core/widgets/popup/base_dialog.dart';
import 'package:game_edu/init_dependencies.dart';
import 'package:game_edu/student_module/auth/data/user_model.dart';
import '../bloc/student_listing_bloc.dart';
import '../bloc/student_listing_event.dart';
import '../bloc/student_listing_state.dart';
import 'registered_classes_dialog.dart';

class StudentListingScreen extends StatelessWidget {
  const StudentListingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<StudentListingBloc>(
      create: (_) =>
          serviceLocator<StudentListingBloc>()..add(const StudentListingRequested()),
      child: const _StudentListingView(),
    );
  }
}

class _StudentListingView extends StatelessWidget {
  const _StudentListingView();

  @override
  Widget build(BuildContext context) {
    return BlocListener<StudentListingBloc, StudentListingState>(
      listenWhen: (p, c) => p.messageId != c.messageId && c.message != null,
      listener: (context, state) => ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(state.message!))),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: AppPalette.white,
          body: Column(
            children: [
              const _Header(),
              const _Tabs(),
              const _SearchField(),
              Expanded(
                child: BlocBuilder<StudentListingBloc, StudentListingState>(
                  builder: _buildBody,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, StudentListingState state) {
    final bloc = context.read<StudentListingBloc>();

    if (state.listStatus == StudentListingStatus.failure &&
        state.students.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded,
                size: 48, color: AppPalette.authTextSecondaryColor),
            const SizedBox(height: 12),
            const Text(
              'Could not load students.',
              style: TextStyle(color: AppPalette.authTextSecondaryColor),
            ),
            const SizedBox(height: 12),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppPalette.primaryBlue,
                foregroundColor: AppPalette.textOnPrimaryColor,
              ),
              onPressed: () => bloc.add(const StudentListingRequested()),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    final loading = state.listStatus == StudentListingStatus.initial ||
        state.listStatus == StudentListingStatus.loading;
    if (loading && state.students.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppPalette.primaryBlue),
      );
    }

    final visible = state.visibleStudents;
    final emptyText = state.searchQuery.trim().isNotEmpty
        ? 'No students match your search.'
        : state.tab == StudentListingTab.active
            ? 'No active students yet.'
            : 'No inactive students.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
          child: Row(
            children: [
              const Text(
                'Students',
                style: TextStyle(
                  color: AppPalette.authTextPrimaryColor,
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: AppPalette.primaryBlue.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${visible.length}',
                  style: const TextStyle(
                    color: AppPalette.primaryBlue,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            color: AppPalette.primaryBlue,
            onRefresh: () async {
              bloc.add(const StudentListingRefreshRequested());
              await bloc.stream.firstWhere(
                (s) => s.listStatus != StudentListingStatus.loading,
                orElse: () => bloc.state,
              );
            },
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              itemCount: visible.isEmpty ? 1 : visible.length,
              itemBuilder: (context, i) => visible.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        children: [
                          const Icon(Icons.people_outline_rounded,
                              size: 56,
                              color: AppPalette.authTextSecondaryColor),
                          const SizedBox(height: 12),
                          Text(
                            emptyText,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppPalette.authTextSecondaryColor,
                            ),
                          ),
                        ],
                      ),
                    )
                  : _StudentListingCard(student: visible[i], busyUid: state.busyUid),
            ),
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    Widget circle(IconData icon, String tooltip, VoidCallback onPressed) {
      return IconButton(
        tooltip: tooltip,
        style: IconButton.styleFrom(
          backgroundColor: AppPalette.overlayWhite20,
          foregroundColor: AppPalette.textOnPrimaryColor,
        ),
        onPressed: onPressed,
        icon: Icon(icon),
      );
    }

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppPalette.headerGradientStart,
            AppPalette.headerGradientMid,
          ],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Row(
            children: [
              if (Navigator.of(context).canPop())
                circle(Icons.arrow_back, 'Back',
                    () => Navigator.of(context).maybePop())
              else
                const SizedBox(width: 48),
              const Expanded(
                child: Text(
                  'Students',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppPalette.textOnPrimaryColor,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              // Same width as the back button, so the title stays centered.
              const SizedBox(width: 48),
            ],
          ),
        ),
      ),
    );
  }
}
class _Tabs extends StatelessWidget {
  const _Tabs();

  @override
  Widget build(BuildContext context) {
    final selected = context.select((StudentListingBloc b) => b.state.tab);
    final activeCount = context.select((StudentListingBloc b) => b.state.activeCount);
    final inactiveCount =
        context.select((StudentListingBloc b) => b.state.inactiveCount);

    Widget tab(StudentListingTab value, String label, int count) {
      final active = value == selected;
      return Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => context.read<StudentListingBloc>().add(StudentListingTabChanged(value)),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: active ? AppPalette.white : AppPalette.transparentColor,
              borderRadius: BorderRadius.circular(22),
              boxShadow: active
                  ? [
                      BoxShadow(
                        color: AppPalette.primaryBlue.withOpacity(0.15),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Text(
              '$label ($count)',
              style: TextStyle(
                color: active
                    ? AppPalette.primaryBlue
                    : AppPalette.authTextSecondaryColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppPalette.authShimmerBaseColor,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: [
          tab(StudentListingTab.active, 'Active', activeCount),
          tab(StudentListingTab.inactive, 'Inactive', inactiveCount),
        ],
      ),
    );
  }
}

class _SearchField extends StatefulWidget {
  const _SearchField();

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _search(String q) =>
      context.read<StudentListingBloc>().add(StudentListingSearchChanged(q));

  @override
  Widget build(BuildContext context) {
    final query = context.select((StudentListingBloc b) => b.state.searchQuery);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: BaseTextfield(
        controller: _controller,
        hintText: 'Search name, email, phone',
        textInputAction: TextInputAction.search,
        prefixIcon: const Icon(Icons.search, color: AppPalette.inputIconColor),
        isSuffixIcon: query.isNotEmpty,
        suffixIcon: Icons.close,
        suffixIconConstraints:
            const BoxConstraints(minWidth: 48, minHeight: 48),
        onSuffixIconTapped: () {
          _controller.clear();
          _search('');
        },
        onChanged: _search,
      ),
    );
  }
}

class _StudentListingCard extends StatelessWidget {
  const _StudentListingCard({required this.student, required this.busyUid});

  final UserModel student;
  final String? busyUid;

  @override
  Widget build(BuildContext context) {
    final name = student.fullName.trim();
    final statusColor =
        student.isActive ? AppPalette.successColor : AppPalette.errorText;
    final busy = busyUid == student.uid;

    String orDash(String? v) => (v == null || v.trim().isEmpty) ? '—' : v;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppPalette.authCardSurfaceColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppPalette.inputBorderColor.withOpacity(0.5)),
        boxShadow: const [
          BoxShadow(
            color: AppPalette.buttonShadowColor,
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppPalette.primaryBlue, AppPalette.accentCyan],
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  name.isEmpty ? '?' : name.characters.first.toUpperCase(),
                  style: const TextStyle(
                    color: AppPalette.textOnPrimaryColor,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name.isEmpty ? 'Unnamed student' : name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppPalette.authTextPrimaryColor,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (student.studentId.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'ID: ${student.studentId}',
                        style: const TextStyle(
                          color: AppPalette.authTextSecondaryColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _StatusPill(
                label: student.isActive ? 'Active' : 'Inactive',
                color: statusColor,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppPalette.infoSurfaceColor,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                _InfoRow(
                  icon: Icons.mail_outline_rounded,
                  text: orDash(student.email),
                ),
                const SizedBox(height: 10),
                _InfoRow(
                  icon: Icons.phone_outlined,
                  text: orDash(student.phone),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppPalette.primaryBlue,
                minimumSize: const Size.fromHeight(44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () => _showClasses(context),
              icon: const Icon(Icons.menu_book_rounded, size: 18),
              label: const Text(
                'Registered classes',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: statusColor.withOpacity(0.12),
                foregroundColor: statusColor,
                disabledBackgroundColor: statusColor.withOpacity(0.06),
                minimumSize: const Size.fromHeight(44),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: busyUid == null ? () => _confirmStatus(context) : null,
              icon: busy
                  ? SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: statusColor,
                      ),
                    )
                  : Icon(
                      student.isActive
                          ? Icons.block_rounded
                          : Icons.check_circle_outline_rounded,
                      size: 18,
                    ),
              label: Text(
                student.isActive ? 'Deactivate' : 'Activate',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showClasses(BuildContext context) {
    final bloc = context.read<StudentListingBloc>();
    return showDialog<void>(
      context: context,
      builder: (_) => RegisteredClassesDialog(
        student: student,
        load: () => bloc.fetchRegisteredClasses(student.uid),
      ),
    );
  }

  Future<void> _confirmStatus(BuildContext context) async {
    final bloc = context.read<StudentListingBloc>();
    final action = student.isActive ? 'Deactivate' : 'Activate';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => BaseDialog(
        title: '$action student',
        actionLabel: action,
        onAction: () => Navigator.pop(dialogContext, true),
        child: Text(
          '$action ${student.fullName}?',
          style: const TextStyle(color: AppPalette.authTextPrimaryColor),
        ),
      ),
    );
    if (confirmed == true && !bloc.isClosed) {
      bloc.add(StudentListingActiveStatusChanged(
        student.uid,
        isActive: !student.isActive,
      ));
    }
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: AppPalette.white,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 16, color: AppPalette.primaryBlue),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppPalette.authTextPrimaryColor,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}