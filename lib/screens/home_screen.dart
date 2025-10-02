import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../firebase_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _dataController = TextEditingController();
  final FirebaseService _firebaseService = FirebaseService();

  @override
  void dispose() {
    _dataController.dispose();
    super.dispose();
  }

  // Utility to show messages
  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // --- Data Entry (CREATE Test) ---
  void _uploadData() async {
    final data = _dataController.text.trim();

    if (data.isEmpty) {
      _showMessage('Please enter some data to upload.', isError: true);
      return;
    }



    try {
      await _firebaseService.addTestData(data);
      _dataController.clear(); // Clear input on success
      _showMessage('Data uploaded successfully!');
    } catch (e) {
      print('Upload Error: $e');
      _showMessage('Failed to upload data.', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Home: Data CRUD Test'),
        actions: [
          // Log out button to test Auth stream change
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await _firebaseService.signOut();
              // AuthWrapper in main.dart handles navigation back to AuthScreen
            },
            tooltip: 'Logout',
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          // 1. Data Entry Section
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    controller: _dataController,
                    decoration: const InputDecoration(
                      labelText: 'Enter Test Data',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton.icon(
                  onPressed: _uploadData,
                  icon: const Icon(Icons.send),
                  label: const Text('Add'),
                ),
              ],
            ),
          ),

          // 2. Data Retrieval Section (READ Test)
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              // Call the data fetching method from your service
              stream: _firebaseService.getTestData(),
              builder: (context, snapshot) {
                // Check for Connection Status
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                // Check for Errors
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }

                // Check for Data
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text('No test data entered yet.'));
                }

                // Display Data (List View)
                return ListView.builder(
                  itemCount: snapshot.data!.docs.length,
                  itemBuilder: (context, index) {
                    final DocumentSnapshot document = snapshot.data!.docs[index];
                    final dataMap = document.data()! as Map<String, dynamic>;
                    final String dataContent = dataMap['data'] ?? 'N/A';
                    
                    // Format timestamp if available
                    Timestamp? timestamp = dataMap['timestamp'];
                    String time = timestamp != null 
                        ? ' (${timestamp.toDate().toString().substring(11, 16)})' 
                        : '';
                    
                    return ListTile(
                      title: Text(dataContent),
                      subtitle: Text('ID: ${document.id}$time'),
                      // For a real app, you'd add update/delete buttons here
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}