import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:async';

class DashboardScreen extends StatefulWidget {
  @override
  _DashboardScreenState createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<Offset> _slideAnimation;

  String? _userName;
  int? _userAge;
  double? _userHeight;
  double? _userWeight;
  double? _bmi;
  String? _avatarUrl;
  String? _gender;
  bool _uploading = false;

  DateTime? _createdAt;
  DateTime? _programStartDate;
  int? _planMonths;
  DateTime? _planEnd;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: Duration(milliseconds: 800),
      vsync: this,
    );
    _slideAnimation = Tween<Offset>(
      begin: Offset(0, 1),
      end: Offset(0, 0),
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    ));
    Future.delayed(Duration(milliseconds: 300), () {
      _animationController.forward();
    });
    _loadUserData();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
    if (mounted) {
      setState(() {
        _userName = doc['fullName'] ?? doc['username'] ?? "User";
        _userAge = doc['age'] is int ? doc['age'] : (doc['age'] is num ? (doc['age'] as num).toInt() : null);
        _userHeight = doc['height'] is num ? doc['height'].toDouble() : null;
        _userWeight = doc['weight'] is num ? doc['weight'].toDouble() : null;
        _bmi = (doc['bmi'] is num) ? doc['bmi']?.toDouble() : null;
        _avatarUrl = doc.data()?['avatarUrl'];
        _gender = (doc['gender'] ?? "male").toString().toLowerCase();

        _createdAt = null;
        _programStartDate = null;
        _planMonths = null;
        _planEnd = null;

        if (doc['createdAt'] != null) {
          if (doc['createdAt'] is Timestamp) {
            _createdAt = (doc['createdAt'] as Timestamp).toDate();
          } else if (doc['createdAt'] is DateTime) {
            _createdAt = doc['createdAt'] as DateTime;
          }
        }
        if (doc['programStartDate'] != null) {
          if (doc['programStartDate'] is Timestamp) {
            _programStartDate = (doc['programStartDate'] as Timestamp).toDate();
          } else if (doc['programStartDate'] is DateTime) {
            _programStartDate = doc['programStartDate'] as DateTime;
          }
        }
        if (doc['planMonths'] != null) {
          if (doc['planMonths'] is int) {
            _planMonths = doc['planMonths'];
          } else if (doc['planMonths'] is num) {
            _planMonths = (doc['planMonths'] as num).toInt();
          }
        }
        if (_programStartDate != null && _planMonths != null && _planMonths! > 0) {
          _planEnd = DateTime(
            _programStartDate!.year,
            _programStartDate!.month + _planMonths!,
            _programStartDate!.day,
            _programStartDate!.hour,
            _programStartDate!.minute,
            _programStartDate!.second,
          );
        } else {
          _planEnd = null;
        }
      });
    }
  }

  void _startTimer() {
    _timer = Timer.periodic(Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  Future<void> _pickAndUploadAvatar() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    setState(() => _uploading = true);

    try {
      final ref = FirebaseStorage.instance.ref('avatars/${user.uid}');
      await ref.putFile(File(picked.path));
      final url = await ref.getDownloadURL();

      await FirebaseFirestore.instance.collection('users').doc(user.uid).update({'avatarUrl': url});
      setState(() {
        _avatarUrl = url;
        _uploading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Avatar updated!")));
    } catch (e) {
      setState(() => _uploading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Failed to update avatar.")));
    }
  }

  void _logout() async {
    await FirebaseAuth.instance.signOut();
    Navigator.pushReplacementNamed(context, '/login');
  }

  void _showEditDialog() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    TextEditingController nameController = TextEditingController(text: _userName ?? "");
    TextEditingController ageController = TextEditingController(text: _userAge?.toString() ?? "");
    TextEditingController heightController = TextEditingController(text: _userHeight?.toString() ?? "");
    TextEditingController weightController = TextEditingController(text: _userWeight?.toString() ?? "");

    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text("Edit Profile", style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _editField("Name", nameController),
                _editField("Age", ageController, isNumber: true),
                _editField("Height (cm)", heightController, isNumber: true),
                _editField("Weight (kg)", weightController, isNumber: true),
              ],
            ),
          ),
          actions: [
            TextButton(
              child: Text("Cancel", style: GoogleFonts.poppins(color: Colors.red)),
              onPressed: () => Navigator.pop(context),
            ),
            ElevatedButton(
              style: ButtonStyle(
                  backgroundColor: MaterialStateProperty.all(Colors.green.shade700)),
              child: Text("Save", style: GoogleFonts.poppins()),
              onPressed: () async {
                String name = nameController.text.trim();
                int? age = int.tryParse(ageController.text.trim());
                double? height = double.tryParse(heightController.text.trim());
                double? weight = double.tryParse(weightController.text.trim());

                if (name.isEmpty || age == null || height == null || weight == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text("Please fill all fields with valid values!")));
                  return;
                }

                double bmi = weight / ((height / 100) * (height / 100));
                await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
                  'fullName': name,
                  'age': age,
                  'height': height,
                  'weight': weight,
                  'bmi': bmi,
                });

                setState(() {
                  _userName = name;
                  _userAge = age;
                  _userHeight = height;
                  _userWeight = weight;
                  _bmi = bmi;
                });

                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("Profile updated!")));
              },
            ),
          ],
        );
      },
    );
  }

  double _calculateTDEE() {
    if (_userWeight == null || _userHeight == null || _userAge == null || _gender == null) return 0;
    double bmr;
    if (_gender == "female") {
      bmr = 10 * _userWeight! + 6.25 * _userHeight! - 5 * _userAge! - 161;
    } else {
      bmr = 10 * _userWeight! + 6.25 * _userHeight! - 5 * _userAge! + 5;
    }
    return bmr * 1.375;
  }

  int getUserCaloriesBurnGoal() {
    final tdee = _calculateTDEE();
    if (tdee == 0 || _bmi == null) return 0;
    double targetBurn;
    if (_bmi! > 24.9) {
      targetBurn = tdee * 0.15;
    } else if (_bmi! < 18.5) {
      targetBurn = tdee * 0.05;
    } else {
      targetBurn = tdee * 0.10;
    }
    return targetBurn.round();
  }

  int getUserStepsGoal() {
    final tdee = _calculateTDEE();
    if (tdee == 0 || _bmi == null) return 0;
    double stepsFactor;
    if (_bmi! > 24.9) {
      stepsFactor = 0.5;
    } else if (_bmi! < 18.5) {
      stepsFactor = 0.25;
    } else {
      stepsFactor = 0.35;
    }
    int steps = ((tdee * stepsFactor) / 0.04).round();
    return steps;
  }

  Widget _editField(String label, TextEditingController controller,
      {bool isNumber = false, bool enabled = true}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: TextField(
        controller: controller,
        keyboardType: isNumber ? TextInputType.number : TextInputType.text,
        enabled: enabled,
        style: GoogleFonts.poppins(),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: GoogleFonts.poppins(),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          fillColor: enabled ? Colors.white : Colors.grey.shade100,
          filled: true,
        ),
      ),
    );
  }

  Map<String, dynamic> getPlanOrTrialCountdown() {
    final now = DateTime.now();

    if (_planEnd != null) {
      if (_planEnd!.isAfter(now)) {
        final left = _planEnd!.difference(now);
        return {
          'status': 'plan',
          'duration': left,
          'text': "Plan ends in: ${_formatDuration(left)}"
        };
      } else {
        return {
          'status': 'expired',
          'duration': Duration.zero,
          'text': "Plan Expired"
        };
      }
    }

    if (_createdAt != null) {
      final trialEnd = _createdAt!.add(Duration(hours: 72));
      if (trialEnd.isAfter(now)) {
        final left = trialEnd.difference(now);
        return {
          'status': 'trial',
          'duration': left,
          'text': "Free trial: ${_formatDuration(left)}"
        };
      } else {
        return {
          'status': 'expired',
          'duration': Duration.zero,
          'text': "Trial Expired"
        };
      }
    }

    return {
      'status': 'expired',
      'duration': Duration.zero,
      'text': "No Access"
    };
  }

  String _formatDuration(Duration d) {
    String two(int n) => n.toString().padLeft(2, "0");
    String days = d.inDays > 0 ? "${d.inDays}d " : "";
    String hours = two(d.inHours.remainder(24));
    String mins = two(d.inMinutes.remainder(60));
    String secs = two(d.inSeconds.remainder(60));
    return "$days$hours:$mins:$secs";
  }

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    double cardWidth = screenWidth < 650 ? screenWidth : 1200;

    Color bmiColor = Colors.green.shade700;
    String bmiAdvice = "";
    if (_bmi != null) {
      if (_bmi! < 18.5) {
        bmiColor = Colors.red.shade600;
        bmiAdvice = "You are Underweight\nRecommended plan: Gain weight.";
      } else if (_bmi! <= 24.9) {
        bmiColor = Colors.green.shade700;
        bmiAdvice = "You are in Good Shape\nRecommended plan: Gain muscle and lose fat.";
      } else {
        bmiColor = Colors.red.shade600;
        bmiAdvice = "You are Overweight\nRecommended plan: Lose weight.";
      }
    }

    final countdownData = getPlanOrTrialCountdown();
    final isLocked = countdownData['status'] == 'expired';

    return Scaffold(
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            children: [
              SizedBox(height: 30),
              GestureDetector(
                onTap: _uploading ? null : _pickAndUploadAvatar,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CircleAvatar(
                      radius: 45,
                      backgroundImage: (_avatarUrl != null)
                          ? NetworkImage(_avatarUrl!)
                          : AssetImage('assets/images/avatar_placeholder.png') as ImageProvider,
                      backgroundColor: Colors.grey.shade300,
                    ),
                    if (_uploading)
                      CircleAvatar(
                        radius: 45,
                        backgroundColor: Colors.black38,
                        child: CircularProgressIndicator(color: Colors.white),
                      ),
                    if (!_uploading)
                      Positioned(
                        bottom: 0,
                        right: 10,
                        child: Material(
                          shape: CircleBorder(),
                          color: Colors.green.shade600,
                          child: Padding(
                            padding: EdgeInsets.all(5),
                            child: Icon(Icons.camera_alt, size: 18, color: Colors.white),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(height: 15),
              Text(
                _userName ?? '',
                style: GoogleFonts.poppins(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  shadows: [Shadow(blurRadius: 8, color: Colors.black38)],
                  color: Colors.black87,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 35),
              ListTile(
                leading: Icon(Icons.attach_money, color: Colors.green.shade700),
                title: Text("Pricing", style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w500)),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pushNamed(context, '/pricing');
                },
                hoverColor: Colors.green.shade50,
                trailing: Icon(Icons.arrow_forward_ios, size: 16),
              ),
              ListTile(
                leading: Icon(Icons.edit, color: Colors.blue.shade700),
                title: Text("Edit Profile", style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w500)),
                onTap: () {
                  Navigator.pop(context);
                  _showEditDialog();
                },
                hoverColor: Colors.blue.shade50,
                trailing: Icon(Icons.edit, size: 16, color: Colors.blue.shade700),
              ),
              Divider(),
              ListTile(
                leading: Icon(Icons.logout, color: Colors.red.shade600),
                title: Text("Log out", style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.red.shade700)),
                onTap: _logout,
                hoverColor: Colors.red.shade50,
              ),
              Spacer(),
              SizedBox(height: 10),
            ],
          ),
        ),
      ),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Builder(
          builder: (context) => IconButton(
            icon: Icon(Icons.menu, size: 34, color: Colors.green.shade800),
            onPressed: () => Scaffold.of(context).openDrawer(),
            tooltip: "Menu",
          ),
        ),
        title: null,
        actions: [],
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/workoutbackground.jpg',
              fit: BoxFit.cover,
            ),
          ),
          Positioned(
            top: 30,
            right: 30,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.45),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                countdownData['text'],
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  shadows: [Shadow(blurRadius: 8, color: Colors.black)],
                ),
              ),
            ),
          ),
          SlideTransition(
            position: _slideAnimation,
            child: Center(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    SizedBox(height: 10),
                    Container(
                      width: cardWidth,
                      decoration: BoxDecoration(
                        color: Colors.green.shade100.withOpacity(0.93),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(color: Colors.black12, blurRadius: 16, offset: Offset(0, 4))
                        ],
                      ),
                      padding: EdgeInsets.symmetric(vertical: 28, horizontal: 28),
                      child: Column(
                        children: [
                          Text(
                            "Your Daily Progress",
                            style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.bold),
                          ),
                          SizedBox(height: 15),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              _progressCard("Steps", "${getUserStepsGoal()}", Icons.directions_walk),
                              _progressCard("Calories to Burn", "${getUserCaloriesBurnGoal()} kcal", Icons.local_fire_department),
                              _progressCard("Workouts", "3 Sessions", Icons.fitness_center),
                            ],
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 25),
                    if (_bmi != null)
                      Container(
                        width: cardWidth,
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50.withOpacity(0.93),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(color: Colors.black12, blurRadius: 16, offset: Offset(0, 4))
                          ],
                        ),
                        padding: EdgeInsets.symmetric(vertical: 34, horizontal: 28),
                        child: Column(
                          children: [
                            Text(
                              "Your  BMI",
                              style: GoogleFonts.poppins(fontSize: 36, fontWeight: FontWeight.bold, color: bmiColor),
                            ),
                            SizedBox(height: 12),
                            Text(
                              _bmi!.toStringAsFixed(1),
                              style: GoogleFonts.poppins(
                                fontSize: 56,
                                fontWeight: FontWeight.bold,
                                color: bmiColor,
                                shadows: [Shadow(blurRadius: 8, color: bmiColor.withOpacity(0.2))],
                              ),
                            ),
                            SizedBox(height: 12),
                            Text(
                              bmiAdvice,
                              style: GoogleFonts.poppins(
                                fontSize: 22,
                                fontWeight: FontWeight.w500,
                                color: Colors.grey.shade800,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            SizedBox(height: 6),
                            Text(
                              "Normal range: 18.5 - 24.9",
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: Colors.grey.shade800,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    SizedBox(height: 25),
                    Container(
                      width: cardWidth,
                      padding: EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: Colors.green.shade600.withOpacity(0.93),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(color: Colors.black12, blurRadius: 16, offset: Offset(0, 4))
                        ],
                      ),
                      child: Center(
                        child: Text(
                          "Push yourself, because no one else will! 🔥",
                          style: GoogleFonts.poppins(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            shadows: [Shadow(blurRadius: 8, color: Colors.black38)],
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                    SizedBox(height: 34),
                    Container(
                      width: cardWidth,
                      child: _buildDashboardGrid(context, isLocked),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (isLocked)
            Positioned.fill(
              child: Container(
                color: Colors.black.withOpacity(0.65),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.lock, size: 72, color: Colors.white),
                      SizedBox(height: 18),
                      Text(
                        "Access Locked",
                        style: GoogleFonts.poppins(
                          fontSize: 30,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          shadows: [Shadow(blurRadius: 16, color: Colors.black)],
                        ),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 18),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: EdgeInsets.symmetric(horizontal: 38, vertical: 18),
                        ),
                        onPressed: () {
                          Navigator.pushNamed(context, '/pricing');
                        },
                        child: Text(
                          "Unlock Now",
                          style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _progressCard(String title, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, size: 38, color: Colors.green.shade600),
        SizedBox(height: 5),
        Text(value, style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold)),
        Text(title, style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey)),
      ],
    );
  }

  Widget _buildDashboardGrid(BuildContext context, bool isLocked) {
    // Added hover effect, spacing, black border, smooth scaling
    final List<Map<String, String>> cardData = [
      {
        "title": "Set Goals",
        "img": "assets/images/stgoals.jpg",
        "route": '/set_goals',
      },
      {
        "title": "workout Guides",
        "img": "assets/images/trbg.jpg",
        "route": '/WorkOutGuides',
      },
      {
        "title": "Customized Program",
        "img": "assets/images/custom_program.jpg",
        "route": '/custom_program',
      },
      {
        "title": "Trainer Feedback",
        "img": "assets/images/trainer_feedback.jpg",
        "route": '/trainer_feedback',
      },
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isSmall = constraints.maxWidth < 850;
        return GridView.builder(
          shrinkWrap: true,
          physics: NeverScrollableScrollPhysics(),
          itemCount: cardData.length,
          padding: EdgeInsets.zero,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: isSmall ? 2 : 4,
            crossAxisSpacing: 22,
            mainAxisSpacing: 22,
            childAspectRatio: 1,
          ),
          itemBuilder: (context, i) {
            final item = cardData[i];
            return _DashboardCard(
              title: item['title']!,
              imagePath: item['img']!,
              onTap: isLocked ? null : () => Navigator.pushNamed(context, item['route']!),
              isLocked: isLocked,
            );
          },
        );
      },
    );
  }
}

/// --- HOVERABLE DASHBOARD CARD ---
class _DashboardCard extends StatefulWidget {
  final String title;
  final String imagePath;
  final VoidCallback? onTap;
  final bool isLocked;

  const _DashboardCard({
    required this.title,
    required this.imagePath,
    this.onTap,
    this.isLocked = false,
    Key? key,
  }) : super(key: key);

  @override
  State<_DashboardCard> createState() => _DashboardCardState();
}

class _DashboardCardState extends State<_DashboardCard> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      duration: Duration(milliseconds: 170),
      scale: _hovering ? 1.065 : 1.0,
      curve: Curves.easeInOut,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovering = true),
        onExit: (_) => setState(() => _hovering = false),
        child: GestureDetector(
          onTap: widget.isLocked ? null : widget.onTap,
          child: Opacity(
            opacity: widget.isLocked ? 0.3 : 1,
            child: Container(
              margin: EdgeInsets.zero,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.black, width: 1),
                image: DecorationImage(
                  image: AssetImage(widget.imagePath),
                  fit: BoxFit.cover,
                  colorFilter: ColorFilter.mode(
                      Colors.black.withOpacity(0.13), BlendMode.darken),
                ),
                boxShadow: [
                  if (_hovering)
                    BoxShadow(
                      color: Colors.black.withOpacity(0.20),
                      blurRadius: 18,
                      spreadRadius: 1,
                      offset: Offset(0, 7),
                    ),
                ],
              ),
              child: Center(
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.26),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    widget.title,
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      fontFamily: 'Poppins-Bold',
                      shadows: [Shadow(blurRadius: 7, color: Colors.black38)],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
