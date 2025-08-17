import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'admin_user_details.dart';

class AdminUsers extends StatelessWidget {
  const AdminUsers({super.key});

  Stream<List<Map<String, dynamic>>> _regularUsers() {
    return FirebaseFirestore.instance.collection('users').snapshots().map((snap) {
      final list = <Map<String, dynamic>>[];
      for (final d in snap.docs) {
        final data = d.data();
        final role = (data['role'] ?? '') as String;
        final isRegular = role.isEmpty ||
            role.toLowerCase() == 'user' ||
            (role.toLowerCase() != 'admin' && role.toLowerCase() != 'coach');
        if (isRegular) {
          list.add({'id': d.id, ...data});
        }
      }
      list.sort((a, b) =>
          (a['displayName'] ?? '').toString().compareTo((b['displayName'] ?? '').toString()));
      return list;
    });
  }

  Future<String> _coachName(String? coachId) async {
    if (coachId == null || coachId.isEmpty) return '-';
    final snap =
    await FirebaseFirestore.instance.collection('coaches').doc(coachId).get();
    if (!snap.exists) return coachId;
    return (snap.data()?['name'] ?? coachId) as String;
  }

  String _planText(dynamic planMonths) {
    if (planMonths is num) return '${planMonths.toInt()} months';
    if (planMonths is String && planMonths.trim().isNotEmpty) return planMonths.trim();
    return 'Not assigned';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text('Users'),
        centerTitle: true,
        elevation: 2,
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _regularUsers(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final users = snap.data ?? [];
          if (users.isEmpty) {
            return const Center(
              child: Text(
                'No users found.',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: users.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, i) {
              final u = users[i];
              final id = u['id'] as String;
              final name = (u['displayName'] ??
                  u['fullName'] ??
                  u['username'] ??
                  'User')
                  .toString();
              final age = u['age'];
              final weight = u['weight'];
              final coachId = (u['coachId'] ?? '').toString();
              final planText = _planText(u['planMonths']);

              return Card(
                elevation: 6,
                shadowColor: Colors.black26,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: ListTile(
                    leading: CircleAvatar(
                      radius: 26,
                      backgroundColor: Colors.deepPurple.shade100,
                      child: Text(
                        name.isNotEmpty ? name[0].toUpperCase() : '?',
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                    ),
                    title: Text(
                      name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: FutureBuilder<String>(
                      future: _coachName(coachId),
                      builder: (context, coachSnap) {
                        final coach = coachSnap.data ?? '-';
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                const Icon(Icons.cake,
                                    size: 16, color: Colors.deepPurple),
                                const SizedBox(width: 6),
                                Text('Age: ${age ?? '-'}'),
                              ],
                            ),
                            Row(
                              children: [
                                const Icon(Icons.monitor_weight,
                                    size: 16, color: Colors.deepPurple),
                                const SizedBox(width: 6),
                                Text('Weight: ${weight ?? '-'}'),
                              ],
                            ),
                            Row(
                              children: [
                                const Icon(Icons.local_activity,
                                    size: 16, color: Colors.deepPurple),
                                const SizedBox(width: 6),
                                Text('Plan: $planText'),
                              ],
                            ),
                            Row(
                              children: [
                                const Icon(Icons.person,
                                    size: 16, color: Colors.deepPurple),
                                const SizedBox(width: 6),
                                Text('Coach: $coach'),
                              ],
                            ),
                          ],
                        );
                      },
                    ),
                    trailing: const Icon(Icons.chevron_right,
                        color: Colors.deepPurple),
                    onTap: () => Navigator.of(context).push(
                      PageRouteBuilder(
                        transitionDuration: const Duration(milliseconds: 350),
                        pageBuilder: (_, animation, __) => FadeTransition(
                          opacity: animation,
                          child: AdminUserDetails(userId: id),
                        ),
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
