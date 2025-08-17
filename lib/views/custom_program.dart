import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class CustomProgramScreen extends StatefulWidget {
  @override
  State<CustomProgramScreen> createState() => _CustomProgramScreenState();
}

class _CustomProgramScreenState extends State<CustomProgramScreen> {
  String? fitnessGoal;
  DateTime? programStartDate;
  int? planMonths;
  bool isLoading = true;
  bool hasError = false;
  int programDay = 1;

  List<bool>? workoutChecked;
  List<bool>? mealChecked;

  final Map<String, List<List<Map<String, dynamic>>>> workouts = {
    'lose_weight': [
      [
        {'icon': Icons.directions_run, 'title': 'HIIT Cardio', 'subtitle': '20 mins, high intensity'},
        {'icon': Icons.fitness_center, 'title': 'Plank', 'subtitle': '3 x 1 min'}
      ],
      [
        {'icon': Icons.directions_bike, 'title': 'Cycling', 'subtitle': '30 mins, steady pace'}
      ],
      [
        {'icon': Icons.sports_gymnastics, 'title': 'Jump Rope', 'subtitle': '10 mins, intervals'}
      ],
      [
        {'icon': Icons.directions_walk, 'title': 'Brisk Walk', 'subtitle': '45 mins'}
      ],
      [
        {'icon': Icons.self_improvement, 'title': 'Yoga', 'subtitle': '30 mins flexibility'}
      ],
      [
        {'icon': Icons.fitness_center, 'title': 'Bodyweight Circuit', 'subtitle': '3 rounds'}
      ],
      [
        {'icon': Icons.pool, 'title': 'Swimming', 'subtitle': '25 mins freestyle'}
      ],
    ],
    'gain_muscle': [
      [
        {'icon': Icons.fitness_center, 'title': 'Bench Press', 'subtitle': '4 x 8 reps'},
        {'icon': Icons.sports_handball, 'title': 'Pull-Ups', 'subtitle': '3 x failure'}
      ],
      [
        {'icon': Icons.accessibility, 'title': 'Squats', 'subtitle': '4 x 10 reps'}
      ],
      [
        {'icon': Icons.sports_mma, 'title': 'Shoulder Press', 'subtitle': '3 x 12 reps'}
      ],
      [
        {'icon': Icons.fitness_center, 'title': 'Deadlifts', 'subtitle': '3 x 8 reps'}
      ],
      [
        {'icon': Icons.sports_volleyball, 'title': 'Lunges', 'subtitle': '3 x 10 reps/leg'}
      ],
      [
        {'icon': Icons.fitness_center, 'title': 'Chest Flys', 'subtitle': '3 x 12 reps'}
      ],
      [
        {'icon': Icons.sports_kabaddi, 'title': 'Core & Abs', 'subtitle': '15 min routine'}
      ],
    ],
    'endurance': [
      [
        {'icon': Icons.directions_run, 'title': 'Long Run', 'subtitle': '60 mins'}
      ],
      [
        {'icon': Icons.pool, 'title': 'Swimming', 'subtitle': '40 mins laps'}
      ],
      [
        {'icon': Icons.directions_bike, 'title': 'Cycling', 'subtitle': '90 mins outdoor'}
      ],
      [
        {'icon': Icons.rowing, 'title': 'Rowing', 'subtitle': '30 mins'}
      ],
      [
        {'icon': Icons.self_improvement, 'title': 'Yoga', 'subtitle': '45 mins flow'}
      ],
      [
        {'icon': Icons.sports_gymnastics, 'title': 'Stair Climbing', 'subtitle': '20 mins'}
      ],
      [
        {'icon': Icons.directions_walk, 'title': 'Brisk Walk', 'subtitle': '1 hour'}
      ],
    ],
  };

  final Map<String, List<List<Map<String, dynamic>>>> meals = {
    'lose_weight': [
      [
        {'icon': Icons.breakfast_dining, 'title': 'Breakfast', 'subtitle': 'Oats, berries, almonds'},
        {'icon': Icons.lunch_dining, 'title': 'Lunch', 'subtitle': 'Grilled chicken salad'},
        {'icon': Icons.dinner_dining, 'title': 'Dinner', 'subtitle': 'Fish, steamed veggies'}
      ],
      [
        {'icon': Icons.breakfast_dining, 'title': 'Breakfast', 'subtitle': 'Yogurt, apple'},
        {'icon': Icons.lunch_dining, 'title': 'Lunch', 'subtitle': 'Turkey wrap, greens'},
        {'icon': Icons.dinner_dining, 'title': 'Dinner', 'subtitle': 'Vegetable soup, toast'}
      ],
      [
        {'icon': Icons.breakfast_dining, 'title': 'Breakfast', 'subtitle': 'Boiled eggs, tomato'},
        {'icon': Icons.lunch_dining, 'title': 'Lunch', 'subtitle': 'Quinoa, grilled veggies'},
        {'icon': Icons.dinner_dining, 'title': 'Dinner', 'subtitle': 'Chicken breast, spinach'}
      ],
      [
        {'icon': Icons.breakfast_dining, 'title': 'Breakfast', 'subtitle': 'Smoothie, banana'},
        {'icon': Icons.lunch_dining, 'title': 'Lunch', 'subtitle': 'Salmon, broccoli'},
        {'icon': Icons.dinner_dining, 'title': 'Dinner', 'subtitle': 'Soup, brown bread'}
      ],
      [
        {'icon': Icons.breakfast_dining, 'title': 'Breakfast', 'subtitle': 'Granola, skim milk'},
        {'icon': Icons.lunch_dining, 'title': 'Lunch', 'subtitle': 'Chicken stir-fry, rice'},
        {'icon': Icons.dinner_dining, 'title': 'Dinner', 'subtitle': 'Tuna salad, cucumber'}
      ],
      [
        {'icon': Icons.breakfast_dining, 'title': 'Breakfast', 'subtitle': 'Omelet, veggies'},
        {'icon': Icons.lunch_dining, 'title': 'Lunch', 'subtitle': 'Beef strips, salad'},
        {'icon': Icons.dinner_dining, 'title': 'Dinner', 'subtitle': 'Soup, rye bread'}
      ],
      [
        {'icon': Icons.breakfast_dining, 'title': 'Breakfast', 'subtitle': 'Toast, peanut butter'},
        {'icon': Icons.lunch_dining, 'title': 'Lunch', 'subtitle': 'Grilled shrimp, salad'},
        {'icon': Icons.dinner_dining, 'title': 'Dinner', 'subtitle': 'Vegetable curry'}
      ],
    ],
    'gain_muscle': [
      [
        {'icon': Icons.breakfast_dining, 'title': 'Breakfast', 'subtitle': 'Eggs, oats, banana'},
        {'icon': Icons.lunch_dining, 'title': 'Lunch', 'subtitle': 'Chicken, rice, broccoli'},
        {'icon': Icons.dinner_dining, 'title': 'Dinner', 'subtitle': 'Salmon, sweet potato, greens'},
      ],
      [
        {'icon': Icons.breakfast_dining, 'title': 'Breakfast', 'subtitle': 'Greek yogurt, berries, granola'},
        {'icon': Icons.lunch_dining, 'title': 'Lunch', 'subtitle': 'Beef, quinoa, mixed veg'},
        {'icon': Icons.dinner_dining, 'title': 'Dinner', 'subtitle': 'Turkey burger, brown rice, salad'},
      ],
      [
        {'icon': Icons.breakfast_dining, 'title': 'Breakfast', 'subtitle': 'Protein shake, toast, peanut butter'},
        {'icon': Icons.lunch_dining, 'title': 'Lunch', 'subtitle': 'Fish, pasta, spinach'},
        {'icon': Icons.dinner_dining, 'title': 'Dinner', 'subtitle': 'Steak, mashed potato, green beans'},
      ],
      [
        {'icon': Icons.breakfast_dining, 'title': 'Breakfast', 'subtitle': 'Omelet, cheese, tomatoes'},
        {'icon': Icons.lunch_dining, 'title': 'Lunch', 'subtitle': 'Chicken wrap, salad'},
        {'icon': Icons.dinner_dining, 'title': 'Dinner', 'subtitle': 'Pasta bolognese, parmesan'},
      ],
      [
        {'icon': Icons.breakfast_dining, 'title': 'Breakfast', 'subtitle': 'Cottage cheese, pineapple, almonds'},
        {'icon': Icons.lunch_dining, 'title': 'Lunch', 'subtitle': 'Grilled salmon, couscous, veggies'},
        {'icon': Icons.dinner_dining, 'title': 'Dinner', 'subtitle': 'Egg fried rice, chicken'},
      ],
      [
        {'icon': Icons.breakfast_dining, 'title': 'Breakfast', 'subtitle': 'Bagel, eggs, ham'},
        {'icon': Icons.lunch_dining, 'title': 'Lunch', 'subtitle': 'Beef chili, brown bread'},
        {'icon': Icons.dinner_dining, 'title': 'Dinner', 'subtitle': 'Chicken, pasta, pesto'},
      ],
      [
        {'icon': Icons.breakfast_dining, 'title': 'Breakfast', 'subtitle': 'Protein pancakes, berries'},
        {'icon': Icons.lunch_dining, 'title': 'Lunch', 'subtitle': 'Tuna sandwich, avocado'},
        {'icon': Icons.dinner_dining, 'title': 'Dinner', 'subtitle': 'Lamb, rice, salad'},
      ],
    ],
    'endurance': [
      [
        {'icon': Icons.breakfast_dining, 'title': 'Breakfast', 'subtitle': 'Oatmeal, banana, honey'},
        {'icon': Icons.lunch_dining, 'title': 'Lunch', 'subtitle': 'Chicken sandwich, orange juice'},
        {'icon': Icons.dinner_dining, 'title': 'Dinner', 'subtitle': 'Pasta, tomato sauce, grilled veg'},
      ],
      [
        {'icon': Icons.breakfast_dining, 'title': 'Breakfast', 'subtitle': 'Granola, yogurt, strawberries'},
        {'icon': Icons.lunch_dining, 'title': 'Lunch', 'subtitle': 'Turkey breast, mashed potatoes'},
        {'icon': Icons.dinner_dining, 'title': 'Dinner', 'subtitle': 'Rice, fish, peas'},
      ],
      [
        {'icon': Icons.breakfast_dining, 'title': 'Breakfast', 'subtitle': 'Toast, jam, boiled eggs'},
        {'icon': Icons.lunch_dining, 'title': 'Lunch', 'subtitle': 'Spaghetti, meatballs'},
        {'icon': Icons.dinner_dining, 'title': 'Dinner', 'subtitle': 'Salad, grilled chicken, beans'},
      ],
      [
        {'icon': Icons.breakfast_dining, 'title': 'Breakfast', 'subtitle': 'Cereal, banana'},
        {'icon': Icons.lunch_dining, 'title': 'Lunch', 'subtitle': 'Chicken pasta, veggies'},
        {'icon': Icons.dinner_dining, 'title': 'Dinner', 'subtitle': 'Soup, brown bread, cheese'},
      ],
      [
        {'icon': Icons.breakfast_dining, 'title': 'Breakfast', 'subtitle': 'Scrambled eggs, toast'},
        {'icon': Icons.lunch_dining, 'title': 'Lunch', 'subtitle': 'Grilled shrimp, salad'},
        {'icon': Icons.dinner_dining, 'title': 'Dinner', 'subtitle': 'Stew, wholegrain rice'},
      ],
      [
        {'icon': Icons.breakfast_dining, 'title': 'Breakfast', 'subtitle': 'Fruit smoothie, oats'},
        {'icon': Icons.lunch_dining, 'title': 'Lunch', 'subtitle': 'Chicken & veg stir fry'},
        {'icon': Icons.dinner_dining, 'title': 'Dinner', 'subtitle': 'Tuna salad, bread'},
      ],
      [
        {'icon': Icons.breakfast_dining, 'title': 'Breakfast', 'subtitle': 'Eggs, cheese sandwich'},
        {'icon': Icons.lunch_dining, 'title': 'Lunch', 'subtitle': 'Falafel, pita, salad'},
        {'icon': Icons.dinner_dining, 'title': 'Dinner', 'subtitle': 'Veggie chili, brown rice'},
      ],
    ],
  };

  final motivationalQuotes = {
    'lose_weight': "Stay strong! Each day gets you closer. 🔥",
    'gain_muscle': "Build it, don’t quit! 💪",
    'endurance': "Go further every day. 🏃‍♂️",
  };

  @override
  void initState() {
    super.initState();
    fetchData();
  }

  Future<void> fetchData() async {
    setState(() {
      isLoading = true;
      hasError = false;
    });

    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) {
      setState(() {
        hasError = true;
        isLoading = false;
      });
      return;
    }

    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(userId).get();
      final data = doc.data();
      fitnessGoal = data?['fitnessGoal'];
      planMonths = data?['planMonths'] ?? 1;
      if (data?['programStartDate'] != null) {
        Timestamp ts = data!['programStartDate'];
        programStartDate = ts.toDate();
      } else {
        programStartDate = null;
      }

      setState(() {
        isLoading = false;
      });
      if (fitnessGoal != null && programStartDate != null) {
        programDay = DateTime.now().difference(programStartDate!).inDays + 1;
      } else {
        programDay = 1;
      }
      // Reset checks when new data is loaded
      _resetCheckState();
    } catch (e) {
      setState(() {
        hasError = true;
        isLoading = false;
      });
    }
  }

  void _resetCheckState() {
    final workoutsList = workouts[fitnessGoal] ?? [];
    final mealsList = meals[fitnessGoal] ?? [];
    final int uniqueDays = workoutsList.length;
    final int currentDayInCycle = uniqueDays > 0 ? ((programDay - 1) % uniqueDays) : 0;
    // get counts for today
    int workoutCount = (uniqueDays > 0 && currentDayInCycle < workoutsList.length) ? (workoutsList[currentDayInCycle].length) : 0;
    int mealCount = (mealsList.length > 0 && currentDayInCycle < mealsList.length) ? (mealsList[currentDayInCycle].length) : 0;
    workoutChecked = List.filled(workoutCount, false);
    mealChecked = List.filled(mealCount, false);
  }

  // Re-initialize if needed on every build
  void _ensureCheckState(List workoutList, List mealList) {
    workoutChecked ??= List.filled(workoutList.length, false);
    mealChecked ??= List.filled(mealList.length, false);

    if (workoutChecked!.length != workoutList.length) {
      workoutChecked = List.filled(workoutList.length, false);
    }
    if (mealChecked!.length != mealList.length) {
      mealChecked = List.filled(mealList.length, false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final workoutsList = workouts[fitnessGoal] ?? [];
    final mealsList = meals[fitnessGoal] ?? [];
    final int uniqueDays = workoutsList.length;
    final int totalDays = (planMonths ?? 1) * 30;
    int shownDay = (programDay > totalDays) ? totalDays : programDay;
    int currentDayInCycle = uniqueDays > 0 ? ((programDay - 1) % uniqueDays) : 0;

    final workoutList = (uniqueDays > 0 && currentDayInCycle < workoutsList.length)
        ? workoutsList[currentDayInCycle]
        : [];
    final mealList = (mealsList.length > 0 && currentDayInCycle < mealsList.length)
        ? mealsList[currentDayInCycle]
        : [];

    _ensureCheckState(workoutList, mealList);

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/customizedprogram.jpg',
              fit: BoxFit.cover,
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.black.withOpacity(0.7), Colors.green.withOpacity(0.6)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.18),
                          blurRadius: 15,
                          offset: Offset(0, 6),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
                    child: Row(
                      children: [
                        Icon(Icons.flag, color: Colors.yellow[200], size: 32),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            fitnessGoal == null
                                ? "No Goal Set"
                                : "Day $shownDay of $totalDays – ${planMonths ?? 1} Month Plan",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Poppins-Bold',
                              shadows: [
                                Shadow(
                                  blurRadius: 5.0,
                                  color: Colors.black.withOpacity(0.6),
                                  offset: Offset(1, 2),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (!isLoading && !hasError)
                          IconButton(
                            icon: Icon(Icons.refresh, color: Colors.white),
                            onPressed: fetchData,
                          ),
                      ],
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.topLeft,
                  child: Padding(
                    padding: EdgeInsets.only(left: 10, top: 6),
                    child: IconButton(
                      icon: Icon(Icons.arrow_back, color: Colors.white, size: 28),
                      onPressed: () {
                        Navigator.pop(context);
                      },
                    ),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: isLoading
                        ? CircularProgressIndicator(color: Colors.white)
                        : hasError
                        ? _errorWidget(context)
                        : (fitnessGoal == null || programStartDate == null
                        ? _noGoalWidget(context)
                        : (programDay > totalDays
                        ? _finishedWidget(context)
                        : _mainContent(context, workoutList, mealList))),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _mainContent(BuildContext context, List workoutList, List mealList) {
    String goal = fitnessGoal ?? '';
    String quote = motivationalQuotes[goal] ?? "";

    return SingleChildScrollView(
      child: Column(
        children: [
          if (quote.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                quote,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.yellow[100],
                  fontFamily: 'Poppins-Bold',
                  shadows: [
                    Shadow(
                      blurRadius: 4.0,
                      color: Colors.black.withOpacity(0.5),
                      offset: Offset(1, 2),
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
            ),
          _programSection(context, "Today's Workout", workoutList, workoutChecked!, true),
          SizedBox(height: 18),
          _programSection(context, "Today's Meal Plan", mealList, mealChecked!, false),
        ],
      ),
    );
  }

  Widget _programSection(BuildContext context, String title, List items, List<bool> checkedList, bool isWorkout) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.bold,
            fontFamily: 'Poppins-Bold',
            color: Colors.white,
            shadows: [
              Shadow(
                blurRadius: 5.0,
                color: Colors.black.withOpacity(0.8),
                offset: Offset(2, 2),
              ),
            ],
          ),
          textAlign: TextAlign.center,
        ),
        SizedBox(height: 10),
        for (int i = 0; i < items.length; i++)
          _programCard(context, items[i]['icon'] as IconData, items[i]['title'] as String, items[i]['subtitle'] as String,
              checkedList, i, isWorkout),
        SizedBox(height: 14),
      ],
    );
  }

  Widget _programCard(BuildContext context, IconData icon, String title, String subtitle, List<bool> checkedList, int idx, bool isWorkout) {
    return Container(
      width: MediaQuery.of(context).size.width * 0.75,
      margin: EdgeInsets.symmetric(vertical: 7),
      child: Card(
        elevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        color: Colors.white.withOpacity(0.11),
        child: ListTile(
          leading: Icon(icon, color: Colors.greenAccent, size: 32),
          title: Text(title, style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
          subtitle: Text(subtitle, style: TextStyle(color: Colors.white70, fontSize: 15)),
          trailing: GestureDetector(
            onTap: () {
              setState(() {
                checkedList[idx] = !checkedList[idx];
              });
            },
            child: Icon(
              checkedList[idx] ? Icons.check_circle : Icons.check_circle_outline,
              color: checkedList[idx] ? Colors.greenAccent : Colors.white54,
              size: 30,
            ),
          ),
        ),
      ),
    );
  }

  Widget _noGoalWidget(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.flag_outlined, color: Colors.yellow[200], size: 56),
        SizedBox(height: 10),
        Text(
          "No goal set!",
          style: TextStyle(fontSize: 22, color: Colors.white, fontWeight: FontWeight.bold),
        ),
        SizedBox(height: 6),
        Text(
          "Set your goal to begin your custom program.",
          style: TextStyle(fontSize: 16, color: Colors.white70),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _goalErrorWidget(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 60),
        SizedBox(height: 10),
        Text(
          "Your program for today is not set.",
          style: TextStyle(fontSize: 20, color: Colors.white, fontWeight: FontWeight.bold),
        ),
        SizedBox(height: 6),
        Text(
          "Please check with your trainer or try again tomorrow.",
          style: TextStyle(fontSize: 16, color: Colors.white70),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _errorWidget(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.error, color: Colors.red, size: 50),
        SizedBox(height: 10),
        Text(
          "Failed to load program.",
          style: TextStyle(fontSize: 22, color: Colors.white, fontWeight: FontWeight.bold),
        ),
        SizedBox(height: 6),
        Text(
          "Check your connection or try again.",
          style: TextStyle(fontSize: 16, color: Colors.white70),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _finishedWidget(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.celebration, color: Colors.yellow[200], size: 70),
        SizedBox(height: 14),
        Text(
          "You completed your program!",
          style: TextStyle(fontSize: 24, color: Colors.white, fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
        SizedBox(height: 7),
        Text(
          "Set a new goal or restart for more progress!",
          style: TextStyle(fontSize: 16, color: Colors.white70),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
