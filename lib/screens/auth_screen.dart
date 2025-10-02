// lib/screens/auth_screen.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../firebase_service.dart'; // Import the service you created

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final FirebaseService _authService = FirebaseService();
  
  bool _isLogin = true; // State to switch between Login and Register
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // Utility to show messages (errors or success)
  void _showMessage(String message, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  // --- Authentication Handler ---
  // (inside _AuthScreenState)

// --- Authentication Handler ---
void _submitAuthForm() async {
  final email = _emailController.text.trim();
  final password = _passwordController.text.trim();

  if (email.isEmpty || password.isEmpty) {
    _showMessage('Please enter both email and password.');
    return;
  }

  setState(() {
    _isLoading = true;
  });

  try {
    User ? user;

    if (_isLogin) {
      // Test Login
      user = await _authService.signInWithEmail(email, password);
    } else {
      // Test Registration
      user = await _authService.registerWithEmail(email, password);
    }

    setState(() {
      _isLoading = false; // Stop loading regardless of outcome
    });

    if (user != null) {
      // SUCCESS! Do NOT use Navigator.push here.
      // The successful login/registration automatically updates the
      // FirebaseAuth stream, which triggers the StreamBuilder in AuthWrapper
      // in main.dart to navigate to HomeScreen.
      _showMessage(_isLogin ? 'Login successful! Redirecting...' : 'Registration successful! Redirecting...', isError: false);
      
      // The user object is now available globally, and the main screen will change.

    } else {
      // Failure is usually caught by the catch block below, 
      // but this acts as a final safeguard if Firebase returns null without an exception.
      _showMessage('Authentication failed. Check credentials or try again.');
    }

  } catch (e) {
    setState(() {
      _isLoading = false;
    });
    // This catches FirebaseAuthException and prints a cleaner error
    String errorMessage = e.toString().contains(']') 
        ? e.toString().split(']')[1].trim() 
        : 'An unknown error occurred.';
        
    _showMessage(errorMessage);
  }
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isLogin ? 'Firebase Login Test' : 'Firebase Register Test'),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(30.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              // Email Input
              TextField(
                controller: _emailController,
                decoration: const InputDecoration(labelText: 'Email'),
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 20),
              
              // Password Input
              TextField(
                controller: _passwordController,
                decoration: const InputDecoration(labelText: 'Password'),
                obscureText: true,
              ),
              const SizedBox(height: 40),
              
              // Submit Button (Login/Register)
              _isLoading
                  ? const CircularProgressIndicator()
                  : ElevatedButton(
                      onPressed: _submitAuthForm,
                      child: Text(_isLogin ? 'Login' : 'Register'),
                    ),
              const SizedBox(height: 20),
              
              // Toggle Button
              TextButton(
                onPressed: () {
                  setState(() {
                    _isLogin = !_isLogin;
                  });
                },
                child: Text(_isLogin 
                    ? 'Need an account? Register' 
                    : 'Already have an account? Login'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}