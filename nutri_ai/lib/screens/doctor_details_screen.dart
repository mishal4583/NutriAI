import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nutri_ai/screens/chat_screen.dart';
import 'package:nutri_ai/utils/app_bottom_nav.dart';

class DoctorDetailsScreen extends StatefulWidget {
  const DoctorDetailsScreen({super.key});

  @override
  State<DoctorDetailsScreen> createState() => _DoctorDetailsScreenState();
}

class _DoctorDetailsScreenState extends State<DoctorDetailsScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  String? expandedDoctorId;

  @override
  void initState() {
    super.initState();

    // ---------- DEBUG: PRINT DOCTORS COUNT ----------
    _db.collection("users").where("role", isEqualTo: "doctor").get().then((q) {
      print("Doctors count = ${q.docs.length}");
    });
  }

  Future<void> _assignDoctor(String doctorId) async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _db.collection("users").doc(user.uid).update({"doctorId": doctorId});

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Doctor assigned successfully!"),
        backgroundColor: Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        title: const Text(
          "Available Doctors",
          style: TextStyle(color: Colors.black),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _db
            .collection("users")
            .where("role", isEqualTo: "doctor")
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final doctors = snapshot.data!.docs;

          if (doctors.isEmpty) {
            return const Center(
              child: Text(
                "No doctors available",
                style: TextStyle(color: Colors.grey),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: doctors.length,
            itemBuilder: (context, index) {
              final doc = doctors[index];
              final data = doc.data() as Map<String, dynamic>;

              final doctorId = doc.id;
              final fullName =
                  "${data['firstName'] ?? ''} ${data['lastName'] ?? ''}".trim();
              final qualification = data['qualification'] ?? "MBBS";
              final experience = data['experience'] ?? 0;
              final email = data['email'] ?? "";
              final gender = data['gender'] ?? "—";
              final age = data['age'] ?? "—";

              final isExpanded = expandedDoctorId == doctorId;

              return AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 6,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    ListTile(
                      title: Text(
                        fullName,
                        style: GoogleFonts.inter(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        "$qualification • $experience yrs",
                        style: GoogleFonts.inter(fontSize: 13),
                      ),
                      trailing: Icon(
                        isExpanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        size: 26,
                      ),
                      onTap: () {
                        setState(() {
                          expandedDoctorId = isExpanded ? null : doctorId;
                        });
                      },
                    ),

                    // EXPANDED DETAILS
                    if (isExpanded) ...[
                      const SizedBox(height: 10),
                      _infoRow("Email", email),
                      _infoRow("Qualification", qualification),
                      _infoRow("Experience", "$experience years"),
                      _infoRow("Gender", gender),
                      _infoRow("Age", "$age"),

                      const SizedBox(height: 12),

                      // -------- ASSIGN DOCTOR BUTTON --------
                      ElevatedButton.icon(
                        onPressed: () => _assignDoctor(doctorId),
                        icon: const Icon(Icons.check_circle_rounded),
                        label: const Text("Assign Doctor"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(double.infinity, 46),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),

                      const SizedBox(height: 10),

                      // -------- CHAT BUTTON --------
                      ElevatedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ChatScreen(
                                receiverId: doctorId,
                                receiverName: fullName,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.chat_rounded),
                        label: const Text("Chat with Doctor"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0284C7),
                          foregroundColor: Colors.white,
                          minimumSize: const Size(double.infinity, 46),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          );
        },
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 0),
    );
  }

  Widget _infoRow(String title, String value) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Text(
            "$title: ",
            style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.inter(fontSize: 13, color: Colors.grey[700]),
            ),
          ),
        ],
      ),
    );
  }
}
