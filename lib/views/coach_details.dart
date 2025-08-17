import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class CoachDetails extends StatelessWidget {
  final String coachId;
  final String coachName;

  const CoachDetails({super.key, required this.coachId, required this.coachName});

  Future<double> _calculateAverageRating() async {
    final ratingsSnapshot = await FirebaseFirestore.instance
        .collection('users')
        .where('coachId', isEqualTo: coachId)
        .get();

    if (ratingsSnapshot.docs.isEmpty) return 0;

    double total = 0;
    int count = 0;

    for (var doc in ratingsSnapshot.docs) {
      if (doc.data().containsKey('rating')) {
        total += doc['rating'];
        count++;
      }
    }

    return count == 0 ? 0 : total / count;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Coach: $coachName")),
      body: FutureBuilder<double>(
        future: _calculateAverageRating(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final avgRating = snapshot.data ?? 0;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ListTile(
                title: Text("Average Rating"),
                subtitle: Text("${avgRating.toStringAsFixed(1)} / 10"),
              ),
              const Divider(),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('users')
                      .where('coachId', isEqualTo: coachId)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return const Center(child: Text("No users assigned yet"));
                    }

                    final users = snapshot.data!.docs;

                    return ListView.builder(
                      itemCount: users.length,
                      itemBuilder: (context, index) {
                        final user = users[index];
                        final name = user['name'] ?? 'Unknown';
                        final rating = user['rating'] ?? 'No rating';
                        return ListTile(
                          title: Text(name),
                          subtitle: Text("Rating: $rating"),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
