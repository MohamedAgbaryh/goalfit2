import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

/// ===== THEME (blue-ish, bigger UI) =====
const _brandBlue    = Color(0xFF1877F2);
const _brandBlue2   = Color(0xFF1565C0);
const _lightBlueBg  = Color(0xFFEAF2FD);
const _bubbleBlue   = Color(0xFF1E88E5);  // coach-sent
const _bubbleGreen  = Color(0xFF2E7D32);  // user-sent
const _textOnBlue   = Colors.white;
const _textOnGreen  = Colors.white;
const _tileShadow   = 0.10;
const _radiusXXL    = 24.0;
const _radiusXL     = 20.0;
const _radiusLG     = 16.0;

String _fmtTime(Timestamp? ts) {
  if (ts == null) return '';
  final dt = ts.toDate();
  final h = dt.hour.toString().padLeft(2, '0');
  final m = dt.minute.toString().padLeft(2, '0');
  return '$h:$m';
}

/// ===============================
/// COACH HOME = list of threads
/// ===============================
class CoachHomeScreen extends StatefulWidget {
  const CoachHomeScreen({super.key});

  @override
  State<CoachHomeScreen> createState() => _CoachHomeScreenState();
}

class _CoachHomeScreenState extends State<CoachHomeScreen>
    with TickerProviderStateMixin {
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;
  final _searchCtl = TextEditingController();

  String get _coachId => _auth.currentUser!.uid;

  String _query = '';
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _searchCtl.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtl.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 220), () {
      setState(() => _query = _searchCtl.text.trim().toLowerCase());
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _lightBlueBg,
      appBar: _CoachAppBar(title: "Coach Inbox"),
      body: Column(
        children: [
          // Search
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(_radiusXXL),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(_tileShadow),
                    blurRadius: 12,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: TextField(
                controller: _searchCtl,
                style: const TextStyle(fontSize: 17.5),
                decoration: const InputDecoration(
                  hintText: 'Search users…',
                  prefixIcon: Icon(Icons.search),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                ),
              ),
            ),
          ),

          // Threads list
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _db
                  .collection('trainer_chats')
                  .where('coachId', isEqualTo: _coachId)
                  .orderBy('updatedAt', descending: true)
                  .snapshots(),
              builder: (context, snap) {
                if (snap.hasError) {
                  return _CenteredInfo(
                    icon: Icons.error_outline,
                    text: 'Error: ${snap.error}',
                    color: Colors.red,
                  );
                }
                if (snap.connectionState == ConnectionState.waiting) {
                  return const _CenteredInfo(
                    icon: Icons.chat_bubble_outline,
                    text: 'Loading conversations…',
                  );
                }

                final docs = snap.data?.docs ?? [];
                if (docs.isEmpty) {
                  return const _CenteredInfo(
                    icon: Icons.inbox_outlined,
                    text: 'No conversations yet.',
                  );
                }

                // Filter by search (user name from users/{userId})
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  itemCount: docs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, i) {
                    final d = docs[i];
                    final data = d.data();
                    final userId = (data['userId'] ?? '') as String;
                    final lastMessage = (data['lastMessage'] ?? '') as String;
                    final updatedAt = data['updatedAt'] as Timestamp?;

                    return _ThreadTile(
                      heroTag: d.id,
                      userId: userId,
                      lastMessage: lastMessage,
                      time: _fmtTime(updatedAt),
                      query: _query,
                      onTap: () {
                        Navigator.push(
                          context,
                          PageRouteBuilder(
                            transitionDuration: const Duration(milliseconds: 320),
                            pageBuilder: (_, a1, a2) => FadeTransition(
                              opacity: a1,
                              child: CoachThreadScreen(
                                threadId: d.id,
                                userId: userId,
                                coachId: _coachId,
                              ),
                            ),
                          ),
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
    );
  }
}

/// Tile shows user avatar/name (from users/{id}) + last message
class _ThreadTile extends StatelessWidget {
  final String heroTag;
  final String userId;
  final String lastMessage;
  final String time;
  final String query;
  final VoidCallback onTap;

  const _ThreadTile({
    required this.heroTag,
    required this.userId,
    required this.lastMessage,
    required this.time,
    required this.query,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final db = FirebaseFirestore.instance;

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: db.collection('users').doc(userId).snapshots(),
      builder: (context, snap) {
        final name = (snap.data?.data()?['username'] ?? 'User') as String;
        final email = (snap.data?.data()?['email'] ?? '') as String;
        final visible = query.isEmpty ||
            name.toLowerCase().contains(query) ||
            email.toLowerCase().contains(query);
        if (!visible) return const SizedBox.shrink();

        return Hero(
          tag: heroTag,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(_radiusXXL),
              child: Ink(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(_radiusXXL),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(_tileShadow),
                      blurRadius: 12,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: _brandBlue.withOpacity(0.12),
                        child: const Icon(Icons.person, color: _brandBlue, size: 28),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 18,
                                )),
                            const SizedBox(height: 4),
                            Text(
                              lastMessage.isEmpty ? 'Tap to open chat' : lastMessage,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15.5,
                                color: Colors.black.withOpacity(0.55),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        time,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.black.withOpacity(0.45),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// ===============================
/// COACH THREAD = messages
/// ===============================
class CoachThreadScreen extends StatefulWidget {
  final String threadId;
  final String userId;
  final String coachId;

  const CoachThreadScreen({
    super.key,
    required this.threadId,
    required this.userId,
    required this.coachId,
  });

  @override
  State<CoachThreadScreen> createState() => _CoachThreadScreenState();
}

class _CoachThreadScreenState extends State<CoachThreadScreen>
    with TickerProviderStateMixin {
  final _db = FirebaseFirestore.instance;
  final _ctl = TextEditingController();
  final _scroll = ScrollController();
  bool _sending = false;

  @override
  void dispose() {
    _ctl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _ctl.text.trim();
    if (text.isEmpty) return;
    setState(() => _sending = true);
    _ctl.clear();

    try {
      final threadRef = _db.collection('trainer_chats').doc(widget.threadId);
      await threadRef.collection('messages').add({
        'text': text,
        'senderId': widget.coachId,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await threadRef.set({
        'lastMessage': text,
        'lastSenderId': widget.coachId,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      Future.delayed(const Duration(milliseconds: 200), () {
        if (_scroll.hasClients) {
          _scroll.animateTo(
            _scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
          );
        }
      });
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _lightBlueBg,
      appBar: _CoachAppBar(
        title: "Conversation",
        trailing: IconButton(
          tooltip: 'User profile',
          onPressed: () {}, // extend later if needed
          icon: const Icon(Icons.info_outline, color: Colors.white),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: Hero(
              tag: widget.threadId,
              child: Material(
                color: Colors.transparent,
                child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: _db
                      .collection('trainer_chats')
                      .doc(widget.threadId)
                      .collection('messages')
                      .orderBy('createdAt')
                      .snapshots(),
                  builder: (context, snap) {
                    if (snap.hasError) {
                      return _CenteredInfo(
                        icon: Icons.error_outline,
                        text: 'Error: ${snap.error}',
                        color: Colors.red,
                      );
                    }
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const _CenteredInfo(
                        icon: Icons.chat_bubble_outline,
                        text: 'Loading messages…',
                      );
                    }
                    final docs = snap.data?.docs ?? [];
                    if (docs.isEmpty) {
                      return const _CenteredInfo(
                        icon: Icons.forum_outlined,
                        text: 'No messages yet. Say hi 👋',
                      );
                    }

                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (_scroll.hasClients) {
                        _scroll.jumpTo(_scroll.position.maxScrollExtent);
                      }
                    });

                    return ListView.builder(
                      controller: _scroll,
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 18),
                      itemCount: docs.length,
                      itemBuilder: (context, i) {
                        final m = docs[i].data();
                        final isCoach = m['senderId'] == widget.coachId;
                        final ts = m['createdAt'] as Timestamp?;
                        final time = _fmtTime(ts);

                        return TweenAnimationBuilder<double>(
                          duration: const Duration(milliseconds: 220),
                          tween: Tween(begin: 0.15, end: 0),
                          builder: (context, t, child) => Opacity(
                            opacity: 1 - t * 2,
                            child: Transform.translate(
                              offset: Offset((isCoach ? 1 : -1) * 36 * t, 10 * t),
                              child: child,
                            ),
                          ),
                          child: _Bubble(
                            isCoach: isCoach,
                            text: (m['text'] ?? '') as String,
                            time: time,
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ),
          _Composer(
            controller: _ctl,
            sending: _sending,
            onSend: _send,
          ),
        ],
      ),
    );
  }
}


class _CoachAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final Widget? trailing;
  const _CoachAppBar({required this.title, this.trailing});

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      elevation: 0,
      toolbarHeight: 64,
      backgroundColor: _brandBlue,
      flexibleSpace: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [_brandBlue, _brandBlue2],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
      ),
      title: Row(
        children: [
          const Icon(Icons.fitness_center, color: Colors.white, size: 26),
          const SizedBox(width: 10),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 22,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
      actions: [
        if (trailing != null) trailing!,
        const SizedBox(width: 8),
      ],
    );
  }
}

class _CenteredInfo extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color? color;
  const _CenteredInfo({required this.icon, required this.text, this.color});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: 1,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 46, color: color ?? Colors.black38),
            const SizedBox(height: 10),
            Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17.5,
                color: (color ?? Colors.black54),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final bool isCoach; // true => coach (blue), false => user (green)
  final String text;
  final String time;

  const _Bubble({required this.isCoach, required this.text, required this.time});

  @override
  Widget build(BuildContext context) {
    final color = isCoach ? _bubbleBlue : _bubbleGreen;
    final textColor = isCoach ? _textOnBlue : _textOnGreen;

    return Align(
      alignment: isCoach ? Alignment.centerRight : Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: isCoach ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isCoach)
            CircleAvatar(
              radius: 18,
              backgroundColor: _bubbleGreen.withOpacity(0.15),
              child: const Icon(Icons.person, color: _bubbleGreen, size: 18),
            ),
          if (!isCoach) const SizedBox(width: 8),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.72,
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(isCoach ? _radiusXL : _radiusLG),
                  topRight: Radius.circular(isCoach ? _radiusLG : _radiusXL),
                  bottomLeft: const Radius.circular(_radiusLG),
                  bottomRight: const Radius.circular(_radiusLG),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.18),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    text,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    time,
                    style: TextStyle(
                      color: textColor.withOpacity(0.85),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isCoach) const SizedBox(width: 8),
          if (isCoach)
            CircleAvatar(
              radius: 18,
              backgroundColor: _bubbleBlue.withOpacity(0.15),
              child: const Icon(Icons.verified_user, color: _bubbleBlue, size: 18),
            ),
        ],
      ),
    );
  }
}

class _Composer extends StatefulWidget {
  final TextEditingController controller;
  final bool sending;
  final VoidCallback onSend;

  const _Composer({
    required this.controller,
    required this.sending,
    required this.onSend,
  });

  @override
  State<_Composer> createState() => _ComposerState();
}

class _ComposerState extends State<_Composer> {
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 12, 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(_radiusXXL)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 14,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: widget.controller,
                minLines: 1,
                maxLines: 5,
                style: const TextStyle(fontSize: 17),
                decoration: InputDecoration(
                  hintText: 'Type a message…',
                  hintStyle: TextStyle(color: Colors.blueGrey.shade300),
                  filled: true,
                  fillColor: _lightBlueBg,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(_radiusXL),
                    borderSide: BorderSide(color: _brandBlue.withOpacity(0.25)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(_radiusXL),
                    borderSide: const BorderSide(color: _brandBlue, width: 1.6),
                  ),
                ),
                onSubmitted: (_) => widget.onSend(),
              ),
            ),
            const SizedBox(width: 10),
            ClipOval(
              child: Material(
                color: _brandBlue,
                child: InkWell(
                  onTap: widget.sending ? null : widget.onSend,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 54,
                    height: 54,
                    alignment: Alignment.center,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: widget.sending
                          ? const SizedBox(
                        key: ValueKey('spin'),
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          valueColor: AlwaysStoppedAnimation(Colors.white),
                        ),
                      )
                          : const Icon(Icons.send, key: ValueKey('icon'), color: Colors.white),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
