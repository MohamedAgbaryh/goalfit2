import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminCoachDetails extends StatelessWidget {
  final String coachId;
  final String coachName;
  const AdminCoachDetails({super.key, required this.coachId, required this.coachName});

  // ----- Streams for stats -----
  Stream<int> _assignedCount() => FirebaseFirestore.instance
      .collection('users')
      .where('coachId', isEqualTo: coachId)
      .snapshots()
      .map((s) => s.docs.length);

  Stream<double?> _avgRating() => FirebaseFirestore.instance
      .collection('users')
      .where('coachId', isEqualTo: coachId)
      .snapshots()
      .map((snap) {
    double sum = 0;
    int cnt = 0;
    for (final d in snap.docs) {
      final v = d.data()['coachRating'];
      if (v is num) {
        final s = v.toDouble();
        if (s >= 0 && s <= 10) {
          sum += s;
          cnt++;
        }
      }
    }
    if (cnt == 0) return null;
    return sum / cnt;
  });

  // ----- Helpers for timestamps -----
  /// Try to pull any reasonable timestamp field from the doc.
  dynamic _pickJoinField(Map<String, dynamic> c) {
    return c['joinedAt'] ??
        c['createdAt'] ??
        c['created_at'] ??
        c['created at'] ??   // just in case someone used a spaced key
        c['startedAt'];
  }

  DateTime? _toDate(dynamic ts) {
    if (ts == null) return null;
    if (ts is Timestamp) return ts.toDate();
    if (ts is String) {
      // allow ISO strings
      final parsed = DateTime.tryParse(ts);
      return parsed;
    }
    if (ts is int) {
      // treat as milliseconds since epoch if it looks like a big number
      return DateTime.fromMillisecondsSinceEpoch(ts);
    }
    if (ts is Map && ts['seconds'] is int) {
      // Firestore Timestamp-like map {seconds, nanoseconds}
      final seconds = ts['seconds'] as int;
      final nanos = (ts['nanoseconds'] ?? 0) as int;
      return DateTime.fromMillisecondsSinceEpoch(seconds * 1000 + (nanos ~/ 1000000));
    }
    return null;
  }

  String _fmtDate(dynamic ts) {
    final d = _toDate(ts);
    if (d == null) return '—';
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  String _tenure(dynamic ts) {
    final start = _toDate(ts);
    if (start == null) return 'Unknown';
    final days = DateTime.now().difference(start).inDays;
    final years = days ~/ 365;
    final months = (days % 365) ~/ 30;
    if (years > 0) return months > 0 ? '$years yr $months mo' : '$years yr';
    if (months > 0) return '$months mo';
    return '$days d';
  }

  @override
  Widget build(BuildContext context) {
    final coachRef = FirebaseFirestore.instance.collection('coaches').doc(coachId);
    final usersRef = FirebaseFirestore.instance.collection('users').where('coachId', isEqualTo: coachId);

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: Text(coachName, style: const TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.indigo,
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: coachRef.snapshots(),
        builder: (context, coachSnap) {
          if (coachSnap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!coachSnap.hasData || !coachSnap.data!.exists) {
            return const Center(child: Text('Coach not found'));
          }
          final c = coachSnap.data!.data()!;
          final capacity = (c['capacity'] ?? 0) as int;

          // ✅ use any of: joinedAt / createdAt / created_at / created at / startedAt
          final startedAt = _pickJoinField(c);

          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // --- Profile Card ---
                Card(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 3,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const CircleAvatar(
                          radius: 32,
                          backgroundColor: Colors.indigo,
                          child: Icon(Icons.fitness_center, color: Colors.white, size: 30),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(coachName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  const Icon(Icons.event, size: 16, color: Colors.black54),
                                  const SizedBox(width: 6),
                                  Text('Since: ${_fmtDate(startedAt)}',
                                      style: const TextStyle(color: Colors.black54)),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(Icons.timer, size: 16, color: Colors.black54),
                                  const SizedBox(width: 6),
                                  Text('Tenure: ${_tenure(startedAt)}',
                                      style: const TextStyle(color: Colors.black54)),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // --- Stats Cards ---
                Row(
                  children: [
                    Expanded(
                      child: Card(
                        color: Colors.indigo[50],
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: StreamBuilder<int>(
                            stream: _assignedCount(),
                            builder: (_, s) {
                              final assigned = s.data ?? 0;
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Assigned Users', style: TextStyle(fontSize: 13, color: Colors.black54)),
                                  const SizedBox(height: 6),
                                  Text('$assigned / $capacity',
                                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                ],
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Card(
                        color: Colors.amber[50],
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: StreamBuilder<double?>(
                            stream: _avgRating(),
                            builder: (_, s) {
                              final avg = s.data;
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Average Rating', style: TextStyle(fontSize: 13, color: Colors.black54)),
                                  const SizedBox(height: 6),
                                  Text(
                                    avg == null ? 'No rating' : '⭐ ${avg.toStringAsFixed(2)}/10',
                                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // --- Assigned Users List ---
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Assigned Users', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: usersRef.snapshots(),
                    builder: (context, snap) {
                      if (snap.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final docs = snap.data?.docs ?? [];
                      if (docs.isEmpty) {
                        return const Center(child: Text('No users assigned yet.'));
                      }

                      final users = docs.map((d) => d.data()).toList()
                        ..sort((a, b) => (a['displayName'] ?? '')
                            .toString()
                            .compareTo((b['displayName'] ?? '').toString()));

                      return ListView.separated(
                        itemCount: users.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          final u = users[i];
                          final name = (u['displayName'] ?? u['fullName'] ?? u['username'] ?? 'User').toString();
                          final rating = (u['coachRating'] is num) ? (u['coachRating'] as num).toDouble() : null;

                          return Card(
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            child: ListTile(
                              leading: const CircleAvatar(
                                backgroundColor: Colors.indigo,
                                child: Icon(Icons.person, color: Colors.white),
                              ),
                              title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
                              subtitle: Text(rating == null ? 'No rating' : 'Rating: ${rating.toStringAsFixed(1)}/10'),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
