import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/coach.dart';

class CoachService {
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  // ===== existing =====
  Stream<List<Coach>> streamActiveCoaches() {
    return _db.collection('coaches')
        .where('active', isEqualTo: true)
        .snapshots()
        .map((s) => s.docs.map((d) => Coach.fromMap(d.id, d.data())).toList());
  }

  Stream<List<Coach>> streamAllCoaches() {
    return _db.collection('coaches')
        .snapshots()
        .map((s) => s.docs.map((d) => Coach.fromMap(d.id, d.data())).toList());
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> streamUsersOfCoach(String coachId) {
    return _db.collection('users').where('coachId', isEqualTo: coachId).snapshots();
  }

  // ===== minimal chat helpers =====
  String get myUid => _auth.currentUser!.uid;

  String buildChatId({required String coachId, required String userId}) => '${coachId}_$userId';

  Future<String> createOrGetThread({required String coachId, required String userId}) async {
    final chatId = buildChatId(coachId: coachId, userId: userId);
    final doc = _db.collection('trainer_chats').doc(chatId);
    final snap = await doc.get();
    if (!snap.exists) {
      await doc.set({
        'coachId': coachId,
        'userId': userId,
        'updatedAt': FieldValue.serverTimestamp(),
        'lastMessage': '',
        'lastSenderId': '',
      });
    }
    return chatId;
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> messages(String chatId) {
    return _db
        .collection('trainer_chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('createdAt')
        .snapshots();
  }

  Future<void> sendMessage({required String chatId, required String text}) async {
    final thread = _db.collection('trainer_chats').doc(chatId);
    final msg = thread.collection('messages').doc();

    final trimmed = text.trim();
    final batch = _db.batch();

    batch.set(msg, {
      'text': trimmed,
      'senderId': myUid,
      'createdAt': FieldValue.serverTimestamp(),
    });

    batch.update(thread, {
      'lastMessage': trimmed,
      'lastSenderId': myUid,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }
}
