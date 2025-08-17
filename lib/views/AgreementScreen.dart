import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';

class AgreementScreen extends StatefulWidget {
  @override
  _AgreementScreenState createState() => _AgreementScreenState();
}

class _AgreementScreenState extends State<AgreementScreen> with SingleTickerProviderStateMixin {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<String> selectedConditions = [];
  String otherCondition = '';
  String doctorApproval = 'Not required';
  bool agreed = false;
  String signature = '';
  DateTime selectedDate = DateTime.now();
  bool isSaving = false;

  final List<String> allConditions = [
    'Heart Disease',
    'High/Low Blood Pressure',
    'Diabetes',
    'Respiratory Issues (Asthma)',
    'Orthopedic Issues',
    'Other condition affecting physical activity',
    'None of the above',
  ];

  final List<String> doctorOptions = ['Yes', 'No', 'Not required'];

  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    _scaleAnimation = CurvedAnimation(parent: _controller, curve: Curves.easeOutBack);
    _controller.forward();
  }

  bool get canContinue =>
      selectedConditions.length == 1 &&
          selectedConditions.contains('None of the above') &&
          agreed &&
          signature.trim().isNotEmpty;

  Future<void> _submitAgreement() async {
    if (!canContinue) return;

    setState(() => isSaving = true);
    try {
      final uid = _auth.currentUser!.uid;
      await _firestore.collection('users').doc(uid).update({
        'agreement': {
          'conditions': selectedConditions,
          'otherCondition': otherCondition.trim(),
          'doctorApproval': doctorApproval,
          'agreed': agreed,
          'signature': signature.trim(),
          'date': selectedDate.toIso8601String(),
        },
      });

      Navigator.pushReplacementNamed(context, '/onboarding_questions');
    } catch (e) {
      print('Error saving agreement: $e');
      _showDialog("Error", "Something went wrong: $e");
    } finally {
      setState(() => isSaving = false);
    }
  }

  void _showDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title, style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
        content: Text(message, style: GoogleFonts.poppins()),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text("OK", style: GoogleFonts.poppins()),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool showBlockWarning =
        selectedConditions.isEmpty ||
            selectedConditions.length > 1 ||
            (selectedConditions.isNotEmpty && !selectedConditions.contains('None of the above'));

    return FadeTransition(
      opacity: _fadeAnimation,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Scaffold(
          body: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.blueGrey.shade700, Colors.blueGrey.shade100],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: SafeArea(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(
                      'Health Agreement',
                      style: GoogleFonts.poppins(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        shadows: [Shadow(blurRadius: 6, color: Colors.black45)],
                      ),
                    ),
                    SizedBox(height: 16),
                    _buildCard(
                      title: "Medical Conditions",
                      child: Column(
                        children: allConditions.map((cond) {
                          return CheckboxListTile(
                            title: Text(cond, style: GoogleFonts.poppins()),
                            value: selectedConditions.contains(cond),
                            onChanged: (val) {
                              setState(() {
                                if (cond == 'None of the above') {
                                  if (val == true) {
                                    selectedConditions = ['None of the above'];
                                  } else {
                                    selectedConditions.remove('None of the above');
                                  }
                                } else {
                                  if (val == true) {
                                    selectedConditions.remove('None of the above');
                                    selectedConditions.add(cond);
                                  } else {
                                    selectedConditions.remove(cond);
                                  }
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                    ),
                    if (showBlockWarning)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Container(
                          padding: EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.red.withOpacity(0.1),
                            border: Border.all(color: Colors.red.shade200),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.warning, color: Colors.red),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  "You must select 'None of the above' and no other option to proceed.",
                                  style: GoogleFonts.poppins(
                                    color: Colors.red.shade900,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    SizedBox(height: 12),
                    _buildCard(
                      title: "Additional Details (Optional)",
                      child: TextField(
                        onChanged: (val) => otherCondition = val,
                        maxLines: 3,
                        decoration: InputDecoration(
                          hintText: "Add any extra information here...",
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    SizedBox(height: 12),
                    _buildCard(
                      title: "Medical Clearance",
                      child: Column(
                        children: doctorOptions.map((opt) {
                          return RadioListTile<String>(
                            title: Text(opt, style: GoogleFonts.poppins()),
                            value: opt,
                            groupValue: doctorApproval,
                            onChanged: (val) {
                              setState(() => doctorApproval = val!);
                            },
                          );
                        }).toList(),
                      ),
                    ),
                    SizedBox(height: 12),
                    _buildCard(
                      title: "Declaration",
                      child: CheckboxListTile(
                        title: Text(
                          "I declare that all information is true and I accept full responsibility for my health during physical activities.",
                          style: GoogleFonts.poppins(),
                        ),
                        value: agreed,
                        onChanged: (val) => setState(() => agreed = val ?? false),
                      ),
                    ),
                    SizedBox(height: 12),
                    _buildCard(
                      title: "Signature & Date",
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextField(
                            onChanged: (val) => signature = val,
                            decoration: InputDecoration(
                              hintText: "Type your full name",
                              border: OutlineInputBorder(),
                            ),
                          ),
                          SizedBox(height: 12),
                          Text(
                            "Date:",
                            style: GoogleFonts.poppins(),
                          ),
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.blueGrey.shade50,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.blueGrey.shade200),
                            ),
                            child: InkWell(
                              onTap: () async {
                                final picked = await showDatePicker(
                                  context: context,
                                  initialDate: selectedDate,
                                  firstDate: DateTime(2020),
                                  lastDate: DateTime(2100),
                                );
                                if (picked != null) {
                                  setState(() => selectedDate = picked);
                                }
                              },
                              child: Text(
                                "${selectedDate.toLocal()}".split(' ')[0],
                                style: GoogleFonts.poppins(
                                  fontSize: 16,
                                  color: Colors.blueGrey.shade800,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 20),
                    isSaving
                        ? CircularProgressIndicator(color: Colors.white)
                        : MouseRegion(
                      cursor: canContinue
                          ? SystemMouseCursors.click
                          : SystemMouseCursors.forbidden,
                      child: GestureDetector(
                        onTapDown: (_) => _controller.reverse(),
                        onTapUp: (_) {
                          _controller.forward();
                          if (canContinue) _submitAgreement();
                        },
                        child: AnimatedScale(
                          scale: _scaleAnimation.value,
                          duration: Duration(milliseconds: 200),
                          child: Container(
                            width: double.infinity,
                            padding: EdgeInsets.symmetric(vertical: 16),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: canContinue
                                  ? Colors.green.shade600
                                  : Colors.grey.shade400,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              "Continue",
                              style: GoogleFonts.poppins(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCard({required String title, required Widget child}) {
    return Card(
      color: Colors.white.withOpacity(0.95),
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                )),
            SizedBox(height: 10),
            child,
          ],
        ),
      ),
    );
  }
}
