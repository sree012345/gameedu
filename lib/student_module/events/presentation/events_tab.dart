import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:game_edu/common/theme/app_palette.dart';
import 'package:game_edu/core/widgets/base/base_textfield.dart';
import 'package:game_edu/init_dependencies.dart';

import '../bloc/events_bloc.dart';
import 'widgets/event_card.dart';
import 'widgets/register_dialog.dart';

class EventsTab extends StatelessWidget {
  const EventsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<EventsBloc>(
      create: (_) =>
          serviceLocator<EventsBloc>()..add(const EventsStarted()),
      child: const _EventsView(),
    );
  }
}

class _EventsView extends StatelessWidget {
  const _EventsView();

  Future<void> _register(
    BuildContext context,
    String eventId,
    String eventTitle,
  ) async {
    final bloc = context.read<EventsBloc>();

    final confirmed = await confirmEventRegistration(
      context,
      eventTitle: eventTitle,
    );

    if (!confirmed || bloc.isClosed) return;

    bloc.add(EventRegisterConfirmed(eventId));
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<EventsBloc, EventsState>(
      listenWhen: (previous, current) =>
          current.message != null &&
          previous.message != current.message,
      listener: (context, state) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(state.message!),
              behavior: SnackBarBehavior.floating,
              backgroundColor: AppPalette.authTextPrimaryColor,
            ),
          );
      },
      child: Column(
        children: [
          const _SearchBar(),

          Expanded(
            child: BlocBuilder<EventsBloc, EventsState>(
              builder: (context, state) {
                // Center loader while searching.
                if (state.searching) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: AppPalette.primaryBlue,
                      strokeWidth: 3,
                    ),
                  );
                }

                return _Content(
                  state: state,
                  bloc: context.read<EventsBloc>(),
                  onRegister: _register,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Search Bar
// -----------------------------------------------------------------------------

class _SearchBar extends StatefulWidget {
  const _SearchBar();

  @override
  State<_SearchBar> createState() => _SearchBarState();
}

class _SearchBarState extends State<_SearchBar> {
  final _controller = TextEditingController();

  void _onChanged(String query) {
    context.read<EventsBloc>().add(
          EventsSearchChanged(query),
        );
  }

  void _clear() {
    _controller.clear();
    _onChanged('');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: _controller,
        builder: (context, value, _) {
          return BaseTextfield(
            controller: _controller,
            hintText: 'Search events',
            borderRadius: 16,
            textInputAction: TextInputAction.search,
            onChanged: _onChanged,
            onTapOutside: (_) =>
                FocusScope.of(context).unfocus(),
            prefixIcon: const Icon(
              Icons.search,
              color: AppPalette.authTextSecondaryColor,
            ),
            isSuffixIcon: value.text.isNotEmpty,
            suffixIcon: Icons.close,
            suffixIconSize: 20,
            suffixIconPadding: const EdgeInsets.only(
              right: 12,
            ),
            onSuffixIconTapped: _clear,
          );
        },
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Events Content
// -----------------------------------------------------------------------------

class _Content extends StatelessWidget {
  const _Content({
    required this.state,
    required this.bloc,
    required this.onRegister,
  });

  final EventsState state;
  final EventsBloc bloc;

  final Future<void> Function(
    BuildContext,
    String,
    String,
  ) onRegister;

  Future<void> _refresh() async {
    if (bloc.isClosed ||
        bloc.state.refreshing ||
        bloc.state.searching) {
      return;
    }

    final refreshCompleted = bloc.stream.firstWhere(
      (state) => !state.refreshing,
    );

    bloc.add(const EventsRefreshed());

    await refreshCompleted;
  }

  bool _onScroll(ScrollNotification notification) {
    final metrics = notification.metrics;
    final currentState = bloc.state;

    if (notification.depth != 0 ||
        metrics.axis != Axis.vertical) {
      return false;
    }

    if (notification is ScrollUpdateNotification &&
        metrics.extentAfter < 300 &&
        currentState.hasMore &&
        !currentState.loadingMore &&
        !currentState.searching &&
        !currentState.refreshing &&
        currentState.status == EventsStatus.loaded) {
      bloc.add(const EventsLoadMore());
    }

    return false;
  }

  @override
  Widget build(BuildContext context) {
    // Initial loading.
    if (state.status == EventsStatus.loading) {
      return const Center(
        child: CircularProgressIndicator(
          color: AppPalette.primaryBlue,
          strokeWidth: 3,
        ),
      );
    }

    // Error state.
    if (state.status == EventsStatus.failure) {
      return _Message(
        icon: Icons.cloud_off_outlined,
        title: state.error ?? 'Could not load events',
        isError: true,
        actionLabel: 'Retry',
        onAction: () => bloc.add(const EventsStarted()),
      );
    }

    // Empty state.
    if (state.events.isEmpty) {
      final hasQuery = state.query.trim().isNotEmpty;

      return RefreshIndicator(
        color: AppPalette.primaryBlue,
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          keyboardDismissBehavior:
              ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            const SizedBox(height: 80),

            _Message(
              icon: hasQuery
                  ? Icons.search_off
                  : Icons.event_busy_outlined,
              title: hasQuery
                  ? 'No matching events'
                  : 'No upcoming events',
              subtitle: hasQuery
                  ? 'Try a different keyword.'
                  : 'New events will show up here.',
            ),
          ],
        ),
      );
    }

    // Events listing.
    return RefreshIndicator(
      color: AppPalette.primaryBlue,
      onRefresh: _refresh,
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          keyboardDismissBehavior:
              ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(
            16,
            8,
            16,
            24,
          ),
          itemCount:
              state.events.length + (state.loadingMore ? 1 : 0),
          itemBuilder: (context, index) {
            // Pagination loader.
            if (index >= state.events.length) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: CircularProgressIndicator(
                    color: AppPalette.primaryBlue,
                    strokeWidth: 3,
                  ),
                ),
              );
            }

            final event = state.events[index];

            return EventCard(
              key: ValueKey(event.id),
              event: event,
              registered: state.isRegistered(event.id),
              registering: state.registeringId == event.id,
              onRegister: () => onRegister(
                context,
                event.id,
                event.title,
              ),
            );
          },
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Empty and Error Message
// -----------------------------------------------------------------------------

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    this.subtitle,
    this.isError = false,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final bool isError;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppPalette.primaryBlue.withValues(
                  alpha: 0.10,
                ),
              ),
              child: Icon(
                icon,
                size: 40,
                color: AppPalette.primaryBlue,
              ),
            ),

            const SizedBox(height: 16),

            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: isError
                    ? AppPalette.errorText
                    : AppPalette.authTextPrimaryColor,
              ),
            ),

            if (subtitle != null) ...[
              const SizedBox(height: 6),

              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppPalette.authTextSecondaryColor,
                ),
              ),
            ],

            if (actionLabel != null) ...[
              const SizedBox(height: 10),

              TextButton(
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}