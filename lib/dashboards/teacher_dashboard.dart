// lib/dashboards/teacher_dashboard.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../auth/auth_helpers.dart';
import 'package:collection/collection.dart'; // Used for firstWhereOrNull

// =================================================================
// 1. TEACHER DASHBOARD (Lists students and hosts Mark Entry)
// =================================================================
class TeacherDashboard extends StatefulWidget {
  const TeacherDashboard({super.key});

  @override
  State<TeacherDashboard> createState() => _TeacherDashboardState();
}

class _TeacherDashboardState extends State<TeacherDashboard> {
  // Get current user data
  Future<DocumentSnapshot> _getUserProfile() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return FirebaseFirestore.instance.collection('users').doc(uid).get();
  }

  void _showAddStudentSheet(String schoolName, String className) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: _AddStudentForm(schoolName: schoolName, className: className),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot>(
      future: _getUserProfile(),
      builder: (context, userSnap) {
        if (userSnap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (!userSnap.hasData || !userSnap.data!.exists) {
          FirebaseAuth.instance.signOut();
          return const Scaffold(
            body: Center(child: Text("Profile data missing. Logging out...")),
          );
        }

        final userData = userSnap.data!.data() as Map<String, dynamic>;
        final String schoolName = userData['schoolName'] ?? 'Unknown School';
        final String className = userData['classAssigned'] ?? 'Unknown Class';
        final String district = userData['district'] ?? 'Unknown District';

        return Scaffold(
          backgroundColor: backgroundGrey,
          appBar: AppBar(
            backgroundColor: primaryPurple,
            title: Text(
              "Teacher: Class $className ($schoolName)",
              style: const TextStyle(
                color: textLight,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.logout, color: textLight),
                onPressed: () => FirebaseAuth.instance.signOut(),
              ),
            ],
          ),
          body: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('students')
                .where('schoolName', isEqualTo: schoolName)
                .where('className', isEqualTo: className)
                .orderBy('rollNo')
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting)
                return const Center(child: CircularProgressIndicator());
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty)
                return const Center(
                  child: Text(
                    "No students added yet. Use the '+' button below.",
                  ),
                );

              return ListView.builder(
                padding: const EdgeInsets.all(16.0),
                itemCount: snapshot.data!.docs.length,
                itemBuilder: (context, index) {
                  final studentDoc = snapshot.data!.docs[index];
                  final studentData = studentDoc.data() as Map<String, dynamic>;
                  studentData['studentId'] = studentDoc.id;
                  studentData['district'] = district;
                  studentData['schoolName'] = schoolName;
                  studentData['className'] = className;

                  return _StudentTileDashboard(studentData: studentData);
                },
              );
            },
          ),
          // Floating Action Button to add new students
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showAddStudentSheet(schoolName, className),
            label: const Text("Add Student"),
            icon: const Icon(Icons.person_add),
            backgroundColor: accentOrange,
            foregroundColor: textLight,
          ),
        );
      },
    );
  }
}

// =================================================================
// 2. ADD STUDENT FORM (Simplified)
// =================================================================
// lib/dashboards/teacher_dashboard.dart (Only the corrected class is shown)

// Note: Requires the external definitions for primaryPurple, ThemedTextField, ThemedButton
// and the final index in Firestore: students where schoolName, className, rollNo are indexed.

class _AddStudentForm extends StatefulWidget {
  final String schoolName;
  final String className;

  const _AddStudentForm({required this.schoolName, required this.className});

  @override
  __AddStudentFormState createState() => __AddStudentFormState();
}

class __AddStudentFormState extends State<_AddStudentForm> {
  final _name = TextEditingController();
  final _roll = TextEditingController();
  bool _loading = false;

  Future<void> _addStudent() async {
    final name = _name.text.trim();
    final roll = _roll.text.trim();

    if (name.isEmpty || roll.isEmpty) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Name and Roll Number required.")),
        );
      return;
    }
    setState(() => _loading = true);

    try {
      // 1. CHECK FOR DUPLICATE ROLL NUMBER
      // Query the students collection for the same school and class with the same roll number
      final existingStudent = await FirebaseFirestore.instance
          .collection('students')
          .where('schoolName', isEqualTo: widget.schoolName)
          .where('className', isEqualTo: widget.className)
          .where('rollNo', isEqualTo: roll)
          .limit(1)
          .get();

      if (existingStudent.docs.isNotEmpty) {
        // If a document is found, throw an error
        throw Exception(
          "Roll number $roll already exists in Class ${widget.className}.",
        );
      }

      // 2. ADD NEW STUDENT (Only if unique)
      await FirebaseFirestore.instance.collection('students').add({
        'schoolName': widget.schoolName,
        'className': widget.className,
        'name': name,
        'rollNo': roll,
        'createdAt': FieldValue.serverTimestamp(),
      });

      _name.clear();
      _roll.clear();
      if (mounted) {
        Navigator.pop(context); // Close the sheet
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Student added successfully!")),
        );
      }
    } on Exception catch (e) {
      // Display a clean error message for the user (handles the thrown Exception)
      String errorMessage = e.toString().contains("Roll number")
          ? e.toString().split(":").last.trim()
          : "Error adding student.";

      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(errorMessage)));
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("An unknown error occurred.")),
        );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Add New Student",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: primaryPurple,
            ),
          ),
          ThemedTextField(controller: _name, label: "Student Name"),
          ThemedTextField(controller: _roll, label: "Roll Number"),
          const SizedBox(height: 20),
          ThemedButton(
            text: "ADD STUDENT",
            onPressed: _loading ? () {} : _addStudent,
            isLoading: _loading,
          ),
        ],
      ),
    );
  }
}

// =================================================================
// 3. STUDENT TILE (Navigation to Mark Entry)
// =================================================================
class _StudentTileDashboard extends StatelessWidget {
  final Map<String, dynamic> studentData;

  const _StudentTileDashboard({required this.studentData});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: const Icon(Icons.person_3, color: accentOrange),
        title: Text(
          studentData['name'] ?? 'N/A',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text('Roll No: ${studentData['rollNo']}'),
        trailing: IconButton(
          icon: const Icon(Icons.edit_note, color: primaryPurple),
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) =>
                    StudentMarkEntryScreen(studentData: studentData),
              ),
            );
          },
        ),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) =>
                  StudentMarkEntryScreen(studentData: studentData),
            ),
          );
        },
      ),
    );
  }
}

// =================================================================
// 4. STUDENT MARK ENTRY/REPORT SCREEN (Hardcoded Subjects)
// =================================================================
class StudentMarkEntryScreen extends StatelessWidget {
  final Map<String, dynamic> studentData;
  // Default to 0 (Entry tab) for the Teacher, 1 for Principal (View Only)
  final int initialTabIndex;

  const StudentMarkEntryScreen({
    super.key,
    required this.studentData,
    this.initialTabIndex = 0,
  });

  @override
  Widget build(BuildContext context) {
    // Extract necessary data from the map
    final String studentId = studentData['studentId'] ?? '';
    final String studentName = studentData['name'] ?? 'Student';
    final String schoolName = studentData['schoolName'] ?? '';
    final String district = studentData['district'] ?? '';
    final String className = studentData['className'] ?? '';

    return DefaultTabController(
      length: 2,
      initialIndex: initialTabIndex,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: primaryPurple,
          iconTheme: const IconThemeData(color: textLight),
          title: Text(
            "Mark Entry: $studentName",
            style: const TextStyle(
              color: textLight,
              fontWeight: FontWeight.bold,
            ),
          ),
          bottom: const TabBar(
            tabs: [
              Tab(text: "Enter/Update Marks"),
              Tab(text: "View Report Card"),
            ],
            labelColor: accentOrange,
            unselectedLabelColor: textLight,
            indicatorColor: accentOrange,
          ),
        ),
        body: TabBarView(
          children: [
            _MarkEntryForm(
              studentId: studentId,
              schoolName: schoolName,
              district: district,
              className: className,
            ),
            _StudentReportView(studentId: studentId, studentName: studentName),
          ],
        ),
      ),
    );
  }
}

class _MarkEntryForm extends StatefulWidget {
  final String studentId;
  final String schoolName;
  final String district;
  final String className;

  const _MarkEntryForm({
    required this.studentId,
    required this.schoolName,
    required this.district,
    required this.className,
  });

  @override
  _MarkEntryFormState createState() => _MarkEntryFormState();
}

class _MarkEntryFormState extends State<_MarkEntryForm> {
  final Map<String, TextEditingController> _markControllers = {};
  final TextEditingController _notesController = TextEditingController();
  bool _isLoading = false;
  // 🚨 FIXED SUBJECTS: Use fixed list as requested
  final List<String> _fixedSubjects = [
    'English',
    'Maths',
    'Hindi',
    'Malayalam',
    'General Studies',
  ];

  @override
  void initState() {
    super.initState();
    _loadExistingMarks();
  }

  // Load existing marks and initialize controllers
  Future<void> _loadExistingMarks() async {
    final marksSnapshot = await FirebaseFirestore.instance
        .collection('marks')
        .where('studentId', isEqualTo: widget.studentId)
        .get();

    for (var subject in _fixedSubjects) {
      final existingMark = IterableExtension(
        marksSnapshot.docs,
      ).firstWhereOrNull((doc) => doc['subject'] == subject);

      _markControllers[subject] = TextEditingController(
        text: existingMark?['mark']?.toString() ?? '',
      );

      if (existingMark != null) {
        _notesController.text = existingMark['teacherNotes'] ?? '';
      }
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    if (mounted) {
      _markControllers.values.forEach((controller) => controller.dispose());
      _notesController.dispose();
    }
    super.dispose();
  }

  Future<void> _saveMarks() async {
    if (!mounted) return;

    setState(() => _isLoading = true);
    final batch = FirebaseFirestore.instance.batch();

    for (var subject in _fixedSubjects) {
      final markValue = int.tryParse(_markControllers[subject]!.text);
      if (markValue == null || markValue < 0 || markValue > 100) {
        if (mounted) setState(() => _isLoading = false);
        if (mounted)
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Invalid mark for $subject."),
              backgroundColor: Colors.red,
            ),
          );
        return;
      }

      final markDocRef = FirebaseFirestore.instance
          .collection('marks')
          .doc('${widget.studentId}_$subject');

      batch.set(markDocRef, {
        'studentId': widget.studentId,
        'subject': subject,
        'mark': markValue,
        'teacherNotes': _notesController.text.trim(),
        'updatedBy': FirebaseAuth.instance.currentUser!.email,
        'timestamp': FieldValue.serverTimestamp(),
        'schoolName': widget.schoolName,
        'className': widget.className,
        'district': widget.district,
      }, SetOptions(merge: true));
    }

    try {
      await batch.commit();
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Marks and notes synchronized!"),
            backgroundColor: Colors.green,
          ),
        );
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Sync failed: $e"),
            backgroundColor: Colors.red,
          ),
        );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Editable Mark Rows
          buildInfoCard(
            title: "Update Subject Marks (Max 100)",
            icon: Icons.edit_note,
            color: accentOrange,
            content: Column(
              children: _fixedSubjects
                  .map(
                    (subject) => _EditableMarkRow(
                      subject: subject,
                      controller: _markControllers[subject]!,
                    ),
                  )
                  .toList(),
            ),
          ),

          buildInfoCard(
            title: "Teacher Remarks/Updates",
            icon: Icons.comment,
            color: lightPurple,
            content: TextField(
              controller: _notesController,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: "Enter comprehensive notes...",
                border: OutlineInputBorder(),
              ),
            ),
          ),

          const SizedBox(height: 20),
          // Save Button
          ThemedButton(
            text: "SAVE AND SYNCHRONIZE DATA",
            onPressed: _isLoading ? () {} : _saveMarks,
            isLoading: _isLoading,
          ),
        ],
      ),
    );
  }
}

class _EditableMarkRow extends StatelessWidget {
  final String subject;
  final TextEditingController controller;

  const _EditableMarkRow({required this.subject, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            flex: 3,
            child: Text(
              subject,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            flex: 2,
            child: TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              decoration: const InputDecoration(
                hintText: "Mark",
                contentPadding: EdgeInsets.all(8),
                border: OutlineInputBorder(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StudentReportView extends StatelessWidget {
  final String studentId;
  final String studentName;

  const _StudentReportView({
    required this.studentId,
    required this.studentName,
  });

  @override
  Widget build(BuildContext context) {
    // Stream to fetch ALL marks for this student
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('marks')
          .where('studentId', isEqualTo: studentId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Text("No marks entered for this student yet."),
          );
        }

        final marksData = snapshot.data!.docs
            .map((doc) => doc.data() as Map<String, dynamic>)
            .toList();
        final Map<String, int> marks = {};
        String teacherNotes = '';

        double totalMark = 0;
        for (var markEntry in marksData) {
          final mark = markEntry['mark'] as int;
          marks[markEntry['subject']] = mark;
          totalMark += mark;
          teacherNotes = markEntry['teacherNotes'] ?? '';
        }
        final double averageMark =
            totalMark /
            (marks.length == 0 ? 1 : marks.length); // Avoid division by zero

        // Final UI construction
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Summary Header
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: primaryPurple,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      studentName,
                      style: const TextStyle(
                        color: textLight,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: accentOrange,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        "${averageMark.toStringAsFixed(1)}%",
                        style: const TextStyle(
                          color: textLight,
                          fontWeight: FontWeight.w900,
                          fontSize: 18,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Subject-wise Marks Card (Report Card)
              buildInfoCard(
                title: "Subject-wise Performance",
                icon: Icons.list_alt,
                color: accentOrange,
                content: Column(
                  children: marks.entries
                      .map(
                        (entry) => _SubjectMarkRow(
                          subject: entry.key,
                          mark: entry.value,
                        ),
                      )
                      .toList(),
                ),
              ),

              // Teacher Remarks Card
              buildInfoCard(
                title: "Latest Teacher Remarks",
                icon: Icons.comment,
                color: lightPurple,
                content: Text(
                  teacherNotes,
                  style: const TextStyle(fontSize: 16, height: 1.4),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SubjectMarkRow extends StatelessWidget {
  final String subject;
  final int mark;

  const _SubjectMarkRow({required this.subject, required this.mark});

  @override
  Widget build(BuildContext context) {
    Color getMarkColor(int mark) {
      if (mark >= 90) return Colors.green.shade600;
      if (mark >= 70) return accentOrange;
      return Colors.red.shade600;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            subject,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: getMarkColor(mark).withOpacity(0.1),
              borderRadius: BorderRadius.circular(5),
            ),
            child: Text(
              '$mark%',
              style: TextStyle(
                color: getMarkColor(mark),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Required to fix the missing extension method issue
extension IterableExtension<E> on Iterable<E> {
  E? firstWhereOrNull(bool Function(E element) test) {
    for (E element in this) {
      if (test(element)) return element;
    }
    return null;
  }
}
