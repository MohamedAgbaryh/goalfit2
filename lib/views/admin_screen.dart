import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class AdminScreen extends StatefulWidget {
  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  String? selectedUserId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Admin Dashboard", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.deepPurple.shade400,
        elevation: 0,
      ),
      body: Row(
        children: [
          // --- User List Side ---
          Container(
            width: 340,
            color: Colors.deepPurple.shade50,
            child: Column(
              children: [
                SizedBox(height: 18),
                Text("All Users", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Colors.deepPurple)),
                SizedBox(height: 8),
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance.collection('users').snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) return Center(child: CircularProgressIndicator());
                      final users = snapshot.data!.docs;
                      if (users.isEmpty) return Center(child: Text('No users found.'));
                      return ListView.separated(
                        separatorBuilder: (_, __) => Divider(height: 2),
                        itemCount: users.length,
                        itemBuilder: (context, idx) {
                          final user = users[idx];
                          final userData = user.data() as Map<String, dynamic>;
                          final name = userData['fullName'] ?? userData['username'] ?? "User";
                          final age = userData['age']?.toString() ?? "--";
                          final bmi = userData['bmi']?.toStringAsFixed(1) ?? "--";
                          final avatar = userData['avatarUrl'] ?? null;
                          // Check for new messages
                          return FutureBuilder<QuerySnapshot>(
                            future: FirebaseFirestore.instance
                                .collection('trainer_chats')
                                .doc(user.id)
                                .collection('messages')
                                .orderBy('date', descending: true)
                                .limit(1)
                                .get(),
                            builder: (context, chatSnap) {
                              bool hasNewMsg = false;
                              if (chatSnap.hasData && chatSnap.data!.docs.isNotEmpty) {
                                final msg = chatSnap.data!.docs.first.data() as Map<String, dynamic>;
                                // If last sender is 'user' => there is an unread for admin (basic logic, can be improved)
                                hasNewMsg = msg['sender'] == 'user';
                              }
                              return ListTile(
                                tileColor: selectedUserId == user.id ? Colors.deepPurple.shade100 : null,
                                leading: CircleAvatar(
                                  backgroundColor: Colors.deepPurple,
                                  backgroundImage: avatar != null ? NetworkImage(avatar) : null,
                                  child: avatar == null ? Icon(Icons.person, color: Colors.white) : null,
                                ),
                                title: Text(name, style: TextStyle(fontWeight: FontWeight.bold)),
                                subtitle: Text("Age: $age  |  BMI: $bmi"),
                                trailing: Stack(
                                  children: [
                                    Icon(Icons.message, color: hasNewMsg ? Colors.orange : Colors.deepPurple),
                                    if (hasNewMsg)
                                      Positioned(
                                        right: 0,
                                        top: 0,
                                        child: Container(
                                          width: 10,
                                          height: 10,
                                          decoration: BoxDecoration(
                                            color: Colors.orange,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                onTap: () {
                                  setState(() {
                                    selectedUserId = user.id;
                                  });
                                },
                              );
                            },
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          // --- User Info & Chat Side ---
          Expanded(
            child: Container(
              color: Colors.grey.shade50,
              child: selectedUserId == null
                  ? Center(
                child: Text(
                  "Select a user to view details",
                  style: TextStyle(fontSize: 21, color: Colors.deepPurple.shade200, fontWeight: FontWeight.bold),
                ),
              )
                  : AdminUserDetail(userId: selectedUserId!),
            ),
          ),
        ],
      ),
    );
  }
}

// ---- User Details & Chat Panel ----
class AdminUserDetail extends StatefulWidget {
  final String userId;
  const AdminUserDetail({required this.userId});

  @override
  State<AdminUserDetail> createState() => _AdminUserDetailState();
}

class _AdminUserDetailState extends State<AdminUserDetail> {
  final TextEditingController _msgCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();

  void _sendAdminMessage() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty) return;
    _msgCtrl.clear();

    await FirebaseFirestore.instance
        .collection('trainer_chats')
        .doc(widget.userId)
        .collection('messages')
        .add({
      'sender': 'admin',
      'name': 'Admin',
      'text': text,
      'date': FieldValue.serverTimestamp(),
    });

    Future.delayed(Duration(milliseconds: 300), () {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: Duration(milliseconds: 350),
          curve: Curves.easeOut,
        );
      }
    });
  }

  String _formatTimestamp(dynamic date) {
    if (date == null) return '';
    DateTime dt;
    if (date is Timestamp) {
      dt = date.toDate();
    } else if (date is DateTime) {
      dt = date;
    } else {
      return '';
    }
    return DateFormat("MM-dd HH:mm").format(dt);
  }

  int? _daysLeft(DateTime? start, int? months) {
    if (start == null || months == null) return null;
    final end = DateTime(start.year, start.month + months, start.day);
    final left = end.difference(DateTime.now()).inDays;
    return left > 0 ? left : 0;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('users').doc(widget.userId).snapshots(),
      builder: (context, userSnap) {
        if (!userSnap.hasData) return Center(child: CircularProgressIndicator());
        final user = userSnap.data!.data() as Map<String, dynamic>? ?? {};
        final name = user['fullName'] ?? user['username'] ?? "User";
        final age = user['age']?.toString() ?? "--";
        final bmi = user['bmi']?.toStringAsFixed(1) ?? "--";
        final avatar = user['avatarUrl'];
        final planMonths = user['planMonths'];
        DateTime? planStart;
        if (user['programStartDate'] != null) {
          if (user['programStartDate'] is Timestamp) {
            planStart = user['programStartDate'].toDate();
          } else if (user['programStartDate'] is DateTime) {
            planStart = user['programStartDate'];
          }
        }
        final leftDays = _daysLeft(planStart, planMonths);

        return Padding(
          padding: const EdgeInsets.all(18.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- User Info Card ---
              Card(
                elevation: 5,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                child: Padding(
                  padding: const EdgeInsets.all(18.0),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: Colors.deepPurple,
                        backgroundImage: avatar != null ? NetworkImage(avatar) : null,
                        radius: 38,
                        child: avatar == null ? Icon(Icons.person, size: 38, color: Colors.white) : null,
                      ),
                      SizedBox(width: 22),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 23)),
                          SizedBox(height: 5),
                          Text("Age: $age", style: TextStyle(fontSize: 16, color: Colors.grey[700])),
                          Text("BMI: $bmi", style: TextStyle(fontSize: 16, color: Colors.grey[700])),
                          Text("Plan: ${planMonths ?? '--'} month(s)", style: TextStyle(fontSize: 16, color: Colors.grey[700])),
                          Text("Days Left: ${leftDays ?? '--'}", style: TextStyle(fontSize: 16, color: Colors.grey[700])),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 18),
              Text("Trainer/User Chat", style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: Colors.deepPurple)),
              SizedBox(height: 5),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.deepPurple.shade50,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('trainer_chats')
                        .doc(widget.userId)
                        .collection('messages')
                        .orderBy('date')
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) return Center(child: CircularProgressIndicator());
                      final msgs = snapshot.data!.docs;
                      if (msgs.isEmpty) {
                        return Center(child: Text("No messages yet.", style: TextStyle(color: Colors.deepPurple)));
                      }
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (_scrollCtrl.hasClients) {
                          _scrollCtrl.jumpTo(_scrollCtrl.position.maxScrollExtent);
                        }
                      });
                      return ListView.builder(
                        controller: _scrollCtrl,
                        padding: EdgeInsets.all(14),
                        itemCount: msgs.length,
                        itemBuilder: (context, idx) {
                          final msg = msgs[idx].data() as Map<String, dynamic>;
                          final isAdmin = msg['sender'] == 'admin';
                          final isUser = msg['sender'] == 'user';
                          final isTrainer = msg['sender'] == 'trainer';
                          String senderLabel = isAdmin
                              ? "Admin"
                              : isTrainer
                              ? "Trainer"
                              : "User";
                          Icon senderIcon = isAdmin
                              ? Icon(Icons.shield, color: Colors.orange, size: 22)
                              : isTrainer
                              ? Icon(Icons.fitness_center, color: Colors.purple, size: 22)
                              : Icon(Icons.person, color: Colors.grey[700], size: 22);

                          return Align(
                            alignment: isAdmin
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                mainAxisAlignment: isAdmin
                                    ? MainAxisAlignment.end
                                    : MainAxisAlignment.start,
                                children: [
                                  if (!isAdmin) senderIcon,
                                  if (!isAdmin) SizedBox(width: 8),
                                  IntrinsicWidth(
                                    child: ConstrainedBox(
                                      constraints: BoxConstraints(
                                        minWidth: 38,
                                        maxWidth: MediaQuery.of(context).size.width * 0.54,
                                      ),
                                      child: Container(
                                        padding: EdgeInsets.symmetric(vertical: 10, horizontal: 15),
                                        decoration: BoxDecoration(
                                          color: isAdmin
                                              ? Colors.orange.withOpacity(0.85)
                                              : isTrainer
                                              ? Colors.deepPurple.withOpacity(0.88)
                                              : Colors.white.withOpacity(0.93),
                                          borderRadius: BorderRadius.only(
                                            topLeft: Radius.circular(isAdmin ? 18 : 7),
                                            topRight: Radius.circular(isAdmin ? 7 : 18),
                                            bottomLeft: Radius.circular(15),
                                            bottomRight: Radius.circular(15),
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withOpacity(0.09),
                                              blurRadius: 5,
                                              offset: Offset(1, 3),
                                            ),
                                          ],
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              msg['text'] ?? "",
                                              style: TextStyle(
                                                color: isAdmin
                                                    ? Colors.white
                                                    : isTrainer
                                                    ? Colors.white
                                                    : Colors.black,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 16,
                                              ),
                                            ),
                                            SizedBox(height: 5),
                                            Align(
                                              alignment: Alignment.bottomRight,
                                              child: Text(
                                                _formatTimestamp(msg['date']),
                                                style: TextStyle(
                                                  color: Colors.grey.shade700,
                                                  fontSize: 11,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (isAdmin) SizedBox(width: 8),
                                  if (isAdmin) senderIcon,
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
              // --- Send Message as Admin ---
              Container(
                padding: EdgeInsets.only(left: 8, right: 8, bottom: 4, top: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _msgCtrl,
                        minLines: 1,
                        maxLines: 5,
                        style: TextStyle(fontSize: 17, fontFamily: 'Poppins'),
                        decoration: InputDecoration(
                          hintText: "Type a message as Admin...",
                          hintStyle: TextStyle(color: Colors.deepPurple.shade200),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: Colors.orange, width: 1.5),
                          ),
                          filled: true,
                          fillColor: Colors.orange.shade50,
                          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        ),
                        onSubmitted: (_) => _sendAdminMessage(),
                      ),
                    ),
                    SizedBox(width: 8),
                    ClipOval(
                      child: Material(
                        color: Colors.orange,
                        child: InkWell(
                          onTap: _sendAdminMessage,
                          child: SizedBox(
                            width: 45,
                            height: 45,
                            child: Icon(Icons.send, color: Colors.white, size: 23),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
