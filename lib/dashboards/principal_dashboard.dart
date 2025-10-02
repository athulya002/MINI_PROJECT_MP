// lib/dashboards/principal_dashboard.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import '../auth/auth_helpers.dart';
import 'teacher_dashboard.dart'; // Import the mark entry screen

// =================================================================
// 1. PRINCIPAL DASHBOARD (Class List)
// =================================================================
class PrincipalDashboard extends StatelessWidget {
  const PrincipalDashboard({super.key});

  Future<DocumentSnapshot> _getUserProfile() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return FirebaseFirestore.instance.collection('users').doc(uid).get();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot>(
      future: _getUserProfile(),
      builder: (context, userSnap) {
        if (userSnap.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (!userSnap.hasData || !userSnap.data!.exists) {
          FirebaseAuth.instance.signOut();
          return const Scaffold(body: Center(child: Text("Principal data not found.")));
        }

        final userData = userSnap.data!.data() as Map<String, dynamic>;
        final String schoolName = userData['schoolName'] ?? 'Unknown School';
        final String district = userData['district'] ?? 'Unknown District';
        final List<String> classesManaged = List<String>.from(userData['classesManaged'] ?? []);

        return Scaffold(
          backgroundColor: backgroundGrey,
          appBar: AppBar(
            backgroundColor: primaryPurple,
            title: Text(
              "Principal: $schoolName",
              style: const TextStyle(color: textLight, fontWeight: FontWeight.bold, fontSize: 16),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.logout, color: textLight),
                onPressed: () => FirebaseAuth.instance.signOut(),
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(bottom: 16.0),
                  child: Text("Managed Classes (5-10)", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: primaryPurple)),
                ),
                // Loop through the classes managed by this principal
                ...classesManaged.map((classNumber) {
                  return _ClassTilePrincipal(schoolName: schoolName, district: district, classNumber: classNumber);
                }).toList(),
              ],
            ),
          ),
        );
      },
    );
  }
}

// Custom widget for Class tile (Principal View)
class _ClassTilePrincipal extends StatelessWidget {
  final String schoolName;
  final String district;
  final String classNumber;

  const _ClassTilePrincipal({required this.schoolName, required this.district, required this.classNumber});

  @override
  Widget build(BuildContext context) {
    final className = 'Class $classNumber';
    return Container( 
      margin: const EdgeInsets.only(bottom: 12.0),
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), boxShadow: [BoxShadow(color: primaryPurple.withOpacity(0.1), blurRadius: 5)]),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Left side: Class Name (Tap to view students)
          Expanded(
            child: InkWell(
              onTap: () {
                Navigator.of(context).push(MaterialPageRoute(
                  builder: (context) => PrincipalStudentListScreen(schoolName: schoolName, className: classNumber, district: district),
                ));
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(className, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textDark)),
                  const SizedBox(height: 4),
                  const Text("View Students", style: TextStyle(fontSize: 14, color: Colors.grey)),
                ],
              ),
            ),
          ),
          
          // Right Side: Class Report Button
          IconButton(
            icon: const Icon(Icons.auto_graph, color: accentOrange),
            tooltip: 'View Class Report',
            onPressed: () {
              Navigator.of(context).push(MaterialPageRoute(
                builder: (context) => ClassReportGraphScreen(
                  schoolName: schoolName,
                  className: classNumber,
                  district: district,
                ),
              ));
            },
          ),
          const Icon(Icons.arrow_forward_ios, color: primaryPurple, size: 18),
        ],
      ),
    );
  }
}

// =================================================================
// 2. PRINCIPAL STUDENT LIST SCREEN
// =================================================================
class PrincipalStudentListScreen extends StatelessWidget {
  final String schoolName;
  final String className;
  final String district;

  const PrincipalStudentListScreen({required this.schoolName, required this.className, required this.district});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundGrey,
      appBar: AppBar(
        backgroundColor: primaryPurple,
        title: Text("Students: Class $className", style: const TextStyle(color: textLight, fontWeight: FontWeight.bold)),
        iconTheme: const IconThemeData(color: textLight),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('students')
            .where('schoolName', isEqualTo: schoolName)
            .where('className', isEqualTo: className)
            .orderBy('name', descending: false)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const Center(child: Text("No students found in this class."));

          return ListView.builder(
            padding: const EdgeInsets.all(16.0),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              final studentDoc = snapshot.data!.docs[index];
              final studentData = studentDoc.data() as Map<String, dynamic>;
              studentData['studentId'] = studentDoc.id;
              
              // Inject missing context data for the report card navigation
              studentData['schoolName'] = schoolName;
              studentData['district'] = district;
              studentData['className'] = className;
              
              return _PrincipalStudentTile(studentData: studentData);
            },
          );
        },
      ),
    );
  }
}

// Custom widget for Student tile (Principal View)
class _PrincipalStudentTile extends StatelessWidget {
  final Map<String, dynamic> studentData;

  const _PrincipalStudentTile({required this.studentData});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        // Navigate to the Read-Only Report View
        Navigator.of(context).push(MaterialPageRoute(
          builder: (context) => StudentMarkEntryScreen(
            studentData: studentData,
            initialTabIndex: 1, // Start on the View Report Card tab
          ), 
        ));
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 8.0),
        padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 16.0),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 3)]),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(studentData['name'] ?? 'N/A', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  Text("Roll No: ${studentData['rollNo'] ?? 'N/A'}", style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
            const Icon(Icons.analytics, color: accentOrange),
          ],
        ),
      ),
    );
  }
}

// =================================================================
// 3. CLASS REPORT GRAPH SCREEN (New Feature)
// =================================================================
class ClassReportGraphScreen extends StatelessWidget {
  final String schoolName;
  final String className;
  final String district;

  const ClassReportGraphScreen({
    super.key,
    required this.schoolName,
    required this.className,
    required this.district,
  });

  // Stream to get all mark entries for this class
  Stream<QuerySnapshot> _getClassMarksStream() {
    return FirebaseFirestore.instance
        .collection('marks')
        .where('schoolName', isEqualTo: schoolName)
        .where('className', isEqualTo: className)
        .snapshots();
  }

  @override
  Widget build(BuildContext buildContext) {
    return Scaffold(
      backgroundColor: backgroundGrey,
      appBar: AppBar(
        backgroundColor: primaryPurple,
        iconTheme: const IconThemeData(color: textLight),
        title: Text("Report: Class $className ($schoolName)", style: const TextStyle(color: textLight, fontWeight: FontWeight.bold)),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _getClassMarksStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const Center(child: Text("No marks data available for this class yet."));

          // Process data for graph visualization
          final rawMarks = snapshot.data!.docs.map((doc) => doc.data() as Map<String, dynamic>).toList();
          final Map<String, List<int>> subjectMarks = {}; // Subject: [mark1, mark2, ...]

          for (var entry in rawMarks) {
            final subject = entry['subject'] as String;
            final mark = entry['mark'] as int;
            subjectMarks.putIfAbsent(subject, () => []).add(mark);
          }
          
          // Calculate average for each subject
          final Map<String, double> subjectAverages = {};
          subjectMarks.forEach((subject, marksList) {
            final avg = marksList.reduce((a, b) => a + b) / marksList.length;
            subjectAverages[subject] = double.parse(avg.toStringAsFixed(1));
          });

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                buildInfoCard(
                  title: "Class Average Performance by Subject",
                  icon: Icons.analytics,
                  color: primaryPurple,
                  content: _SubjectAverageBarChart(subjectAverages: subjectAverages),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// Widget to render the Bar Chart for Principal's Class Report
class _SubjectAverageBarChart extends StatelessWidget {
  final Map<String, double> subjectAverages;

  const _SubjectAverageBarChart({required this.subjectAverages});

  @override
  Widget build(BuildContext context) {
    final List<String> subjects = subjectAverages.keys.toList();
    
    return AspectRatio(
      aspectRatio: 1.5,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: 100,
          barTouchData: BarTouchData(enabled: false),
          titlesData: FlTitlesData(
            show: true,
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  final subjectName = subjects[value.toInt()];
                  return SideTitleWidget(
                    axisSide: meta.axisSide,
                    child: Text(
                      subjectName,
                      style: const TextStyle(color: textDark, fontSize: 10),
                      textAlign: TextAlign.center,
                    ),
                  );
                },
                reservedSize: 40,
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 35,
                getTitlesWidget: (value, meta) {
                  if (value % 25 != 0 || value == 0) return Container();
                  return Text('${value.toInt()}%', style: const TextStyle(color: textDark, fontSize: 10));
                },
              ),
            ),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: true, border: Border.all(color: backgroundGrey, width: 1)),
          barGroups: subjects.asMap().entries.map((e) {
            final int x = e.key;
            final double y = subjectAverages[e.value] ?? 0.0;
            return BarChartGroupData(
              x: x,
              barRods: [
                BarChartRodData(
                  toY: y,
                  color: y > 75 ? accentOrange : lightPurple,
                  width: 16,
                  borderRadius: const BorderRadius.only(topLeft: Radius.circular(4), topRight: Radius.circular(4)),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }
}