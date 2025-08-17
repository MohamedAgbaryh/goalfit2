import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminUserDetails extends StatelessWidget {
  final String userId;
  const AdminUserDetails({super.key, required this.userId});

  Future<String?> _coachName(String? coachId) async {
    if (coachId == null || coachId.isEmpty) return null;
    final snap = await FirebaseFirestore.instance.collection('coaches').doc(coachId).get();
    if (!snap.exists) return coachId;
    return (snap.data()?['name'] ?? coachId) as String;
  }

  String _formatDate(dynamic ts) {
    if (ts is Timestamp) {
      final d = ts.toDate();
      return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    }
    return '-';
  }

  String _planText(dynamic planMonths) {
    if (planMonths is num) return '${planMonths.toInt()} months';
    if (planMonths is String && planMonths.trim().isNotEmpty) return planMonths.trim();
    return 'Not assigned';
  }

  @override
  Widget build(BuildContext context) {
    final userRef = FirebaseFirestore.instance.collection('users').doc(userId);
    final color = Colors.deepPurple;

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text('User Details'),
        elevation: 2,
        centerTitle: true,
      ),
      body: FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        future: userRef.get(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snap.hasData || !snap.data!.exists) {
            return const Center(child: Text('User not found'));
          }

          final u = snap.data!.data()!;
          final name = (u['displayName'] ?? u['fullName'] ?? u['username'] ?? 'User').toString();
          final age = (u['age'] ?? '-') as Object;
          final weight = u['weight'];
          final bmi = (u['bmi'] is num) ? (u['bmi'] as num).toDouble() : null;
          final rating = (u['coachRating'] is num) ? (u['coachRating'] as num).toDouble() : null;
          final role = (u['role'] ?? 'user') as String;
          final coachId = (u['coachId'] ?? '') as String?;
          final createdAt = u['createdAt'];
          final planText = _planText(u['planMonths']); //

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Header Card
              Card(
                elevation: 6,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        color.withOpacity(0.08),
                        color.withOpacity(0.02),
                      ],
                    ),
                  ),
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 34,
                        backgroundColor: color.withOpacity(0.15),
                        child: Text(
                          name.isNotEmpty ? name[0].toUpperCase() : '?',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: color.shade700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Icon(Icons.verified_user, size: 18, color: Colors.black54),
                                const SizedBox(width: 6),
                                _RoleChip(role: role),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // Info tiles (same data, upgraded visuals)
              _InfoTile(
                icon: Icons.cake,
                title: 'Age',
                value: '$age',
                accent: color,
              ),
              _InfoTile(
                icon: Icons.monitor_weight,
                title: 'Weight',
                value: weight == null ? '-' : '$weight',
                accent: color,
              ),
              _InfoTile(
                icon: Icons.local_activity,
                title: 'Current plan',
                value: planText,
                accent: color,
              ),
              _InfoTile(
                icon: Icons.monitor_weight_outlined,
                title: 'BMI',
                value: bmi == null ? '-' : bmi.toStringAsFixed(1),
                accent: color,
              ),
              FutureBuilder<String?>(
                future: _coachName(coachId),
                builder: (_, s) => _InfoTile(
                  icon: Icons.fitness_center,
                  title: 'Coach',
                  value: s.data ?? '-',
                  accent: color,
                ),
              ),
              _InfoTile(
                icon: Icons.star_rate_rounded,
                title: 'Coach rating',
                value: rating == null ? 'No rating' : '${rating.toStringAsFixed(1)}/10',
                accent: color,
              ),
              _InfoTile(
                icon: Icons.calendar_today,
                title: 'Joined',
                value: _formatDate(createdAt),
                accent: color,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final MaterialColor accent;

  const _InfoTile({
    required this.icon,
    required this.title,
    required this.value,
    this.accent = Colors.deepPurple,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 3,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          radius: 20,
          backgroundColor: accent.withOpacity(0.12),
          child: Icon(icon, color: accent),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Colors.black87),
        ),
        trailing: Text(
          value,
          textAlign: TextAlign.right,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 16,
            color: Colors.grey.shade900,
          ),
        ),
      ),
    );
  }
}

class _RoleChip extends StatelessWidget {
  final String role;
  const _RoleChip({required this.role});

  @override
  Widget build(BuildContext context) {
    final normalized = role.toLowerCase();
    Color bg;
    Color fg;

    if (normalized == 'admin') {
      bg = Colors.redAccent.withOpacity(0.12);
      fg = Colors.redAccent.shade200;
    } else if (normalized == 'coach') {
      bg = Colors.orangeAccent.withOpacity(0.12);
      fg = Colors.orange.shade600;
    } else {
      bg = Colors.green.withOpacity(0.12);
      fg = Colors.green.shade700;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: fg.withOpacity(0.25)),
      ),
      child: Text(
        role,
        style: TextStyle(
          color: fg,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
          fontSize: 12,
        ),
      ),
    );
  }
}
