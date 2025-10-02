// lib/auth/auth_helpers.dart
import 'package:flutter/material.dart';

// --- Theme Colors (Defined in your dashboards) ---
const Color primaryPurple = Color(0xFF6A1B9A);
const Color accentOrange = Color(0xFFFF9800);
const Color lightPurple = Color(0xFF9C27B0);
const Color backgroundGrey = Color(0xFFF0F0F0);
const Color textDark = Color(0xFF212121);
const Color textLight = Colors.white;

// Custom Themed Button
Widget ThemedButton({
  required String text,
  required VoidCallback onPressed,
  bool isLoading = false,
}) {
  return ElevatedButton(
    onPressed: isLoading ? null : onPressed,
    style: ElevatedButton.styleFrom(
      backgroundColor: primaryPurple,
      foregroundColor: textLight,
      padding: const EdgeInsets.symmetric(vertical: 15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      minimumSize: const Size(double.infinity, 50),
    ),
    child: isLoading
        ? const SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(color: textLight, strokeWidth: 2),
          )
        : Text(
            text,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
  );
}

// Custom Themed Text Field
Widget ThemedTextField({
  required TextEditingController controller,
  required String label,
  bool obscureText = false,
  TextInputType keyboardType = TextInputType.text,
}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 8.0),
    child: TextField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      style: const TextStyle(color: textDark),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: primaryPurple),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: backgroundGrey),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: primaryPurple, width: 2),
        ),
      ),
    ),
  );
}

// Custom Themed Dropdown
Widget ThemedDropdown({
  required String label,
  required String? value,
  required List<String> items,
  required ValueChanged<String?> onChanged,
}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 8.0),
    child: DropdownButtonFormField<String>(
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: primaryPurple),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: backgroundGrey),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: primaryPurple, width: 2),
        ),
      ),
      value: value,
      items: items.map((String item) {
        return DropdownMenuItem<String>(
          value: item,
          child: Text(item, style: const TextStyle(color: textDark)),
        );
      }).toList(),
      onChanged: onChanged,
    ),
  );
}

// Reusable Card Builder (Used in dashboards)
Widget buildInfoCard({
  required String title,
  required Widget content,
  required IconData icon,
  required Color color,
}) {
  return Container(
    margin: const EdgeInsets.only(bottom: 16.0),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.05),
          spreadRadius: 1,
          blurRadius: 5,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  color: color,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1, thickness: 1, color: backgroundGrey),
        Padding(padding: const EdgeInsets.all(16.0), child: content),
      ],
    ),
  );
}

// Data Mockup for Dropdowns
const List<String> districts = [
  'Kollam',
  'Thiruvananthapuram',
  'Kochi',
  'Kozhikode',
  'Malappuram',
  'Thrissur',
  'Palakkad',
  'Alappuzha',
  'Idukki',
  'Wayanad',
  'Kannur',
  'Kasargod',
  'Ernakulam',
  'Pathanamthitta',
  'Kottayam',
];
const List<String> classes = [
  'Class 5',
  'Class 6',
  'Class 7',
  'Class 8',
  'Class 9',
  'Class 10',
];

// Helper to extract class number (e.g., "Class 5" -> "5")
String extractClassNumber(String className) => className.split(' ').last;
