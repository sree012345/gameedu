import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:game_edu/core/config/server_config.dart';


import '../models/app_notification.dart';

class NotificationsService {
  NotificationsService({
    FirebaseFirestore? firestore,
    Future<String?> Function()? userIdLoader,
  })  : _db = firestore ?? FirebaseFirestore.instance,
        _userIdLoader = userIdLoader ??
            (() async => FirebaseAuth.instance.currentUser?.uid);

  final FirebaseFirestore _db;
  final Future<String?> Function() _userIdLoader;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection(ServerConfig.notificationsCollection);

  /// Live list, newest first.
  /// Sorted on the client so NO composite Firestore index is needed.
  Stream<List<AppNotification>> watchNotifications() async* {
    final uid = await _userIdLoader();
    if (uid == null) {
      yield const [];
      return;
    }
    yield* _col.where('userId', isEqualTo: uid).snapshots().map((snap) {
      final list = snap.docs.map(AppNotification.fromDoc).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<void> markAsRead(String id) => _col.doc(id).update({'isRead': true});

  Future<void> markAllAsRead() async {
    final uid = await _userIdLoader();
    if (uid == null) return;
    final snap = await _col
        .where('userId', isEqualTo: uid)
        .where('isRead', isEqualTo: false)
        .get();
    if (snap.docs.isEmpty) return;
    final batch = _db.batch();
    for (final d in snap.docs) {
      batch.update(d.reference, {'isRead': true});
    }
    await batch.commit();
  }

  /// Uploads the 4 dummy notifications from the design (2 unread) for the
  /// current user.
  Future<void> seedDummyNotifications() async {
    final uid = await _userIdLoader();
    if (uid == null) throw StateError('No logged-in user to seed for');

    final now = DateTime.now();
    final y = now.subtract(const Duration(days: 1));

    final items = <AppNotification>[
      AppNotification(
        id: '',
        userId: uid,
        title: 'Assignment posted',
        body: 'Your career goals worksheet is ready.',
        type: NotificationType.assignment,
        isRead: false,
        createdAt: now.subtract(const Duration(minutes: 10)),
      ),
      AppNotification(
        id: '',
        userId: uid,
        title: 'Event reminder',
        body: 'Your portfolio workshop starts at 3 PM.',
        type: NotificationType.event,
        isRead: false,
        createdAt: now.subtract(const Duration(hours: 1)),
      ),
      AppNotification(
        id: '',
        userId: uid,
        title: 'Class notes added',
        body: 'Interview preparation notes are ready.',
        type: NotificationType.classNotes,
        isRead: true,
        createdAt: DateTime(y.year, y.month, y.day, 16, 15),
      ),
      AppNotification(
        id: '',
        userId: uid,
        title: 'Community update',
        body: 'Career Club shared this week\u2019s schedule.',
        type: NotificationType.community,
        isRead: true,
        createdAt: DateTime(y.year, y.month, y.day, 11, 30),
      ),
    ];

    final batch = _db.batch();
    for (final n in items) {
      batch.set(_col.doc(), n.toMap());
    }
    await batch.commit();
  }
}
