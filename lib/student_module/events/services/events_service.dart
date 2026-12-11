import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:game_edu/core/config/server_config.dart';

import '../models/event_item.dart';

class EventsFailure implements Exception {
  const EventsFailure(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => message;
}

/// One page of events + the cursor for the next page.
class EventsPage {
  const EventsPage({
    required this.items,
    required this.lastDoc,
    required this.hasMore,
  });

  final List<EventItem> items;
  final DocumentSnapshot<Map<String, dynamic>>? lastDoc;
  final bool hasMore;
}

/// Events + the user's registrations.
///
///  * events        : `${env}_events/{eventId}`
///      isActive (bool), isDeleted (bool), eventDate, registrationEndsAt ...
///  * registrations : `${env}_event_registrations/{uid}_{eventId}`
///      userId, eventId, eventTitle, fullName, email, phone, college,
///      studentId, registeredAt
class EventsService {
  EventsService({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  User _requireUser() {
    final user = _auth.currentUser;
    if (user == null) {
      throw const EventsFailure(
        'Session expired. Please login again.',
        code: 'no-user',
      );
    }
    return user;
  }

  /// One page of events (past + present + upcoming), ascending by eventDate.
  ///
  /// Only events with isActive == true and isDeleted == false are returned,
  /// both for the normal list AND for search.
  ///
  /// [query] searches title / venue / category / description / eligibility.
  /// Every word typed must appear somewhere in that text.
  ///
  /// Needs a composite index on the events collection:
  ///   isActive (Ascending) + isDeleted (Ascending) + eventDate (Ascending)
  /// (the debug console prints a link that creates it on the first run).
  Future<EventsPage> fetchEventsPage({
    String query = '',
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
    int limit = 10,
  }) async {
    try {
      final searchQuery = query.trim().toLowerCase();

      // Base query: used by BOTH normal listing and search.
      // No date filter, so past events are included too.
      Query<Map<String, dynamic>> firestoreQuery = _firestore
          .collection(ServerConfig.eventsCollection)
          .where('isActive', isEqualTo: true)
          .where('isDeleted', isEqualTo: false)
          .orderBy('eventDate', descending: false);

      // ---------- SEARCH ----------
      if (searchQuery.isNotEmpty) {
        final snapshot = await firestoreQuery.get();

        final keywords = searchQuery
            .split(RegExp(r'\s+'))
            .where((word) => word.isNotEmpty)
            .toList();

        final events = <EventItem>[];

        for (final doc in snapshot.docs) {
          final event = EventItem.tryFromDoc(doc);
          if (event == null) continue;

          final searchableText = [
            event.title,
            event.venue,
            event.category,
            event.description,
            event.eligibility,
          ].join(' ').toLowerCase();

          final matches = keywords.every(
            (keyword) => searchableText.contains(keyword),
          );

          if (matches) {
            events.add(event);
          }
        }

        return EventsPage(items: events, lastDoc: null, hasMore: false);
      }

      // ---------- NORMAL LISTING WITH PAGINATION ----------
      if (startAfter != null) {
        firestoreQuery = firestoreQuery.startAfterDocument(startAfter);
      }

      final snapshot = await firestoreQuery.limit(limit).get();

      final events = <EventItem>[];
      for (final doc in snapshot.docs) {
        final event = EventItem.tryFromDoc(doc);
        if (event != null) {
          events.add(event);
        }
      }

      return EventsPage(
        items: events,
        lastDoc: snapshot.docs.isEmpty ? null : snapshot.docs.last,
        hasMore: snapshot.docs.length == limit,
      );
    } on FirebaseException catch (e) {
      throw _map(e, 'Could not load events');
    }
  }

  /// Ids of the events the logged-in user already registered for.
  Future<Set<String>> fetchRegisteredEventIds() async {
    final user = _requireUser();

    try {
      final snapshot = await _firestore
          .collection(ServerConfig.eventRegistrationsCollection)
          .where('userId', isEqualTo: user.uid)
          .get();

      return {
        for (final doc in snapshot.docs)
          if ((doc.data()['eventId'] ?? '').toString().isNotEmpty)
            doc.data()['eventId'].toString(),
      };
    } on FirebaseException catch (e) {
      throw _map(e, 'Could not load your registrations');
    }
  }

  /// Registers the logged-in user. One registration per user per event
  /// (document id = `{uid}_{eventId}`).
  Future<void> register(EventItem event) async {
    final user = _requireUser();

    if (!event.isRegistrationOpen(DateTime.now())) {
      throw const EventsFailure('Registration is closed for this event');
    }

    // Contact details for the organiser (from the profile, Auth as fallback)
    Map<String, dynamic> profile = const {};
    try {
      final doc = await _firestore
          .collection(ServerConfig.usersCollection)
          .doc(user.uid)
          .get();
      profile = doc.data() ?? const {};
    } on FirebaseException {
      profile = const {};
    }

    String pick(String key, String? fallback) {
      final v = (profile[key] ?? '').toString().trim();
      return v.isNotEmpty ? v : (fallback ?? '');
    }

    try {
      await _firestore
          .collection(ServerConfig.eventRegistrationsCollection)
          .doc('${user.uid}_${event.id}')
          .set({
            'userId': user.uid,
            'eventId': event.id,
            'eventTitle': event.title,
            'fullName': pick('fullName', user.displayName),
            'email': pick('email', user.email),
            'phone': pick('phone', user.phoneNumber),
            'college': pick('college', null),
            'studentId': pick('studentId', null),
            'registeredAt': FieldValue.serverTimestamp(),
          });
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        // Rules refuse when registration closed or already registered.
        throw EventsFailure(
          'Could not register. Registration may be closed or you are already registered.',
          code: e.code,
        );
      }
      throw _map(e, 'Could not register for this event');
    }
  }

  EventsFailure _map(FirebaseException e, String fallback) {
    switch (e.code) {
      case 'permission-denied':
        return EventsFailure(
          'You do not have permission to do this',
          code: e.code,
        );
      case 'unavailable':
      case 'network-request-failed':
        return EventsFailure('No internet connection', code: e.code);
      default:
        return EventsFailure(fallback, code: e.code);
    }
  }
}