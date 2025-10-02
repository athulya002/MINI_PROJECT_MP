// lib/dashboards/rdd_school_detail_screen.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../auth/auth_helpers.dart';
import 'principal_dashboard.dart'; // Reuse Principal's Student List Screen


class RddSchoolDetailScreen extends StatelessWidget {
  final String schoolName;
  final String district;

  const RddSchoolDetailScreen({
    super.key,
    required this.schoolName,
    required this.district,
  });

  // Query to find the Principal of this school to determine managed classes
  Future<DocumentSnapshot> _getPrincipalProfile() async {
    return FirebaseFirestore.instance
        .collection('users')
        .where('role', isEqualTo: 'principal')
        .where('schoolName', isEqualTo: schoolName)
        .where('district', isEqualTo: district)
        .limit(1)
        .get()
        .then((snapshot) => snapshot.docs.isNotEmpty ? snapshot.docs.first : throw Exception("Principal not found for $schoolName"));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundGrey,
      appBar: AppBar(
        backgroundColor: primaryPurple,
        iconTheme: const IconThemeData(color: textLight),
        title: Text("$schoolName Classes", style: const TextStyle(color: textLight, fontWeight: FontWeight.bold)),
      ),
      body: FutureBuilder<DocumentSnapshot>(
        future: _getPrincipalProfile(),
        builder: (context, principalSnap) {
          if (principalSnap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (principalSnap.hasError || !principalSnap.data!.exists) {
            return Center(child: Text("Error: ${principalSnap.hasError ? principalSnap.error.toString() : 'School setup incomplete.'}"));
          }

          final classesManaged = List<String>.from(principalSnap.data!['classesManaged'] ?? []);

          if (classesManaged.isEmpty) {
            return const Center(child: Text("No classes are managed by the Principal of this school."));
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(bottom: 16.0),
                  child: Text("Classes Managed (5-10)", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: primaryPurple)),
                ),
                ...classesManaged.map((classNumber) {
                  return _ClassTileRddDrill(
                    schoolName: schoolName,
                    district: district,
                    classNumber: classNumber,
                  );
                }).toList(),
              ],
            ),
          );
        },
      ),
    );
  }
}

// Reusable Tile for RDD Drill-down Class List
class _ClassTileRddDrill extends StatelessWidget {
  final String schoolName;
  final String district;
  final String classNumber;

  const _ClassTileRddDrill({required this.schoolName, required this.district, required this.classNumber});

  @override
  Widget build(BuildContext context) {
    final className = 'Class $classNumber';
    return InkWell(
      onTap: () {
        // RDD drills down to the student list screen (reusing Principal's screen)
        Navigator.of(context).push(MaterialPageRoute(
          builder: (context) => PrincipalStudentListScreen(schoolName: schoolName, className: classNumber, district: district),
        ));
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12.0),
        padding: const EdgeInsets.all(16.0),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), boxShadow: [BoxShadow(color: primaryPurple.withOpacity(0.1), blurRadius: 5)]),
        child: Row(
          children: [
            Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: lightPurple.withOpacity(0.15), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.class_, color: lightPurple, size: 30)),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                className,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textDark),
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: primaryPurple, size: 18),
          ],
        ),
      ),
    );
  }
}