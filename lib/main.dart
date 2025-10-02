// lib/main.dart
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'auth/login_screen.dart';
import 'dashboards/teacher_dashboard.dart';
import 'dashboards/principal_dashboard.dart';
import 'dashboards/rdd_dashboard.dart';

// NOTE: You must generate firebase_options.dart using 'flutterfire configure'
import 'firebase_options.dart'; 

// Set this to true to skip Firebase init for initial UI checks
const bool isUITesting = false; 

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!isUITesting) {
    try {
      // Use the generated options
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } catch (e) {
      print("❌ Firebase init failed: $e");
    }
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Academic Monitor",
      theme: ThemeData(primarySwatch: Colors.deepPurple, useMaterial3: true),
      debugShowCheckedModeBanner: false,
      home: isUITesting
          // Use this for static UI previews
          ? const TeacherDashboard() 
          : const AuthWrapper(),
    );
  }
}

// lib/main.dart (MODIFIED AuthWrapper)

// ... (other imports)

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // 1. Loading/Error State
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        // 2. Logged Out
        if (!snapshot.hasData || snapshot.data == null) {
          return const LoginScreen(); //
        }
        
        // 3. Logged In: Determine Role
        final userUid = snapshot.data!.uid;

        return FutureBuilder<DocumentSnapshot>(
          // Fetch the user's document from the 'users' collection
          future: FirebaseFirestore.instance
              .collection('users')
              .doc(userUid)
              .get(),
          builder: (context, snap) {
            // Loading while fetching user data
            if (snap.connectionState == ConnectionState.waiting) {
              return const Scaffold(body: Center(child: CircularProgressIndicator()));
            }

            // **NEW LOGIC: Handle User Data Not Found / Error**
            if (snap.hasError || !snap.data!.exists) {
              // If the document doesn't exist, the user's profile is corrupted.
              // Force logout to send them back to Login/Register.
              FirebaseAuth.instance.signOut();
              // Show a temporary message before the logout stream triggers the LoginScreen
              return const Scaffold(body: Center(child: Text("Profile data corrupted. Logging out...")));
            }
            // **END NEW LOGIC**
            
            // 4. Role Mapping
            final userRole = snap.data!['role'];
            
            if (userRole == 'teacher') return const TeacherDashboard(); //
            if (userRole == 'principal') return const PrincipalDashboard(); //
                        if (userRole == 'rdd') return const RddDashboard(); //
            
            // Fallback for missing role data
            return const Scaffold(body: Center(child: Text("Role data missing. Contact admin.")));
          },
        );
      },
    );
  }
}