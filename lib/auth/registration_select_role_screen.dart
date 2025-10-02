// lib/auth/registration_select_role_screen.dart
import 'package:flutter/material.dart';
import 'auth_helpers.dart';
import 'registration_forms.dart'; 

class RegistrationSelectRoleScreen extends StatelessWidget {
  const RegistrationSelectRoleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundGrey,
      appBar: AppBar(
        backgroundColor: primaryPurple,
        title: const Text("Select Your Role", style: TextStyle(color: textLight)),
        iconTheme: const IconThemeData(color: textLight),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildRoleOption(
              context,
              title: "Teacher Registration",
              form: const TeacherRegistrationForm(),
            ),
            _buildRoleOption(
              context,
              title: "Principal Registration",
              form: const PrincipalRegistrationForm(),
            ),
            _buildRoleOption(
              context,
              title: "RDD Admin Registration",
              form: const RDDRegistrationForm(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoleOption(BuildContext context, {
    required String title,
    required Widget form,
  }) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: ListTile(
        leading: const Icon(Icons.person, color: primaryPurple),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        trailing: const Icon(Icons.arrow_forward_ios),
        onTap: () {
          Navigator.of(context).push(MaterialPageRoute(builder: (context) => form));
        },
      ),
    );
  }
}