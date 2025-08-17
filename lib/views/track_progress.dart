import 'package:flutter/material.dart';

class WorkoutsGuideScreen extends StatelessWidget {
  // List of workouts with GIFs and description
  final List<Map<String, String>> workouts = [
    {
      "gif": "assets/gifs/barbell-good-morning.gif",
      "desc": "Hinge at the hips with a barbell on your back, keeping your back straight—targets hamstrings and glutes.",
    },
    {
      "gif": "assets/gifs/bodyweight-squat.gif",
      "desc": "Lower your body by bending your knees and hips, then return to standing—works quads, glutes, and hamstrings.",
    },
    {
      "gif": "assets/gifs/cable-pushdown.gif",
      "desc": "Pull the cable bar down from shoulder height to your thighs with straight arms—targets the lats and upper back.",
    },
    {
      "gif": "assets/gifs/db-tricep-kickback.gif",
      "desc": "Sitting and bent forward, raise dumbbells out to the sides—activates rear delts and upper back.",
    },
    {
      "gif": "assets/gifs/dumbbell-tricep-kickback.gif",
      "desc": "With one knee on a bench, extend the dumbbell back by straightening your elbow—focuses on the triceps.",
    },
    {
      "gif": "assets/gifs/extensoren_unterarm_curls-kurzhantel-obergriff.gif",
      "desc": "Curl a dumbbell upward using only your wrist—trains the forearm extensors.",
    },
    {
      "gif": "assets/gifs/pulldown.gif",
      "desc": "Pull the bar down to your chest from overhead while seated—works the lats and upper back.",
    },
    {
      "gif": "assets/gifs/squat-tempo-4010.gif",
      "desc": "With a barbell on your shoulders, squat down and stand up—primary exercise for quads, glutes, and hamstrings.",
    },
    {
      "gif": "assets/gifs/tríceps-mergulho.gif",
      "desc": "Lower your body in front of a bench by bending your elbows, then push back up—targets triceps and shoulders.",
    },
    {
      "gif": "assets/gifs/Barbell-Bulgarian-Split-Squat.gif",
      "desc": "With one foot elevated behind you and a barbell on your back, squat down on the front leg—great for quads and glutes.",
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // ✅ Background Image
          Positioned.fill(
            child: Image.asset(
              'assets/images/tpbackground.jpg',
              fit: BoxFit.cover,
            ),
          ),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ✅ Back Button
                Padding(
                  padding: EdgeInsets.only(top: 12, left: 8),
                  child: IconButton(
                    icon: Icon(Icons.arrow_back, color: Colors.white, size: 28),
                    onPressed: () {
                      Navigator.pop(context);
                    },
                  ),
                ),
                // ✅ Title (centered and bigger)
                Padding(
                  padding: EdgeInsets.only(top: 25, bottom: 30),
                  child: Center(
                    child: Text(
                      "Workouts Guide",
                      style: TextStyle(
                        fontSize: 42, // Bigger
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Poppins-Bold',
                        color: Colors.white,
                        shadows: [
                          Shadow(
                            blurRadius: 12,
                            color: Colors.black.withOpacity(0.8),
                            offset: Offset(2, 3),
                          ),
                          Shadow(
                            blurRadius: 7.0,
                            color: Colors.black.withOpacity(0.45),
                            offset: Offset(1, 1),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                // ✅ Grid of workout cards
                Expanded(
                  child: GridView.count(
                    crossAxisCount: 5, // You can use 2 or 3 for bigger GIFs, 5 will make them very small!
                    crossAxisSpacing: 20,
                    mainAxisSpacing: 20,
                    padding: EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                    children: workouts
                        .map((workout) => WorkoutCard(
                      gifPath: workout["gif"]!,
                      description: workout["desc"]!,
                    ))
                        .toList(),
                  ),
                ),
                SizedBox(height: 3),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class WorkoutCard extends StatelessWidget {
  final String gifPath;
  final String description;

  const WorkoutCard({
    required this.gifPath,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.7),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black45,
            blurRadius: 8,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Flexible(
            flex: 2,
            child: ClipRRect(
              borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
              child: Image.asset(
                gifPath,
                height: 500,
                width: double.infinity,
                fit: BoxFit.cover,
                gaplessPlayback: true,
              ),
            ),
          ),
          // Description background with fixed height
          Container(
            width: double.infinity,
            height: 95, // FIXED HEIGHT: Makes all description borders the same
            padding: EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.60),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
            ),
            child: Center(
              child: Text(
                description,
                style: TextStyle(
                  fontFamily: 'Poppins-Regular',
                  color: Colors.white,
                  fontSize: 16,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
