import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class SignUpScreen extends StatefulWidget {
  @override
  _SignUpScreenState createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  String? _selectedGender;
  bool isLoading = false;

  bool _usernameValid = false;
  bool _passwordLengthValid = false;
  bool _passwordHasLetter = false;
  bool _passwordsMatch = false;

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    _usernameController.addListener(_validateInput);
    _passwordController.addListener(_validateInput);
    _confirmPasswordController.addListener(_validateInput);
  }

  void _validateInput() {
    final username = _usernameController.text.trim();
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    setState(() {
      _usernameValid = username.length >= 3 && username.length <= 20;
      _passwordLengthValid = password.length >= 6;
      _passwordHasLetter = RegExp(r'[A-Za-z]').hasMatch(password);
      _passwordsMatch = password == confirmPassword && password.isNotEmpty;
    });
  }

  Future<void> _registerUser() async {
    if (!_usernameValid || !_passwordLengthValid || !_passwordHasLetter || !_passwordsMatch) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Please fix the requirements before signing up.")),
      );
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    if (_selectedGender == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Please select your gender.")),
      );
      return;
    }

    setState(() => isLoading = true);

    final username = _usernameController.text.trim();
    final fullName = _fullNameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    try {
      final usernameQuery = await _firestore
          .collection('users')
          .where('username', isEqualTo: username)
          .limit(1)
          .get();

      if (usernameQuery.docs.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Username already exists. Try another one.")),
        );
        setState(() => isLoading = false);
        return;
      }

      UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      String uid = userCredential.user!.uid;

      try {
        await _firestore.collection('users').doc(uid).set({
          'uid': uid,
          'username': username,
          'fullName': fullName,
          'email': email,
          'gender': _selectedGender,
          'createdAt': FieldValue.serverTimestamp(),
          'isAdmin': false, // <--- ALWAYS FALSE FOR ALL NEW USERS
        });
      } catch (e) {
        await userCredential.user!.delete();
        rethrow;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Signed Up Successfully!")),
      );

      Navigator.pushReplacementNamed(context, '/agreement');
    } on FirebaseAuthException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message ?? "Registration failed")),
      );
    } catch (e) {
      print("SIGN UP ERROR: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Something went wrong: $e")),
      );
    } finally {
      setState(() => isLoading = false);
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
        SizedBox(width: 5),
        Text(
          text,
          style: GoogleFonts.poppins(fontSize: 13, color: met ? Colors.green : Colors.grey[700]),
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
              'assets/images/signup.jpeg',
              fit: BoxFit.cover,
            ),
          ),
          Positioned.fill(
            child: Container(
              color: Colors.black.withOpacity(0.18),
            ),
          ),
          Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(24),
              child: Card(
                color: Colors.blueGrey.shade50.withOpacity(0.82),
                elevation: 10,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 36),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: 400),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          Text(
                            "Create Account",
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Poppins-Bold',
                              color: Colors.blueGrey.shade900,
                              shadows: [Shadow(blurRadius: 6, color: Colors.black12)],
                            ),
                          ),
                          SizedBox(height: 24),
                          TextFormField(
                            controller: _usernameController,
                            style: GoogleFonts.poppins(fontSize: 18),
                            decoration: InputDecoration(
                              labelText: "Username",
                              labelStyle: GoogleFonts.poppins(fontSize: 18),
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            validator: (val) => val!.isEmpty ? "Enter a username" : null,
                          ),
                          SizedBox(height: 6),
                          _requirement("3-20 characters", _usernameValid),
                          SizedBox(height: 16),
                          TextFormField(
                            controller: _fullNameController,
                            style: GoogleFonts.poppins(fontSize: 18),
                            decoration: InputDecoration(
                              labelText: "Full Name",
                              labelStyle: GoogleFonts.poppins(fontSize: 18),
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            validator: (val) => val!.isEmpty ? "Enter your name" : null,
                          ),
                          SizedBox(height: 16),
                          TextFormField(
                            controller: _emailController,
                            style: GoogleFonts.poppins(fontSize: 18),
                            keyboardType: TextInputType.emailAddress,
                            decoration: InputDecoration(
                              labelText: "Email",
                              labelStyle: GoogleFonts.poppins(fontSize: 18),
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            validator: (val) => val!.isEmpty ? "Enter a valid email" : null,
                          ),
                          SizedBox(height: 16),
                          DropdownButtonFormField<String>(
                            value: _selectedGender,
                            items: ['Male', 'Female'].map((gender) {
                              return DropdownMenuItem<String>(
                                value: gender,
                                child: Text(gender),
                              );
                            }).toList(),
                            onChanged: (val) {
                              setState(() => _selectedGender = val);
                            },
                            decoration: InputDecoration(
                              labelText: "Gender",
                              labelStyle: GoogleFonts.poppins(fontSize: 18),
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            validator: (val) => val == null ? "Select your gender" : null,
                          ),
                          SizedBox(height: 16),
                          TextFormField(
                            controller: _passwordController,
                            obscureText: true,
                            style: GoogleFonts.poppins(fontSize: 18),
                            decoration: InputDecoration(
                              labelText: "Password",
                              labelStyle: GoogleFonts.poppins(fontSize: 18),
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            validator: (val) =>
                            val!.length < 6 ? "Password too short" : null,
                          ),
                          SizedBox(height: 6),
                          Row(
                            children: [
                              _requirement("6+ characters", _passwordLengthValid),
                              SizedBox(width: 10),
                              _requirement("At least 1 letter", _passwordHasLetter),
                            ],
                          ),
                          SizedBox(height: 16),
                          TextFormField(
                            controller: _confirmPasswordController,
                            obscureText: true,
                            style: GoogleFonts.poppins(fontSize: 18),
                            decoration: InputDecoration(
                              labelText: "Confirm Password",
                              labelStyle: GoogleFonts.poppins(fontSize: 18),
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            validator: (val) => val != _passwordController.text ? "Passwords do not match" : null,
                          ),
                          SizedBox(height: 6),
                          _requirement("Passwords match", _passwordsMatch),
                          SizedBox(height: 24),
                          isLoading
                              ? CircularProgressIndicator()
                              : SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _registerUser,
                              child: Text("Sign Up"),
                              style: ElevatedButton.styleFrom(
                                padding: EdgeInsets.symmetric(vertical: 16),
                                backgroundColor: Colors.green,
                                foregroundColor: Colors.white,
                                textStyle: TextStyle(
                                    fontSize: 18, fontFamily: 'Poppins-Bold'),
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
          ),
        ],
      ),
    );
  }
}
