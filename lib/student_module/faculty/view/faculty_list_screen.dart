import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:game_edu/common/theme/app_palette.dart';
import 'package:game_edu/core/widgets/base/base_textfield.dart';
import 'package:game_edu/core/widgets/popup/base_dialog.dart';
import 'package:game_edu/init_dependencies.dart';

import '../bloc/faculty_bloc.dart';
import '../bloc/faculty_event.dart';
import '../bloc/faculty_state.dart';
import '../model/faculty_model.dart';
import 'faculty_form_dialog.dart';

class FacultyListScreen extends StatelessWidget {
  const FacultyListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<FacultyBloc>(
      create: (_) =>
          serviceLocator<FacultyBloc>()..add(const FacultyListRequested()),
      child: const _FacultyListView(),
    );
  }
}

void _openForm(BuildContext context, FacultyEvent event) {
  final bloc = context.read<FacultyBloc>()..add(event);
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => BlocProvider.value(
      value: bloc,
      child: const FacultyFormDialog(),
    ),
  );
}

class _FacultyListView extends StatelessWidget {
  const _FacultyListView();

  @override
  Widget build(BuildContext context) {
    return BlocListener<FacultyBloc, FacultyState>(
      listenWhen: (previous, current) => previous.messageId != current.messageId,
      listener: (context, state) => ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(state.message!))),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: AppPalette.white,
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: AppPalette.primaryBlue,
            foregroundColor: AppPalette.textOnPrimaryColor,
            elevation: 4,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            onPressed: () =>
                _openForm(context, const FacultyCreateFormOpened()),
            icon: const Icon(Icons.person_add_alt_1),
            label: const Text(
              'Add Faculty',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          body: Column(
            children: [
              const _Header(),
              const _Tabs(),
              const _SearchField(),
              Expanded(
                child: BlocBuilder<FacultyBloc, FacultyState>(
                  builder: _buildBody,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, FacultyState state) {
    final bloc = context.read<FacultyBloc>();

    if (state.listStatus == FacultyListStatus.failure) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded,
                size: 48, color: AppPalette.authTextSecondaryColor),
            const SizedBox(height: 12),
            const Text(
              'Could not load faculty.',
              style: TextStyle(color: AppPalette.authTextSecondaryColor),
            ),
            const SizedBox(height: 12),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppPalette.primaryBlue,
                foregroundColor: AppPalette.textOnPrimaryColor,
              ),
              onPressed: () => bloc.add(const FacultyListRequested()),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }
    final loading = state.listStatus == FacultyListStatus.initial ||
        state.listStatus == FacultyListStatus.loading;
    if (loading && state.faculty.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppPalette.primaryBlue),
      );
    }

    final visible = state.visibleFaculty;
    final emptyText = state.searchQuery.trim().isNotEmpty
        ? 'No faculty match your search.'
        : state.tab == FacultyTab.active
            ? 'No active faculty yet.'
            : 'No inactive faculty.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
          child: Row(
            children: [
              const Text(
                'Faculty',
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
              bloc.add(const FacultyRefreshRequested());
              await bloc.stream.firstWhere(
                (s) => s.listStatus != FacultyListStatus.loading,
                orElse: () => bloc.state,
              );
            },
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              itemCount: visible.isEmpty ? 1 : visible.length,
              itemBuilder: (context, index) => visible.isEmpty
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
                  : _FacultyCard(
                      faculty: visible[index],
                      busyUid: state.busyUid,
                    ),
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
    final navigator = Navigator.of(context);
    const actionWidth = 48.0;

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
              SizedBox(
                width: actionWidth,
                child: navigator.canPop()
                    ? IconButton(
                        tooltip: 'Back',
                        style: IconButton.styleFrom(
                          backgroundColor: AppPalette.overlayWhite20,
                          foregroundColor: AppPalette.textOnPrimaryColor,
                        ),
                        onPressed: () => navigator.maybePop(),
                        icon: const Icon(Icons.arrow_back),
                      )
                    : null,
              ),
              const Expanded(
                child: Text(
                  'Faculty',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppPalette.textOnPrimaryColor,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: actionWidth),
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
    final selected = context.select((FacultyBloc b) => b.state.tab);

    Widget tab(FacultyTab value, String label) {
      final active = value == selected;
      return Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () =>
              context.read<FacultyBloc>().add(FacultyTabChanged(value)),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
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
              label,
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
          tab(FacultyTab.active, 'Active'),
          tab(FacultyTab.inactive, 'Inactive'),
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

  void _search(String query) =>
      context.read<FacultyBloc>().add(FacultySearchChanged(query));

  @override
  Widget build(BuildContext context) {
    final query = context.select((FacultyBloc b) => b.state.searchQuery);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: BaseTextfield(
        controller: _controller,
        hintText: 'Search faculty',
        textInputAction: TextInputAction.search,
        prefixIcon:
            const Icon(Icons.search, color: AppPalette.inputIconColor),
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

class _FacultyCard extends StatelessWidget {
  const _FacultyCard({required this.faculty, required this.busyUid});

  final FacultyModel faculty;
  final String? busyUid;

  @override
  Widget build(BuildContext context) {
    final name = faculty.fullName.trim();
    final statusColor =
        faculty.isActive ? AppPalette.successColor : AppPalette.errorText;
    final busy = busyUid == faculty.uid;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppPalette.authCardSurfaceColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppPalette.inputBorderColor.withOpacity(0.5),
        ),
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
          // ── Top: avatar, name, designation, status pill ──
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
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
                  boxShadow: [
                    BoxShadow(
                      color: AppPalette.primaryBlue.withOpacity(0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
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
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            faculty.fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppPalette.authTextPrimaryColor,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _StatusPill(
                          label: faculty.isActive ? 'Active' : 'Inactive',
                          color: statusColor,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.school_outlined,
                            size: 16, color: AppPalette.primaryBlue),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            faculty.designation,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppPalette.authTextSecondaryColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // ── Contact info ──
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppPalette.infoSurfaceColor,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                _InfoRow(icon: Icons.mail_outline_rounded, text: faculty.email),
                const SizedBox(height: 10),
                _InfoRow(icon: Icons.phone_outlined, text: faculty.phone),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // ── Actions ──
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppPalette.primaryBlue,
                    side: BorderSide(
                      color: AppPalette.primaryBlue.withOpacity(0.4),
                    ),
                    minimumSize: const Size.fromHeight(44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: busy
                      ? null
                      : () => _openForm(context, FacultyEditFormOpened(faculty)),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text(
                    'Edit',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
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
                  onPressed:
                      busyUid == null ? () => _confirmStatus(context) : null,
                  icon: busy
                      ? SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: statusColor,
                          ),
                        )
                      : Icon(
                          faculty.isActive
                              ? Icons.block_rounded
                              : Icons.check_circle_outline_rounded,
                          size: 18,
                        ),
                  label: Text(
                    faculty.isActive ? 'Deactivate' : 'Activate',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _confirmStatus(BuildContext context) async {
    final bloc = context.read<FacultyBloc>();
    final action = faculty.isActive ? 'Deactivate' : 'Activate';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => BaseDialog(
        title: '$action faculty',
        actionLabel: action,
        onAction: () => Navigator.pop(dialogContext, true),
        child: Text(
          '$action ${faculty.fullName}?',
          style: const TextStyle(color: AppPalette.authTextPrimaryColor),
        ),
      ),
    );
    if (confirmed == true && !bloc.isClosed) {
      bloc.add(FacultyActiveStatusChanged(
        faculty.uid,
        isActive: !faculty.isActive,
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