// lib/dashboards/rdd_dashboard.dart
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../auth/auth_helpers.dart';
import 'rdd_school_detail_screen.dart'; // Import the drill-down screen

// =================================================================
// 1. RDD DASHBOARD (District-wide overview)
// =================================================================
class RddDashboard extends StatelessWidget {
  const RddDashboard({super.key});

  Future<DocumentSnapshot> _getUserProfile() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return FirebaseFirestore.instance.collection('users').doc(uid).get();
  }

  // Stream to fetch ALL marks in the district (to calculate school averages)
  Stream<QuerySnapshot> _getAllMarksInDistrictStream(String district) {
    // This query relies on the 'district' field being written to the 'marks' collection
    return FirebaseFirestore.instance
        .collection('marks')
        .where('district', isEqualTo: district)
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot>(
      future: _getUserProfile(),
      builder: (context, userSnap) {
        if (userSnap.connectionState == ConnectionState.waiting)
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        if (!userSnap.hasData || !userSnap.data!.exists)
          return const Scaffold(
            body: Center(child: Text("RDD data not found.")),
          );

        final userData = userSnap.data!.data() as Map<String, dynamic>;
        final String district = userData['district'] ?? 'Kerala';

        return Scaffold(
          backgroundColor: backgroundGrey,
          appBar: AppBar(
            backgroundColor: primaryPurple,
            elevation: 0,
            title: Text(
              "RDD Dashboard: $district",
              style: const TextStyle(
                color: textLight,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.logout, color: textLight),
                onPressed: () => FirebaseAuth.instance.signOut(),
              ),
            ],
          ),
          // Stream that fetches all relevant marks data for aggregation
          body: StreamBuilder<QuerySnapshot>(
            stream: _getAllMarksInDistrictStream(district),
            builder: (context, marksSnapshot) {
              if (marksSnapshot.connectionState == ConnectionState.waiting)
                return const Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(primaryPurple),
                  ),
                );
              if (marksSnapshot.hasError)
                return Center(
                  child: Text("Error fetching marks: ${marksSnapshot.error}"),
                );

              final allMarks = marksSnapshot.data!.docs
                  .map((doc) => doc.data() as Map<String, dynamic>)
                  .toList();

              // 🚨 AGGREGATION LOGIC: Group marks by school and calculate average
              final Map<String, List<int>> schoolMarks = {};
              for (var entry in allMarks) {
                final school = entry['schoolName'] as String? ?? 'N/A School';
                final mark = entry['mark'] as int? ?? 0;
                schoolMarks.putIfAbsent(school, () => []).add(mark);
              }

              final List<Map<String, dynamic>> schoolAverages = schoolMarks
                  .entries
                  .map((entry) {
                    final total = entry.value.reduce((a, b) => a + b);
                    final avg =
                        total /
                        (entry.value.length == 0 ? 1 : entry.value.length);
                    return {
                      "school": entry.key,
                      "avg": double.parse(avg.toStringAsFixed(1)),
                    };
                  })
                  .toList();

              schoolAverages.sort(
                (a, b) => (a['avg'] as double).compareTo(b['avg'] as double),
              );

              return SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    // --- Bar Chart for School-wise Average ---
                    buildInfoCard(
                      title: "Avg Performance in $district",
                      icon: Icons.bar_chart,
                      color: primaryPurple,
                      content: _ThemedBarChart(schoolData: schoolAverages),
                    ),

                    // --- Quick Navigation (Drill Down) ---
                    const Padding(
                      padding: EdgeInsets.only(top: 8.0, bottom: 16.0),
                      child: Text(
                        "Drill Down: View All Schools",
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: primaryPurple,
                        ),
                      ),
                    ),
                    // 🚨 Pass all data needed for drill-down and tile rendering
                    ...schoolAverages.map(
                      (data) => _SchoolTileRDD(
                        schoolName: data['school'],
                        avgMark: data['avg'],
                        district: district,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}

// =================================================================
// 2. RDD BAR CHART (Uses fl_chart) - UNCHANGED
// =================================================================
class _ThemedBarChart extends StatelessWidget {
  final List<Map<String, dynamic>> schoolData;

  const _ThemedBarChart({required this.schoolData});

  @override
  Widget build(BuildContext context) {
    if (schoolData.isEmpty)
      return const Center(child: Text("No school data available."));

    // Define the colors locally for the widget if they are not defined globally
    const Color primaryPurple = Color(0xFF6A1B9A);
    const Color accentOrange = Color(0xFFFF9800);
    const Color backgroundGrey = Color(0xFFF0F0F0);
    const Color textDark = Color(0xFF212121);

    return AspectRatio(
      aspectRatio: 1.5,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: 100,
          barTouchData: BarTouchData(enabled: false), // Use const here
          // 🚨 FIX: Implement titlesData to show school names
          titlesData: FlTitlesData(
            show: true,
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index < 0 || index >= schoolData.length)
                    return const SizedBox.shrink();

                  // Access the school name using the index
                  String fullName = schoolData[index]["school"].toString();
                  // Display only the last word (e.g., 'Malappuram' from 'GHSS Malappuram')
                  String name = fullName.split(' ').last;

                  return SideTitleWidget(
                    axisSide: meta.axisSide,
                    angle: 0.0,
                    child: Text(
                      name,
                      style: const TextStyle(
                        color: textDark,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  );
                },
                reservedSize: 40,
              ),
            ),
            // Left (Y-axis) titles to show percentage/marks
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 35,
                getTitlesWidget: (value, meta) {
                  // Show labels every 25 units (0%, 25%, 50%, 75%, 100%)
                  if (value % 25 != 0 || value == 0)
                    return const SizedBox.shrink();
                  return Text(
                    '${value.toInt()}%',
                    style: const TextStyle(color: textDark, fontSize: 10),
                  );
                },
              ),
            ),
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
          ),

          // Chart aesthetics
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(
            show: true,
            border: Border.all(color: backgroundGrey, width: 1),
          ),

          // Bar data generation
          barGroups: schoolData.asMap().entries.map((e) {
            final int x = e.key;
            final double y = e.value["avg"] as double;
            return BarChartGroupData(
              x: x,
              barRods: [
                BarChartRodData(
                  toY: y,
                  color: y > 80 ? accentOrange : primaryPurple,
                  width: 18,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(6),
                    topRight: Radius.circular(6),
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }
}

// =================================================================
// 3. RDD SCHOOL TILE (For Drill Down) - CORRECTED
// =================================================================
class _SchoolTileRDD extends StatelessWidget {
  final String schoolName;
  // 🚨 New field: Required to show average
  final double avgMark;
  // 🚨 New field: Required for navigation to RddSchoolDetailScreen
  final String district;

  const _SchoolTileRDD({
    required this.schoolName,
    required this.avgMark,
    required this.district,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        // 🚨 FIX: Navigate to the RddSchoolDetailScreen with necessary parameters
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => RddSchoolDetailScreen(
              schoolName: schoolName,
              district: district,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12.0),
        padding: const EdgeInsets.all(16.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(color: primaryPurple.withOpacity(0.1), blurRadius: 5),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: lightPurple.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.school, color: lightPurple, size: 30),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                schoolName,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: textDark,
                ),
              ),
            ),
            // Display the average mark
            Text(
              '${avgMark.toStringAsFixed(1)}%',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: avgMark > 75 ? accentOrange : primaryPurple,
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: primaryPurple, size: 18),
          ],
        ),
      ),
    );
  }
}
