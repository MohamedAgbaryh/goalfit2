import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Lightweight helpers embedded here so you don't have to create new files.
class UserService {
  final _db = FirebaseFirestore.instance;

  Stream<int> streamCoachAssignedCount(String coachId) {
    return _db
        .collection('users')
        .where('coachId', isEqualTo: coachId)
        .snapshots()
        .map((s) => s.docs.length);
  }

  Stream<double?> streamCoachAverageRating(String coachId) {
    return _db
        .collection('users')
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

class CoachLite {
  final String id;
  final String name;
  final int capacity;
  final bool active;
  CoachLite({
    required this.id,
    required this.name,
    required this.capacity,
    required this.active,
  });
  factory CoachLite.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final data = d.data() ?? {};
    return CoachLite(
      id: d.id,
      name: (data['name'] ?? '') as String,
      capacity: (data['capacity'] ?? 0) as int,
      active: (data['active'] ?? true) as bool,
    );
  }
}

class TrainerFeedbackScreen extends StatefulWidget {
  @override
  State<TrainerFeedbackScreen> createState() => _TrainerFeedbackScreenState();
}

class _TrainerFeedbackScreenState extends State<TrainerFeedbackScreen>
    with TickerProviderStateMixin {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final _db = FirebaseFirestore.instance;

  String get userUid => FirebaseAuth.instance.currentUser!.uid;

  // Coach picker helpers
  final _userSvc = UserService();
  String? _selectedCoachId;

  // Shared chat thread id (coachUid_userUid)
  String? _chatId;
  String? _coachId; // cache for quick checks
  bool _ensuring = false;
  bool _sending = false;

  late final AnimationController _headerAnim =
  AnimationController(vsync: this, duration: const Duration(milliseconds: 600))
    ..forward();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _bootstrap();
    });
  }

  @override
  void dispose() {
    _headerAnim.dispose();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    try {
      final me = await _db.collection('users').doc(userUid).get();
      _coachId = me.data()?['coachId'] as String?;
      if ((_coachId == null || _coachId!.isEmpty) && mounted) {
        await _showCoachPickerBlocking();
      }
      await _ensureChat();
    } catch (e) {
      _toast('Error initializing chat: $e');
    }
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  // Build and/or create the chat thread doc {coachId,userId}
  Future<void> _ensureChat() async {
    if (_ensuring) return;
    _ensuring = true;
    try {
      final me = await _db.collection('users').doc(userUid).get();
      _coachId = me.data()?['coachId'] as String?;
      if (_coachId == null || _coachId!.isEmpty) {
        setState(() => _chatId = null);
        return;
      }

      final id = '${_coachId}_$userUid';
      final threadRef = _db.collection('trainer_chats').doc(id);

      // Create if missing, update if exists — no read required (compatible with rules)
      await threadRef.set({
        'coachId': _coachId,
        'userId': userUid,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      setState(() => _chatId = id);
    } catch (e) {
      _toast('Could not ensure chat thread: $e');
    } finally {
      _ensuring = false;
    }
  }

  /// Blocking dialog to choose a coach.
  Future<void> _showCoachPickerBlocking() async {
    _selectedCoachId = null;

    Future<Map<String, dynamic>> _coachStats(String coachId) async {
      final usersSnap = await _db
          .collection('users')
          .where('coachId', isEqualTo: coachId)
          .get();
      final used = usersSnap.docs.length;

      double sum = 0;
      int cnt = 0;
      for (final d in usersSnap.docs) {
        final v = d.data()['coachRating'];
        if (v is num) {
          final s = v.toDouble();
          if (s >= 0 && s <= 10) {
            sum += s;
            cnt++;
          }
        }
      }
      final avg = cnt == 0 ? null : (sum / cnt);

      final coachSnap = await _db.collection('coaches').doc(coachId).get();
      final capacity = (coachSnap.data()?['capacity'] ?? 0) as int;

      return {'used': used, 'capacity': capacity, 'avg': avg};
    }

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return Directionality(
          textDirection: TextDirection.ltr,
          child: AnimatedScale(
            duration: const Duration(milliseconds: 300),
            scale: 1,
            child: AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              title: const Text('Choose your coach'),
              content: SizedBox(
                width: 420,
                child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: _db.collection('coaches').snapshots(),
                  builder: (context, snap) {
                    if (snap.hasError) {
                      return Text(
                        'Error loading coaches: ${snap.error}',
                        style: const TextStyle(color: Colors.red),
                      );
                    }
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const SizedBox(
                        height: 80,
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }

                    final docs = snap.data?.docs ?? [];
                    if (docs.isEmpty) {
                      return const Text('No coaches are available right now.');
                    }

                    final coaches = docs.map((d) => CoachLite.fromDoc(d)).toList();

                    return StatefulBuilder(
                      builder: (context, setInner) {
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            DropdownButtonFormField<String>(
                              decoration: const InputDecoration(
                                labelText: 'Coach',
                                border: OutlineInputBorder(),
                              ),
                              value: _selectedCoachId,
                              items: coaches
                                  .map((c) => DropdownMenuItem<String>(
                                value: c.id,
                                child: Text(
                                  c.name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ))
                                  .toList(),
                              onChanged: (v) => setInner(() => _selectedCoachId = v),
                              validator: (v) => (v == null || v.isEmpty)
                                  ? 'Please choose a coach'
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            if (_selectedCoachId != null)
                              FutureBuilder<Map<String, dynamic>>(
                                future: _coachStats(_selectedCoachId!),
                                builder: (context, statsSnap) {
                                  if (statsSnap.connectionState ==
                                      ConnectionState.waiting) {
                                    return const Padding(
                                      padding: EdgeInsets.symmetric(vertical: 8),
                                      child: LinearProgressIndicator(minHeight: 2),
                                    );
                                  }
                                  final stats = statsSnap.data ?? {};
                                  final used = stats['used'] ?? 0;
                                  final capacity = stats['capacity'] ?? 0;
                                  final avg = stats['avg'] as double?;
                                  return AnimatedOpacity(
                                    duration: const Duration(milliseconds: 250),
                                    opacity: 1,
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('Capacity: $used/$capacity',
                                            style: const TextStyle(fontSize: 13)),
                                        Text(
                                          avg == null
                                              ? 'Average rating: No rating'
                                              : 'Average rating: ${avg.toStringAsFixed(1)}/10',
                                          style: const TextStyle(fontSize: 13),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              )
                            else
                              const Text(
                                'Pick a coach to see capacity and average rating.',
                                style: TextStyle(fontSize: 12, color: Colors.black54),
                              ),
                          ],
                        );
                      },
                    );
                  },
                ),
              ),
              actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Close'),
                ),
                FilledButton.tonalIcon(
                  icon: const Icon(Icons.check),
                  label: const Text('Confirm'),
                  onPressed: () async {
                    if (_selectedCoachId == null) return;

                    final coachId = _selectedCoachId!;

                    // Live capacity check (block if full)
                    final usersQ = await _db
                        .collection('users')
                        .where('coachId', isEqualTo: coachId)
                        .get();
                    final used = usersQ.docs.length;

                    final coachSnap =
                    await _db.collection('coaches').doc(coachId).get();
                    if (!coachSnap.exists) {
                      await showDialog(
                        context: context,
                        builder: (_) => const AlertDialog(
                          title: Text('Coach not found'),
                          content: Text('Please choose another coach.'),
                        ),
                      );
                      return;
                    }
                    final capacity = (coachSnap.data()!['capacity'] ?? 0) as int;

                    if (used >= capacity) {
                      await showDialog(
                        context: context,
                        builder: (_) => const AlertDialog(
                          title: Text('Coach is full'),
                          content: Text(
                            'This coach is currently full. Please choose another coach from the menu.',
                          ),
                        ),
                      );
                      return;
                    }

                    // Assign and close
                    await _db
                        .collection('users')
                        .doc(userUid)
                        .set({'coachId': coachId}, SetOptions(merge: true));
                    if (mounted) Navigator.of(context).pop();

                    // Ensure thread now that a coach is set
                    await _ensureChat();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Rate coach dialog (0..10, 0.5 steps).
  Future<void> _showRateCoachDialog() async {
    final me = await _db.collection('users').doc(userUid).get();
    final coachId = me.data()?['coachId'] as String?;
    if (coachId == null || coachId.isEmpty) {
      await showDialog(
        context: context,
        builder: (_) => const AlertDialog(
          title: Text('No coach selected'),
          content: Text('Please choose a coach first.'),
        ),
      );
      if (mounted) await _showCoachPickerBlocking();
      return;
    }

    double tempRating = 8.0;
    await showDialog(
      context: context,
      builder: (ctx) {
        return Directionality(
          textDirection: TextDirection.ltr,
          child: AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            title: const Text('Rate your coach'),
            content: StatefulBuilder(
              builder: (context, setInner) {
                return SizedBox(
                  width: 420,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Select a rating from 0 to 10',
                          style: TextStyle(color: Colors.grey.shade700)),
                      const SizedBox(height: 12),
                      Slider(
                        min: 0.0,
                        max: 10.0,
                        divisions: 20,
                        value: tempRating,
                        label: tempRating.toStringAsFixed(1),
                        onChanged: (v) => setInner(() => tempRating = v),
                      ),
                      Text('Rating: ${tempRating.toStringAsFixed(1)} / 10'),
                    ],
                  ),
                );
              },
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton.tonal(
                onPressed: () async {
                  await _db.collection('users').doc(userUid).set({
                    'coachRating': double.parse(tempRating.toStringAsFixed(1)),
                    'coachRatedAt': FieldValue.serverTimestamp(),
                  }, SetOptions(merge: true));

                  if (mounted) Navigator.of(ctx).pop();
                  _toast('Thanks! Your rating has been saved.');
                },
                child: const Text('Submit'),
              ),
            ],
          ),
        );
      },
    );
  }

  // Send to shared thread
  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    if (_chatId == null) {
      _toast('No chat is ready yet. Please choose a coach first.');
      return;
    }
    _controller.clear();
    setState(() => _sending = true);

    try {
      final threadRef = _db.collection('trainer_chats').doc(_chatId);
      await threadRef.collection('messages').add({
        'text': text,
        'senderId': userUid,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // update thread summary (best effort)
      await threadRef.set({
        'lastMessage': text,
        'lastSenderId': userUid,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Scroll to bottom after short delay
      Future.delayed(const Duration(milliseconds: 250), () {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOutCubic,
          );
        }
      });
    } catch (e) {
      _toast('Failed to send: $e');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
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
    String m = dt.month.toString().padLeft(2, '0');
    String d = dt.day.toString().padLeft(2, '0');
    String h = dt.hour.toString().padLeft(2, '0');
    String min = dt.minute.toString().padLeft(2, '0');
    return "$m-$d $h:$min";
  }

  @override
  Widget build(BuildContext context) {
    final noCoach = (_coachId == null || _coachId!.isEmpty);

    return Scaffold(
      backgroundColor: Colors.deepPurple.shade50,
      appBar: AppBar(
        backgroundColor: Colors.deepPurple.shade400.withOpacity(0.97),
        elevation: 0,
        titleSpacing: 0,
        title: FadeTransition(
          opacity: CurvedAnimation(parent: _headerAnim, curve: Curves.easeOut),
          child: Row(
            children: const [
              SizedBox(width: 8),
              Icon(Icons.fitness_center, color: Colors.white, size: 30),
              SizedBox(width: 10),
              Text(
                "Trainer Chat",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 21,
                  fontFamily: 'Poppins-Bold',
                  color: Colors.white,
                  shadows: [
                    Shadow(blurRadius: 5, color: Colors.black26, offset: Offset(2, 2))
                  ],
                ),
              ),
            ],
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white, size: 26),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            tooltip: 'Rate coach',
            icon: const Icon(Icons.star_rate, color: Colors.white),
            onPressed: _showRateCoachDialog,
          ),
        ],
      ),
      body: Stack(
        children: [
          // Background image + soft gradient overlay
          Positioned.fill(
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset('assets/images/trainerfeedback.png', fit: BoxFit.cover),
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.white.withOpacity(0.90),
                        Colors.white.withOpacity(0.85),
                        Colors.white.withOpacity(0.80),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Column(
            children: [
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  child: noCoach
                      ? Center(
                    key: const ValueKey('noCoach'),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'No coach selected yet.',
                          style: TextStyle(
                            color: Colors.deepPurple,
                            fontWeight: FontWeight.w600,
                            fontSize: 18,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ElevatedButton.icon(
                          onPressed: () async {
                            await _showCoachPickerBlocking();
                            await _ensureChat();
                          },
                          icon: const Icon(Icons.person_search),
                          label: const Text('Choose Coach'),
                        ),
                      ],
                    ),
                  )
                      : (_chatId == null)
                      ? const Center(
                    key: ValueKey('loading'),
                    child: CircularProgressIndicator(),
                  )
                      : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    key: const ValueKey('chat'),
                    stream: _db
                        .collection('trainer_chats')
                        .doc(_chatId)
                        .collection('messages')
                        .orderBy('createdAt')
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Text(
                              'Error loading messages:\n${snapshot.error}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.red,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        );
                      }
                      if (snapshot.connectionState ==
                          ConnectionState.waiting) {
                        return const Center(
                            child: CircularProgressIndicator());
                      }
                      final docs = snapshot.data?.docs ?? [];
                      if (docs.isEmpty) {
                        return const Center(
                          child: Text(
                            "No messages yet.",
                            style: TextStyle(
                              color: Colors.deepPurple,
                              fontWeight: FontWeight.w600,
                              fontSize: 20,
                            ),
                          ),
                        );
                      }

                      // Auto-jump to bottom after build
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (_scrollController.hasClients) {
                          _scrollController.jumpTo(
                              _scrollController.position.maxScrollExtent);
                        }
                      });

                      return ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.only(
                            top: 24, bottom: 18, left: 12, right: 12),
                        itemCount: docs.length,
                        itemBuilder: (context, idx) {
                          final msg = docs[idx].data();
                          final isMe = msg["senderId"] == userUid;
                          final createdAt = msg["createdAt"];

                          // Smooth slide-in per row
                          return TweenAnimationBuilder<double>(
                            duration:
                            const Duration(milliseconds: 260),
                            curve: Curves.easeOutCubic,
                            tween: Tween(begin: 0.15, end: 0),
                            builder: (context, dx, child) {
                              return Opacity(
                                opacity: 1 - (dx * 3),
                                child: Transform.translate(
                                  offset: Offset(
                                      (isMe ? 1 : -1) * 40 * dx, 8 * dx),
                                  child: child,
                                ),
                              );
                            },
                            child: _MessageBubble(
                              isMe: isMe,
                              text: (msg["text"] ?? "") as String,
                              time: _formatTimestamp(createdAt),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
              // Composer
              SafeArea(
                top: false,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  padding:
                  const EdgeInsets.only(left: 12, right: 8, bottom: 12, top: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.98),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.deepPurple.withOpacity(0.10),
                        blurRadius: 14,
                        offset: const Offset(0, -3),
                      ),
                    ],
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          minLines: 1,
                          maxLines: 5,
                          style: const TextStyle(fontSize: 16.5, fontFamily: 'Poppins'),
                          decoration: InputDecoration(
                            hintText: "Type your message...",
                            hintStyle:
                            TextStyle(color: Colors.deepPurple.shade300),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: const BorderSide(
                                  color: Colors.deepPurple, width: 1.2),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide(
                                  color: Colors.deepPurple.shade400, width: 1.6),
                            ),
                            filled: true,
                            fillColor: Colors.deepPurple.shade50.withOpacity(0.6),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 10),
                          ),
                          onSubmitted: (_) => _sendMessage(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ClipOval(
                        child: Material(
                          color: Colors.deepPurple,
                          child: InkWell(
                            onTap: _sending ? null : _sendMessage,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              width: 48,
                              height: 48,
                              alignment: Alignment.center,
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 200),
                                child: _sending
                                    ? const SizedBox(
                                  key: ValueKey('spin'),
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    valueColor:
                                    AlwaysStoppedAnimation(Colors.white),
                                  ),
                                )
                                    : const Icon(Icons.send,
                                    key: ValueKey('icon'),
                                    color: Colors.white,
                                    size: 24),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          // FAB to scroll down (if many messages)
          (_chatId == null)
              ? const SizedBox.shrink()
              : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _db
                .collection('trainer_chats')
                .doc(_chatId)
                .collection('messages')
                .orderBy('createdAt')
                .snapshots(),
            builder: (context, snapshot) {
              final show =
                  (snapshot.data?.docs.length ?? 0) > 8; // only when long
              return AnimatedPositioned(
                duration: const Duration(milliseconds: 250),
                right: 18,
                bottom: show ? 96 : -60,
                child: AnimatedScale(
                  duration: const Duration(milliseconds: 220),
                  scale: show ? 1 : 0.6,
                  child: FloatingActionButton(
                    mini: true,
                    backgroundColor: Colors.deepPurple,
                    child: const Icon(Icons.arrow_downward,
                        color: Colors.white),
                    onPressed: () {
                      _scrollController.animateTo(
                        _scrollController.position.maxScrollExtent,
                        duration: const Duration(milliseconds: 350),
                        curve: Curves.easeOutCubic,
                      );
                    },
                    tooltip: "Scroll to bottom",
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Separated for clarity; includes subtle elevation & rounded corners.
/// Reuses your palette and fonts; adds a little polish.
class _MessageBubble extends StatelessWidget {
  final bool isMe;
  final String text;
  final String time;

  const _MessageBubble({
    Key? key,
    required this.isMe,
    required this.text,
    required this.time,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final bubbleColor =
    isMe ? Colors.deepPurple.withOpacity(0.92) : Colors.white.withOpacity(0.98);
    final textColor = isMe ? Colors.white : Colors.black87;

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment:
        isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe)
            const CircleAvatar(
              backgroundColor: Colors.deepPurple,
              radius: 20,
              child: Icon(Icons.fitness_center, color: Colors.white, size: 18),
            ),
          if (!isMe) const SizedBox(width: 8),
          IntrinsicWidth(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: 32,
                maxWidth: MediaQuery.of(context).size.width * 0.70,
              ),
              child: Material(
                color: bubbleColor,
                elevation: isMe ? 2 : 1,
                shadowColor:
                isMe ? Colors.deepPurple.withOpacity(0.18) : Colors.black12,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(18),
                  topRight: Radius.circular(18),
                  bottomLeft: Radius.circular(14),
                  bottomRight: Radius.circular(14),
                ),
                child: Padding(
                  padding:
                  const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!isMe)
                        const Padding(
                          padding: EdgeInsets.only(bottom: 2.0),
                          child: Text(
                            "Trainer",
                            style: TextStyle(
                              color: Colors.white70,
                              fontWeight: FontWeight.w700,
                              fontFamily: 'Poppins-Bold',
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      Text(
                        text,
                        style: TextStyle(
                          color: textColor,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'Poppins',
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Align(
                        alignment: Alignment.bottomRight,
                        child: Text(
                          time,
                          style: TextStyle(
                            color: isMe ? Colors.white70 : Colors.green.shade300,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (isMe) const SizedBox(width: 8),
          if (isMe)
            CircleAvatar(
              backgroundColor: Colors.green.shade700,
              radius: 20,
              child: const Icon(Icons.person, color: Colors.white, size: 18),
            ),
        ],
      ),
    );
  }
}
