import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class PricingScreen extends StatefulWidget {
  @override
  _PricingScreenState createState() => _PricingScreenState();
}

class _PricingScreenState extends State<PricingScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeIn;
  late Animation<double> _slideIn;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: Duration(milliseconds: 800),
      vsync: this,
    )..forward();
    _fadeIn = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    _slideIn = CurvedAnimation(parent: _controller, curve: Curves.elasticOut);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  final List<Map<String, dynamic>> plans = [
    {
      "title": "1 Month",
      "icon": Icons.calendar_view_month,
      "price": "\$19",
      "per": "1 month",
      "color": Colors.indigo,
      "features": [
        "Online Coaching & Support",
        "Personalized Meal Plan",
        "Weekly Workout Schedule",
        "Video Demonstrations",
        "Chat with Trainer",
      ],
      "planMonths": 1,
    },
    {
      "title": "3 Months",
      "icon": Icons.calendar_today,
      "price": "\$35",
      "per": "3 months",
      "color": Colors.blue,
      "features": [
        "Online Coaching & Support",
        "Personalized Meal Plan",
        "Weekly Workout Schedule",
        "HD Workout Demos",
        "Nutrition Adjustment",
        "Direct Messaging",
      ],
      "planMonths": 3,
    },
    {
      "title": "6 Months",
      "icon": Icons.event_note,
      "price": "\$80",
      "per": "6 months",
      "color": Colors.green,
      "features": [
        "Full Online Support",
        "Advanced Meal Plans",
        "Custom Workout Videos",
        "Monthly Progress Review",
        "Flexible Plan Changes",
        "Access to All Workouts",
      ],
      "planMonths": 6,
    },
    {
      "title": "Annual",
      "icon": Icons.workspace_premium,
      "price": "\$100",
      "per": "12 months",
      "color": Colors.orange,
      "features": [
        "1-Year Coaching & Nutrition",
        "Unlimited Workout Library",
        "New Workouts Monthly",
        "Personal Trainer Video Calls",
        "All Future Features Free",
        "VIP Support Priority",
      ],
      "planMonths": 12,
    }
  ];

  void _showPaymentDialog(int planMonths, String planTitle, String price, Color color) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _CreditCardDialog(
        planMonths: planMonths,
        planTitle: planTitle,
        price: price,
        color: color,
        onPaymentSuccess: () async {
          final user = FirebaseAuth.instance.currentUser;
          if (user == null) return;
          try {
            await FirebaseFirestore.instance
                .collection('users')
                .doc(user.uid)
                .set({
              'planMonths': planMonths,
              'programStartDate': DateTime.now(),
            }, SetOptions(merge: true));
            // No need to pop dialog here: dialog handles it itself after success animation
            // Go to dashboard directly after payment
            Navigator.of(context).pushNamedAndRemoveUntil('/dashboard', (route) => false);
          } catch (e) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text("Error activating plan. Try again.")),
            );
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Online Coaching Plans", style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: Colors.white),
      ),
      extendBodyBehindAppBar: true,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF22223b), Color(0xFF4a4e69), Color(0xFF9a8c98)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: FadeTransition(
          opacity: _fadeIn,
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(vertical: 60, horizontal: 12),
              child: Wrap(
                spacing: 30,
                runSpacing: 30,
                alignment: WrapAlignment.center,
                children: List.generate(plans.length, (i) {
                  final plan = plans[i];
                  return AnimatedBuilder(
                    animation: _controller,
                    builder: (context, child) {
                      return Transform.scale(
                        scale: _slideIn.value,
                        child: child,
                      );
                    },
                    child: _PlanCard(
                      title: plan["title"],
                      icon: plan["icon"],
                      price: plan["price"],
                      per: plan["per"],
                      color: plan["color"],
                      features: plan["features"],
                      planMonths: plan["planMonths"],
                      isHighlighted: i == 3,
                      onSelect: () =>
                          _showPaymentDialog(plan["planMonths"], plan["title"], plan["price"], plan["color"]),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final String price;
  final String per;
  final Color color;
  final List<String> features;
  final int planMonths;
  final bool isHighlighted;
  final VoidCallback onSelect;

  const _PlanCard({
    required this.title,
    required this.icon,
    required this.price,
    required this.per,
    required this.color,
    required this.features,
    required this.planMonths,
    required this.isHighlighted,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: isHighlighted ? 14 : 7,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        width: 320,
        padding: EdgeInsets.symmetric(vertical: 32, horizontal: 22),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(isHighlighted ? 0.97 : 0.93),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: color.withOpacity(0.8),
            width: isHighlighted ? 3.2 : 1.4,
          ),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.2),
              blurRadius: 16,
              offset: Offset(0, 8),
            )
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 48),
            SizedBox(height: 20),
            Text(
              title.toUpperCase(),
              style: GoogleFonts.poppins(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
                letterSpacing: 2,
                shadows: isHighlighted ? [Shadow(blurRadius: 8, color: color.withOpacity(0.2))] : [],
              ),
            ),
            SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(price, style: GoogleFonts.poppins(
                  fontSize: 38, fontWeight: FontWeight.bold, color: color,
                )),
                SizedBox(width: 4),
                Text(" / ${per}", style: GoogleFonts.poppins(fontSize: 16, color: color)),
              ],
            ),
            SizedBox(height: 10),
            Divider(thickness: 1.4, color: color.withOpacity(0.32)),
            SizedBox(height: 10),
            ...features.map((feat) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4.0),
              child: Row(
                children: [
                  Icon(Icons.check_circle, color: color, size: 20),
                  SizedBox(width: 10),
                  Flexible(
                    child: Text(feat,
                        style: GoogleFonts.poppins(
                          fontSize: 15.5,
                          color: Colors.black87,
                        )),
                  ),
                ],
              ),
            )),
            SizedBox(height: 18),
            AnimatedButton(
              color: color,
              label: isHighlighted ? "Best Value" : "Choose Plan",
              isHighlighted: isHighlighted,
              onTap: onSelect,
            )
          ],
        ),
      ),
    );
  }
}

class AnimatedButton extends StatefulWidget {
  final Color color;
  final String label;
  final bool isHighlighted;
  final VoidCallback onTap;

  const AnimatedButton({
    required this.color,
    required this.label,
    required this.isHighlighted,
    required this.onTap,
  });

  @override
  State<AnimatedButton> createState() => _AnimatedButtonState();
}

class _AnimatedButtonState extends State<AnimatedButton> with SingleTickerProviderStateMixin {
  late AnimationController _btnCtrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _btnCtrl = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 200),
      lowerBound: 0.0,
      upperBound: 0.07,
    );
    _scale = Tween<double>(begin: 1.0, end: 0.93).animate(_btnCtrl);
  }

  @override
  void dispose() {
    _btnCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _btnCtrl.forward(),
      onTapUp: (_) {
        _btnCtrl.reverse();
        widget.onTap();
      },
      onTapCancel: () => _btnCtrl.reverse(),
      child: AnimatedBuilder(
        animation: _btnCtrl,
        builder: (context, child) => Transform.scale(
          scale: _scale.value,
          child: child,
        ),
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: widget.isHighlighted ? widget.color : widget.color.withOpacity(0.85),
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              if (widget.isHighlighted)
                BoxShadow(
                  color: widget.color.withOpacity(0.21),
                  blurRadius: 12,
                  offset: Offset(0, 5),
                )
            ],
          ),
          child: Center(
            child: Text(
              widget.label,
              style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 1.5),
            ),
          ),
        ),
      ),
    );
  }
}

// ---- CREDIT CARD PAYMENT POPUP ----
class _CreditCardDialog extends StatefulWidget {
  final int planMonths;
  final String planTitle;
  final String price;
  final Color color;
  final VoidCallback onPaymentSuccess;

  const _CreditCardDialog({
    required this.planMonths,
    required this.planTitle,
    required this.price,
    required this.color,
    required this.onPaymentSuccess,
  });

  @override
  State<_CreditCardDialog> createState() => _CreditCardDialogState();
}

class _CreditCardDialogState extends State<_CreditCardDialog> with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _cardNumCtrl = TextEditingController();
  final _expCtrl = TextEditingController();
  final _cvvCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  bool _loading = false;
  String? _error;
  bool _success = false;

  @override
  void dispose() {
    _cardNumCtrl.dispose();
    _expCtrl.dispose();
    _cvvCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _showExpiryDatePicker() async {
    DateTime now = DateTime.now();
    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now,
      lastDate: DateTime(now.year + 15),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(primary: widget.color),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      String mm = picked.month.toString().padLeft(2, '0');
      String yy = (picked.year % 100).toString().padLeft(2, '0');
      _expCtrl.text = "$mm/$yy";
      setState(() {});
    }
  }

  Future<void> _payNow() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    await Future.delayed(Duration(seconds: 2));
    setState(() {
      _loading = false;
      _success = true;
    });

    // Success animation for 1.5s, then continue
    await Future.delayed(Duration(milliseconds: 1500));
    Navigator.of(context).pop(); // close dialog
    widget.onPaymentSuccess();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: EdgeInsets.symmetric(horizontal: 18, vertical: 44),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: AnimatedSwitcher(
        duration: Duration(milliseconds: 500),
        child: _success
            ? Container(
          width: 400,
          height: 400,
          alignment: Alignment.center,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.check_circle, color: widget.color, size: 70),
              SizedBox(height: 24),
              Text("Payment Successful!",
                  style: GoogleFonts.poppins(
                      fontWeight: FontWeight.bold, fontSize: 22, color: widget.color)),
            ],
          ),
        )
            : Container(
          width: 400,
          height: 400,
          padding: EdgeInsets.all(18),
          child: Center(
            child: SingleChildScrollView(
              physics: NeverScrollableScrollPhysics(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text("Enter your payment details",
                    style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 21),
                  ),
                  SizedBox(height: 6),
                  Text(
                    "${widget.planTitle} Plan - ${widget.price}",
                    style: GoogleFonts.poppins(color: widget.color, fontWeight: FontWeight.bold, fontSize: 17),
                  ),
                  Divider(height: 28, color: widget.color.withOpacity(0.32)),
                  Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildTextField(
                          controller: _nameCtrl,
                          label: "Cardholder Name",
                          icon: Icons.person,
                          validator: (val) => (val == null || val.trim().isEmpty) ? "Enter cardholder name" : null,
                        ),
                        SizedBox(height: 8),
                        _buildTextField(
                          controller: _cardNumCtrl,
                          label: "Card Number",
                          icon: Icons.credit_card,
                          keyboardType: TextInputType.number,
                          maxLength: 16,
                          validator: (val) {
                            if (val == null || val.trim().length != 16) return "Card number must be 16 digits";
                            if (!RegExp(r'^[0-9]{16}$').hasMatch(val)) return "Card number invalid";
                            return null;
                          },
                        ),
                        SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: Stack(
                                alignment: Alignment.centerRight,
                                children: [
                                  _buildTextField(
                                    controller: _expCtrl,
                                    label: "Expiry (MM/YY)",
                                    icon: Icons.date_range,
                                    maxLength: 5,
                                    keyboardType: TextInputType.number,
                                    validator: (val) {
                                      if (val == null || !RegExp(r'^[0-1][0-9]/[0-9]{2}$').hasMatch(val)) {
                                        return "Format MM/YY";
                                      }
                                      int mm = int.tryParse(val.substring(0, 2)) ?? 0;
                                      int yy = int.tryParse(val.substring(3)) ?? 0;
                                      if (mm < 1 || mm > 12) return "Invalid month";
                                      DateTime now = DateTime.now();
                                      int fullYear = 2000 + yy;
                                      DateTime cardExp = DateTime(fullYear, mm + 1);
                                      if (cardExp.isBefore(now)) return "Card expired";
                                      return null;
                                    },
                                  ),
                                  Positioned(
                                    right: 10,
                                    child: IconButton(
                                      icon: Icon(Icons.calendar_month, color: widget.color, size: 22),
                                      onPressed: _loading ? null : _showExpiryDatePicker,
                                      tooltip: "Pick expiry date",
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: _buildTextField(
                                controller: _cvvCtrl,
                                label: "CVV",
                                icon: Icons.lock,
                                maxLength: 3,
                                keyboardType: TextInputType.number,
                                validator: (val) {
                                  if (val == null || val.length != 3) return "CVV 3 digits";
                                  if (!RegExp(r'^[0-9]{3}$').hasMatch(val)) return "CVV invalid";
                                  return null;
                                },
                              ),
                            ),
                          ],
                        ),
                        if (_error != null) ...[
                          SizedBox(height: 4),
                          Text(_error!, style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                        ],
                        SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            icon: Icon(Icons.payment),
                            label: _loading
                                ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.2))
                                : Text("Pay Now", style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 19,color: Colors.black,)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: widget.color,
                              padding: EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              elevation: 8,
                              shadowColor: widget.color.withOpacity(0.34),
                            ),
                            onPressed: _loading ? null : _payNow,
                          ),
                        ),
                        SizedBox(height: 4),
                        TextButton(
                          child: Text("Cancel", style: GoogleFonts.poppins(color: Colors.grey[800])),
                          onPressed: _loading ? null : () => Navigator.of(context).pop(),
                        )
                      ],
                    ),
                  )
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }


  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    int? maxLength,
    FormFieldValidator<String>? validator,
  }) {
    return TextFormField(
      controller: controller,
      maxLength: maxLength,
      keyboardType: keyboardType,
      validator: validator,
      style: GoogleFonts.poppins(),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: Colors.grey[700]),
        counterText: '',
        filled: true,
        fillColor: Color(0xfff4f5f7),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        contentPadding: EdgeInsets.symmetric(vertical: 15, horizontal: 18),
      ),
    );
  }
}
