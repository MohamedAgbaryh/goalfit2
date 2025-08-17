import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'admin_users.dart';
import 'admin_coaches.dart';

class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});

  Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>> _usersStream() =>
      FirebaseFirestore.instance.collection('users').snapshots().map((s) => s.docs);

  Stream<int> _coachesCount() => FirebaseFirestore.instance
      .collection('coaches')
      .snapshots()
      .map((s) => s.docs.length);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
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
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
          stream: _usersStream(),
          builder: (context, usersSnap) {
            if (usersSnap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final users = usersSnap.data ?? [];

            // ✅ Count logic
            int totalUsers = users.length;
            int admins = 0;
            int regulars = 0;
            int coaches = 0;

            for (final d in users) {
              final r = (d.data()['role'] ?? '').toString().toLowerCase();
              if (r == 'admin') {
                admins++;
              } else if (r == 'coach') {
                coaches++;
              } else {
                // everything else is a "regular user"
                regulars++;
              }
            }

            return ListView(
              children: [
                // Overview
                Text('Overview', style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 12),

                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: const LinearGradient(
                      colors: [Colors.indigo, Colors.deepPurple],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _metricTile(Icons.people, 'Total users', '$totalUsers', Colors.white),
                      _metricTile(Icons.person, 'Regular users', '$regulars', Colors.white),
                      _metricTile(Icons.fitness_center, 'Coaches', '$coaches', Colors.white),
                      _metricTile(Icons.admin_panel_settings, 'Admins', '$admins', Colors.white),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Quick navigation
                Text('Manage', style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: _navCard(
                        context,
                        title: 'Users',
                        subtitle: 'View & manage all regular users',
                        icon: Icons.people_outline,
                        color: Colors.indigo,
                        onTap: () {
                          Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AdminUsers()));
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _navCard(
                        context,
                        title: 'Coaches',
                        subtitle: 'Ratings & assigned users',
                        icon: Icons.fitness_center,
                        color: Colors.deepPurple,
                        onTap: () {
                          Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AdminCoaches()));
                        },
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _metricTile(IconData icon, String label, String value, Color textColor) {
    return Column(
      children: [
        CircleAvatar(
          radius: 24,
          backgroundColor: Colors.white.withOpacity(0.2),
          child: Icon(icon, color: Colors.white, size: 26),
        ),
        const SizedBox(height: 8),
        Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: textColor)),
        Text(label, style: TextStyle(fontSize: 12, color: textColor.withOpacity(0.8))),
      ],
    );
  }

  Widget _navCard(BuildContext context,
      {required String title,
        required String subtitle,
        required IconData icon,
        required Color color,
        required VoidCallback onTap}) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: color.withOpacity(0.15),
                child: Icon(icon, color: color, size: 30),
              ),
              const SizedBox(height: 12),
              Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(subtitle,
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                  textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}
