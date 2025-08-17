import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class SetGoalsScreen extends StatefulWidget {
  @override
  _SetGoalsScreenState createState() => _SetGoalsScreenState();
}

class _SetGoalsScreenState extends State<SetGoalsScreen> {
  String? selectedGoal;
  bool isSaving = false;

  String? get userId => FirebaseAuth.instance.currentUser?.uid;

  // Consistent values (match with backend/custom plan logic)
  final List<Map<String, String>> goals = [
    {"value": "lose_weight", "label": "Lose Weight"},
    {"value": "gain_muscle", "label": "Gain Muscle"},
    {"value": "endurance", "label": "Improve Endurance"},
  ];

  Future<void> saveGoal() async {
    if (selectedGoal == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Please select a goal first!")),
      );
      return;
    }
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("User not logged in!")),
      );
      return;
    }

    setState(() => isSaving = true);
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .set({
        'fitnessGoal': selectedGoal,
        'programStartDate': DateTime.now(),
      }, SetOptions(merge: true));

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Goal Saved!")),
      );

      Future.delayed(Duration(milliseconds: 700), () {
        Navigator.pushReplacementNamed(context, '/dashboard');
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error saving goal. Please try again.")),
      );
    } finally {
      setState(() => isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/archery.jpg',
              fit: BoxFit.cover,
            ),
          ),
          Container(
            color: Colors.black.withOpacity(0.65), // overlay
          ),
          Center(
            child: SingleChildScrollView(
              child: Container(
                width: width < 430 ? width * 0.94 : 400,
                padding: EdgeInsets.symmetric(vertical: 38, horizontal: 22),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.11),
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black45,
                      blurRadius: 24,
                      offset: Offset(0, 8),
                    )
                  ],
                  border: Border.all(color: Colors.green.shade200, width: 1.2),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      "Choose Your Goal",
                      style: TextStyle(
                        fontSize: 27,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Poppins-Bold',
                        color: Colors.white,
                        shadows: [Shadow(blurRadius: 12, color: Colors.green.shade800.withOpacity(0.2))],
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 32),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.green.shade800.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.greenAccent.withOpacity(0.8)),
                      ),
                      child: DropdownButtonFormField<String>(
                        value: selectedGoal,
                        icon: Icon(Icons.arrow_drop_down, color: Colors.greenAccent),
                        dropdownColor: Colors.green.shade900.withOpacity(0.92),
                        style: TextStyle(color: Colors.white, fontSize: 17),
                        items: goals
                            .map((goal) => DropdownMenuItem<String>(
                          value: goal["value"],
                          child: Text(goal["label"]!, style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        ))
                            .toList(),
                        onChanged: (value) => setState(() => selectedGoal = value),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 2),
                        ),
                      ),
                    ),
                    SizedBox(height: 44),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: isSaving ? null : saveGoal,
                        icon: isSaving
                            ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                            : Icon(Icons.check_circle, color: Colors.white),
                        label: Text(
                          isSaving ? "Saving..." : "Save Goal",
                          style: TextStyle(fontSize: 21, color: Colors.white, fontFamily: 'Poppins-Bold'),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green.shade700,
                          foregroundColor: Colors.white,
                          padding: EdgeInsets.symmetric(vertical: 18),
                          elevation: 10,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          shadowColor: Colors.green.withOpacity(0.25),
                        ),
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
}
