// lib/views/coach_inbox.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/coach_service.dart';
import 'coach_chat_screen.dart';

class CoachInboxScreen extends StatelessWidget {
  CoachInboxScreen({super.key});

  final _coachSvc = CoachService();
  final _auth = FirebaseAuth.instance;

  String get coachUid => _auth.currentUser!.uid;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Coach Inbox')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _coachSvc.streamUsersOfCoach(coachUid),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snap.data?.docs ?? [];
          if (docs.isEmpty) {
            return const Center(child: Text('No trainees yet'));
          }

          return ListView.separated(
            itemCount: docs.length,
            separatorBuilder: (_, __) => const Divider(height: 0),
            itemBuilder: (context, i) {
              final d = docs[i];
              final data = d.data();
              final userId = d.id;
              final name = (data['displayName'] ?? data['username'] ?? userId) as String;

              return ListTile(
                leading: const CircleAvatar(child: Icon(Icons.person)),
                title: Text(name),
                subtitle: const Text('Tap to open chat'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  final chatId = await _coachSvc.createOrGetThread(
                    coachId: coachUid,
                    userId: userId,
                  );

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CoachChatScreen(
                        chatId: chatId,
                        coachId: coachUid,
                        userId: userId,
                        userDisplayName: name,
                      ),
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
