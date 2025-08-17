import 'package:cloud_firestore/cloud_firestore.dart';

class UserService {
  final _db = FirebaseFirestore.instance;

  /// Average rating for a coach from users.coachRating (0–10).
  Stream<double?> streamCoachAverageRating(String coachId) {
    return _db.collection('users')
        .where('coachId', isEqualTo: coachId)
        .snapshots()
        .map((snap) {
      final scores = <double>[];
      for (final d in snap.docs) {
        final v = d.data()['coachRating'];
        if (v is num) {
          final s = v.toDouble();
          if (s >= 0 && s <= 10) scores.add(s);
        }
      }
      if (scores.isEmpty) return null;
      final sum = scores.fold<double>(0.0, (a, b) => a + b);
      return sum / scores.length;
    });
  }
}
