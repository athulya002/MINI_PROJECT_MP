// lib/auth/login_screen.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'registration_select_role_screen.dart'; 
import 'auth_helpers.dart'; 

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool _isLoading = false;

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: primaryPurple),
    );
  }

  Future<void> _login() async {
    setState(() => _isLoading = true);
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );
      // AuthWrapper in main.dart handles navigation on success
    } on FirebaseAuthException catch (e) {
      _showMessage("Login failed: ${e.message}");
    } catch (e) {
      _showMessage("An unknown error occurred.");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundGrey,
      appBar: AppBar(
        backgroundColor: primaryPurple,
        title: const Text("User Login", style: TextStyle(color: textLight)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(30),
        child: Column(
          children: [
            ThemedTextField(controller: emailController, label: "Email"),
            ThemedTextField(controller: passwordController, label: "Password", obscureText: true),
            const SizedBox(height: 30),
            ThemedButton(text: "LOGIN", onPressed: _login, isLoading: _isLoading),
            const SizedBox(height: 20),
            TextButton(
              onPressed: () {
                Navigator.of(context).push(MaterialPageRoute(
                  builder: (context) => const RegistrationSelectRoleScreen(),
                ));
              },
              child: const Text(
                "Don't have an account? Register Here",
                style: TextStyle(color: accentOrange, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }
}