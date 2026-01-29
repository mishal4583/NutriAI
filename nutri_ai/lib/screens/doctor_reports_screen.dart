import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'doctor_dashboard.dart';
import 'doctor_patients_screen.dart';
import 'doctor_profile_screen.dart';

class DoctorReportsScreen extends StatefulWidget {
  const DoctorReportsScreen({super.key});

  @override
  State<DoctorReportsScreen> createState() => _DoctorReportsScreenState();
}

class _DoctorReportsScreenState extends State<DoctorReportsScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  int _navIndex = 2;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        title: const Text("Patient Lab Reports"),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0.5,
        centerTitle: true,
      ),

      body: StreamBuilder<QuerySnapshot>(
        stream: _db
            .collection("reports")
            .orderBy("uploadedAt", descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text("Firestore Error: ${snapshot.error}"));
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("No reports available"));
          }

          final reports = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: reports.length,
            itemBuilder: (context, index) {
              final doc = reports[index];
              final data = doc.data() as Map<String, dynamic>;

              final extracted = data['extracted_values'] ?? {};
              final prediction = data['prediction'] ?? {};

              final bmi = extracted['bmi']?.toString() ?? '--';
              final glucose = extracted['fasting_glucose']?.toString() ?? '--';
              final cholesterol =
                  extracted['total_cholesterol']?.toString() ?? '--';

              final status = data['status'] ?? 'pending';

              final uploadedAt =
                  (data['uploadedAt'] as Timestamp?)
                      ?.toDate()
                      .toString()
                      .split('.')
                      .first ??
                  'Unknown';

              final diabetes = prediction['diabetes'] ?? '-';
              final hypertension = prediction['hypertension'] ?? '-';

              return Card(
                elevation: 3,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "🧪 Lab Report",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text("Uploaded: $uploadedAt"),
                      const Divider(),

                      Text("BMI: $bmi"),
                      Text("Glucose: $glucose"),
                      Text("Cholesterol: $cholesterol"),

                      const SizedBox(height: 6),

                      Text(
                        "Prediction:",
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text("Diabetes: $diabetes"),
                      Text("Hypertension: $hypertension"),

                      const SizedBox(height: 6),

                      Chip(
                        label: Text(status.toUpperCase()),
                        backgroundColor: status == "completed"
                            ? Colors.green[100]
                            : Colors.orange[100],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _navIndex,
        onTap: (i) {
          setState(() => _navIndex = i);

          if (i == 0) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const DoctorDashboard()),
            );
          }
          if (i == 1) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const DoctorPatientsScreen()),
            );
          }
          if (i == 3) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const DoctorProfileScreen()),
            );
          }
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: "Home"),
          BottomNavigationBarItem(icon: Icon(Icons.people), label: "Patients"),
          BottomNavigationBarItem(
            icon: Icon(Icons.file_copy),
            label: "Reports",
          ),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: "Profile"),
        ],
      ),
    );
  }
}
