import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class LoginScreen extends StatefulWidget {
  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with TickerProviderStateMixin {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isPasswordVisible = false;
  bool _isLoading = false;
  bool _isButtonActive = false;

  bool _usernameValid = false;
  bool _passwordLengthValid = false;
  bool _passwordHasLetter = false;

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  late AnimationController _animationController;
  late Animation<Offset> _textSlideAnimation;
  late AnimationController _buttonRotationController;
  late Animation<double> _rotationAnimation;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      duration: Duration(milliseconds: 800),
      vsync: this,
    );

    _textSlideAnimation = Tween<Offset>(
      begin: Offset(0, -1),
      end: Offset(0, 0),
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    ));

    _buttonRotationController = AnimationController(
      duration: Duration(milliseconds: 500),
      vsync: this,
    );

    _rotationAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _buttonRotationController,
        curve: Curves.easeOutBack,
      ),
    );

    Future.delayed(const Duration(milliseconds: 300), () {
      _animationController.forward();
    });

    _usernameController.addListener(_validateInput);
    _passwordController.addListener(_validateInput);
  }

  void _validateInput() {
    final wasActive = _isButtonActive;
    final username = _usernameController.text.trim();
    final password = _passwordController.text;

    setState(() {
      _usernameValid = username.length >= 3 && username.length <= 20;
      _passwordLengthValid = password.length >= 6;
      _passwordHasLetter = RegExp(r'[A-Za-z]').hasMatch(password);

      _isButtonActive = _usernameValid && _passwordLengthValid && _passwordHasLetter;
    });

    if (!wasActive && _isButtonActive) {
      _buttonRotationController.forward(from: 0);
    }
  }

  Future<void> _handleLogin() async {
    if (!_isButtonActive) return;

    setState(() => _isLoading = true);

    try {
      final username = _usernameController.text.trim();
      final password = _passwordController.text.trim();

      // 1) Find user by username in Firestore
      final querySnapshot = await _firestore
          .collection('users')
          .where('username', isEqualTo: username)
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        throw FirebaseAuthException(
          code: 'user-not-found',
          message: 'No user found with that username.',
        );
      }

      final userDoc = querySnapshot.docs.first;
      final userData = userDoc.data();
      final email = userData['email'];

      if (email == null || (email is String && email.trim().isEmpty)) {
        throw FirebaseAuthException(
          code: 'invalid-email',
          message: 'Email is missing for this username. Please contact support.',
        );
      }

      // 2) Sign in with email/password
      await _auth.signInWithEmailAndPassword(
        email: email as String,
        password: password,
      );

      // 3) Read the latest user doc (may contain role updates)
      final latestSnap = await _firestore.collection('users').doc(userDoc.id).get();
      final latestData = latestSnap.data() ?? {};

      // Support legacy isAdmin; default to user
      String role = (latestData['role'] is String) ? (latestData['role'] as String) : '';
      final isAdminLegacy = latestData['isAdmin'] == true;

      if (role.isEmpty) {
        role = isAdminLegacy ? 'admin' : 'user';
        await _firestore.collection('users').doc(userDoc.id).set(
          {'role': role},
          SetOptions(merge: true),
        );
      }

      // 4) Route based on role
      if (!mounted) return;
      final normalized = role.toLowerCase().trim();
      if (normalized == 'admin') {
        Navigator.pushReplacementNamed(context, '/admin');
      } else if (normalized == 'coach') {
        Navigator.pushReplacementNamed(context, '/coach');  // ✅ NEW
      } else {
        Navigator.pushReplacementNamed(context, '/dashboard');
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message ?? "Login failed")),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Something went wrong")),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _requirement(String text, bool met) {
    return Row(
      children: [
        Icon(
          met ? Icons.check_circle : Icons.radio_button_unchecked,
          color: met ? Colors.green : Colors.grey,
          size: 18,
        ),
        const SizedBox(width: 5),
        Text(
          text,
          style: GoogleFonts.poppins(fontSize: 13, color: met ? Colors.green : Colors.grey),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/login.jpg',
              fit: BoxFit.cover,
            ),
          ),
          Positioned.fill(
            child: Container(
              color: Colors.black.withOpacity(0.23),
            ),
          ),
          Center(
            child: Card(
              color: Colors.blueGrey.shade50.withOpacity(0.82),
              elevation: 10,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 36),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SlideTransition(
                        position: _textSlideAnimation,
                        child: Center(
                          child: Text(
                            "Welcome to GoalFit!",
                            style: GoogleFonts.poppins(
                              fontSize: 30,
                              fontWeight: FontWeight.bold,
                              color: Colors.blueGrey.shade900,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                      const SizedBox(height: 30),
                      TextField(
                        controller: _usernameController,
                        style: GoogleFonts.poppins(fontSize: 20, color: Colors.blueGrey.shade900),
                        decoration: InputDecoration(
                          labelText: "Username",
                          labelStyle: GoogleFonts.poppins(fontSize: 19, color: Colors.blueGrey.shade700),
                          filled: true,
                          fillColor: Colors.blueGrey.shade50,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          prefixIcon: Icon(Icons.person, size: 26, color: Colors.blueGrey.shade700),
                        ),
                      ),
                      const SizedBox(height: 6),
                      _requirement("3-20 characters", _usernameValid),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _passwordController,
                        obscureText: !_isPasswordVisible,
                        style: GoogleFonts.poppins(fontSize: 20, color: Colors.blueGrey.shade900),
                        decoration: InputDecoration(
                          labelText: "Password",
                          labelStyle: GoogleFonts.poppins(fontSize: 19, color: Colors.blueGrey.shade700),
                          filled: true,
                          fillColor: Colors.blueGrey.shade50,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          prefixIcon: Icon(Icons.lock, size: 26, color: Colors.blueGrey.shade700),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _isPasswordVisible ? Icons.visibility : Icons.visibility_off,
                              size: 24,
                              color: Colors.blueGrey.shade400,
                            ),
                            onPressed: () {
                              setState(() {
                                _isPasswordVisible = !_isPasswordVisible;
                              });
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          _requirement("6+ characters", _passwordLengthValid),
                          const SizedBox(width: 12),
                          _requirement("At least 1 letter", _passwordHasLetter),
                        ],
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: AnimatedBuilder(
                          animation: _rotationAnimation,
                          builder: (context, child) {
                            return Transform.rotate(
                              angle: _rotationAnimation.value * 2 * 3.1416,
                              child: ElevatedButton(
                                onPressed: _isButtonActive && !_isLoading ? _handleLogin : null,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _isButtonActive ? Colors.green.shade500 : Colors.grey.shade700,
                                  padding: const EdgeInsets.symmetric(vertical: 18),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                child: _isLoading
                                    ? const CircularProgressIndicator(color: Colors.white)
                                    : Text(
                                  "Login",
                                  style: GoogleFonts.poppins(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          TextButton(
                            onPressed: () {},
                            child: Text(
                              "Forgot your password?",
                              style: GoogleFonts.poppins(fontSize: 15, color: Colors.blue.shade700),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              Navigator.pushNamed(context, '/signup');
                            },
                            child: Text(
                              "Sign Up",
                              style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.green.shade700),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
