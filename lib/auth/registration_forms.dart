// lib/auth/registration_forms.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'auth_helpers.dart';

// --- Base Registration Logic ---
// Handles the Firebase Auth user creation and Firestore document creation
Future<void> _registerUser({
  required BuildContext context,
  required String email,
  required String password,
  required Map<String, dynamic> firestoreData,
}) async {
  try {
    // 1. Create Firebase Auth User
    UserCredential userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    // 2. Add Role-Specific Data to Firestore
    await FirebaseFirestore.instance
        .collection('users')
        .doc(userCredential.user!.uid)
        .set(firestoreData);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Registration successful! Logging you in...", style: TextStyle(color: textLight)),
        backgroundColor: Colors.green,
      ),
    );
    // AuthWrapper handles final redirection to the appropriate dashboard
    Navigator.of(context).popUntil((route) => route.isFirst); 

  } on FirebaseAuthException catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Registration failed: ${e.message}")),
    );
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("An unknown error occurred during registration.")),
    );
  }
}


// =================================================================
// 1. TEACHER REGISTRATION FORM
// =================================================================
class TeacherRegistrationForm extends StatefulWidget {
  const TeacherRegistrationForm({super.key});
  @override
  _TeacherRegistrationFormState createState() => _TeacherRegistrationFormState();
}

class _TeacherRegistrationFormState extends State<TeacherRegistrationForm> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _schoolController = TextEditingController();
  String? _selectedDistrict;
  String? _selectedClass;
  bool _isLoading = false;

  void _handleRegistration() {
    if (_selectedDistrict == null || _schoolController.text.isEmpty || _selectedClass == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please fill all fields.")));
      return;
    }
    
    setState(() => _isLoading = true);

    final firestoreData = {
      'role': 'teacher',
      'district': _selectedDistrict,
      'schoolName': _schoolController.text.trim(),
      'classAssigned': extractClassNumber(_selectedClass!), // Store as '5', '6', etc.
    };

    _registerUser(
      context: context,
      email: _emailController.text,
      password: _passwordController.text,
      firestoreData: firestoreData,
    ).then((_) => setState(() => _isLoading = false));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundGrey,
      appBar: AppBar(
        backgroundColor: primaryPurple,
        title: const Text("Teacher Registration", style: TextStyle(color: textLight)),
        iconTheme: const IconThemeData(color: textLight),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(30),
        child: Column(
          children: [
            ThemedTextField(controller: _emailController, label: "Email", keyboardType: TextInputType.emailAddress),
            ThemedTextField(controller: _passwordController, label: "Password (Min 6 chars)", obscureText: true),
            ThemedDropdown(
              label: "District",
              value: _selectedDistrict,
              items: districts,
              onChanged: (val) => setState(() => _selectedDistrict = val),
            ),
            ThemedTextField(controller: _schoolController, label: "School Name (e.g., GHSS Kollam)"),
            ThemedDropdown(
              label: "Class Assigned (5-10)",
              value: _selectedClass,
              items: classes,
              onChanged: (val) => setState(() => _selectedClass = val),
            ),
            const SizedBox(height: 30),
            ThemedButton(text: "REGISTER AS TEACHER", onPressed: _handleRegistration, isLoading: _isLoading),
          ],
        ),
      ),
    );
  }
}


// =================================================================
// 2. PRINCIPAL REGISTRATION FORM
// =================================================================
class PrincipalRegistrationForm extends StatefulWidget {
  const PrincipalRegistrationForm({super.key});
  @override
  _PrincipalRegistrationFormState createState() => _PrincipalRegistrationFormState();
}

class _PrincipalRegistrationFormState extends State<PrincipalRegistrationForm> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _schoolController = TextEditingController();
  String? _selectedDistrict;
  final List<String> _classesManaged = []; 
  bool _isLoading = false;

  void _handleRegistration() {
    if (_selectedDistrict == null || _schoolController.text.isEmpty || _classesManaged.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please fill all fields and select classes.")));
      return;
    }
    
    setState(() => _isLoading = true);

    final firestoreData = {
      'role': 'principal',
      'district': _selectedDistrict,
      'schoolName': _schoolController.text.trim(),
      'classesManaged': _classesManaged, // Stores as list of strings ["5", "6", "7"]
    };

    _registerUser(
      context: context,
      email: _emailController.text,
      password: _passwordController.text,
      firestoreData: firestoreData,
    ).then((_) => setState(() => _isLoading = false));
  }
  
  // Custom checkbox group to select multiple classes (5-10)
  Widget _buildClassCheckboxes() {
    return Wrap(
      spacing: 10,
      children: classes.map((className) {
        final classNumber = extractClassNumber(className); 
        return ChoiceChip(
          label: Text(className),
          selected: _classesManaged.contains(classNumber),
          onSelected: (selected) {
            setState(() {
              if (selected) {
                _classesManaged.add(classNumber);
              } else {
                _classesManaged.remove(classNumber);
              }
            });
          },
          selectedColor: accentOrange,
          backgroundColor: Colors.white,
          labelStyle: TextStyle(
            color: _classesManaged.contains(classNumber) ? textLight : textDark,
            fontWeight: FontWeight.bold
          ),
        );
      }).toList(),
    );
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundGrey,
      appBar: AppBar(
        backgroundColor: primaryPurple,
        title: const Text("Principal Registration", style: TextStyle(color: textLight)),
        iconTheme: const IconThemeData(color: textLight),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ThemedTextField(controller: _emailController, label: "Email", keyboardType: TextInputType.emailAddress),
            ThemedTextField(controller: _passwordController, label: "Password (Min 6 chars)", obscureText: true),
            ThemedDropdown(
              label: "District",
              value: _selectedDistrict,
              items: districts,
              onChanged: (val) => setState(() => _selectedDistrict = val),
            ),
            ThemedTextField(controller: _schoolController, label: "School Name (e.g., GHSS Kollam)"),
            const Padding(
              padding: EdgeInsets.only(top: 16.0, bottom: 8.0),
              child: Text("Classes Managed (5-10):", style: TextStyle(fontSize: 16, color: primaryPurple, fontWeight: FontWeight.bold)),
            ),
            _buildClassCheckboxes(),
            const SizedBox(height: 30),
            ThemedButton(text: "REGISTER AS PRINCIPAL", onPressed: _handleRegistration, isLoading: _isLoading),
          ],
        ),
      ),
    );
  }
}


// =================================================================
// 3. RDD ADMIN REGISTRATION FORM
// =================================================================
class RDDRegistrationForm extends StatefulWidget {
  const RDDRegistrationForm({super.key});
  @override
  _RDDRegistrationFormState createState() => _RDDRegistrationFormState();
}

class _RDDRegistrationFormState extends State<RDDRegistrationForm> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  String? _selectedDistrict;
  bool _isLoading = false;

  void _handleRegistration() {
    if (_selectedDistrict == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please select a district.")));
      return;
    }
    
    setState(() => _isLoading = true);

    final firestoreData = {
      'role': 'rdd',
      'district': _selectedDistrict, 
    };

    _registerUser(
      context: context,
      email: _emailController.text,
      password: _passwordController.text,
      firestoreData: firestoreData,
    ).then((_) => setState(() => _isLoading = false));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundGrey,
      appBar: AppBar(
        backgroundColor: primaryPurple,
        title: const Text("RDD Admin Registration", style: TextStyle(color: textLight)),
        iconTheme: const IconThemeData(color: textLight),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(30),
        child: Column(
          children: [
            ThemedTextField(controller: _emailController, label: "Email", keyboardType: TextInputType.emailAddress),
            ThemedTextField(controller: _passwordController, label: "Password (Min 6 chars)", obscureText: true),
            ThemedDropdown(
              label: "District of Administration",
              value: _selectedDistrict,
              items: districts,
              onChanged: (val) => setState(() => _selectedDistrict = val),
            ),
            const SizedBox(height: 30),
            ThemedButton(text: "REGISTER AS RDD ADMIN", onPressed: _handleRegistration, isLoading: _isLoading),
          ],
        ),
      ),
    );
  }
}