import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:game_edu/core/config/server_config.dart';
import 'package:game_edu/student_module/classes/models/class_item.dart';
import 'package:game_edu/student_module/events/models/event_item.dart'; // adjust path


class HomeService {
  HomeService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  /// Classes that have not ended yet (live now + upcoming),
  /// visible to the user's college, sorted by start time.
  Future<List<ClassItem>> loadActiveClasses(String userCollege) async {
    final now = DateTime.now();

    final snap = await _db
        .collection(ServerConfig.classesCollection)
        .where('endsAt', isGreaterThan: Timestamp.fromDate(now))
        .orderBy('endsAt')
        .limit(30)
        .get();

    final list = snap.docs
        .map(ClassItem.tryFromDoc)
        .whereType<ClassItem>()
        .where((c) => c.isVisibleTo(userCollege))
        .toList();

    list.sort((a, b) => a.startsAt.compareTo(b.startsAt));
    return list;
  }

  /// Next [limit] upcoming events.
  Future<List<EventItem>> loadUpcomingEvents({int limit = 2}) async {
    final snap = await _db
        .collection(ServerConfig.eventsCollection)
        .where('eventDate',
            isGreaterThanOrEqualTo: Timestamp.fromDate(DateTime.now()))
        .orderBy('eventDate')
        .limit(limit)
        .get();

    return snap.docs
        .map(EventItem.tryFromDoc)
        .whereType<EventItem>()
        .toList();
  }
}