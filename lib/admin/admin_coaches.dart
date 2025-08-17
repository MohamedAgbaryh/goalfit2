import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'admin_coach_details.dart';

class AdminCoaches extends StatelessWidget {
  const AdminCoaches({super.key});

  // ─── Streams ──────────────────────────────────────────────
  Stream<double?> _avgRating(String coachId) =>
      FirebaseFirestore.instance.collection('users')
          .where('coachId', isEqualTo: coachId)
          .snapshots()
          .map((snap) {
        double sum = 0; int cnt = 0;
        for (final d in snap.docs) {
          final v = d.data()['coachRating'];
          if (v is num) {
            final s = v.toDouble();
            if (s >= 0 && s <= 10) {
              sum += s; cnt++;
            }
          }
        }
        if (cnt == 0) return null;
        return sum / cnt;
      });

  Stream<int> _assignedCount(String coachId) =>
      FirebaseFirestore.instance.collection('users')
          .where('coachId', isEqualTo: coachId)
          .snapshots()
          .map((s) => s.docs.length);

  // ─── Build ──────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final coachesRef = FirebaseFirestore.instance.collection('coaches');

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text(
          'Coaches',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.deepPurple, Colors.indigo],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: coachesRef.orderBy('name').snapshots(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snap.data?.docs ?? [];
          if (docs.isEmpty) {
            return const Center(
              child: Text(
                'No coaches found.',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, i) {
              final d = docs[i];
              final c = d.data();
              final coachId = d.id;
              final name = (c['name'] ?? 'Coach') as String;
              final capacity = (c['capacity'] ?? 0) as int;

              return Card(
                elevation: 5,
                shadowColor: Colors.black26,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(16),
                  leading: CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.deepPurple.shade100,
                    child: const Icon(Icons.fitness_center, color: Colors.deepPurple, size: 28),
                  ),
                  title: Text(
                    name,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  subtitle: StreamBuilder<double?>(
                    stream: _avgRating(coachId),
                    builder: (context, rSnap) {
                      final avg = rSnap.data;
                      return StreamBuilder<int>(
                        stream: _assignedCount(coachId),
                        builder: (context, aSnap) {
                          final assigned = aSnap.data ?? 0;
                          final ratio = capacity > 0
                              ? (assigned / capacity).clamp(0, 1).toDouble()
                              : 0.0;

                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.people_alt, size: 16, color: Colors.deepPurple),
                                    const SizedBox(width: 6),
                                    Text('Assigned: $assigned / $capacity'),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: LinearProgressIndicator(
                                    value: ratio,
                                    minHeight: 8,
                                    backgroundColor: Colors.grey.shade300,
                                    valueColor: AlwaysStoppedAnimation(Colors.deepPurple),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    const Icon(Icons.star_rate_rounded, size: 16, color: Colors.amber),
                                    const SizedBox(width: 6),
                                    Text(avg == null
                                        ? 'No rating'
                                        : 'Rating: ${avg.toStringAsFixed(1)}/10'),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
                  trailing: const Icon(Icons.chevron_right, color: Colors.deepPurple),
                  onTap: () => Navigator.of(context).push(
                    PageRouteBuilder(
                      transitionDuration: const Duration(milliseconds: 350),
                      pageBuilder: (_, animation, __) => FadeTransition(
                        opacity: animation,
                        child: AdminCoachDetails(coachId: coachId, coachName: name),
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
