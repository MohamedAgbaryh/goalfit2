import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'coach_details.dart';

class AdminHome extends StatelessWidget {
  const AdminHome({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Admin Dashboard")),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('coaches').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("No coaches found"));
          }

          final coaches = snapshot.data!.docs;

          return ListView.builder(
            itemCount: coaches.length,
            itemBuilder: (context, index) {
              final coach = coaches[index];
              final name = coach['name'] ?? 'Unknown';
              final capacity = coach['capacity'] ?? 0;
              final assignedCount = coach['assignedCount'] ?? 0;
              final available = capacity - assignedCount;

              return ListTile(
                title: Text(name),
                subtitle: Text("Assigned: $assignedCount / $capacity"),
                trailing: Text("Available: $available"),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          CoachDetails(coachId: coach.id, coachName: name),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
