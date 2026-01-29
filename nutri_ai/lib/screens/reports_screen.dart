import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../services/api_service.dart';
import '../utils/app_bottom_nav.dart';

// ------------------------------------------------------------------
// FULL SCREEN IMAGE VIEWER
// ------------------------------------------------------------------
class ReportViewer extends StatelessWidget {
  final String imageUrl;

  const ReportViewer({super.key, required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    debugPrint("🖼 Loading Image: $imageUrl");

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(backgroundColor: Colors.black),
      body: Center(
        child: Image.network(
          imageUrl,
          fit: BoxFit.contain,
          loadingBuilder: (context, child, progress) {
            if (progress == null) return child;
            return const CircularProgressIndicator(color: Colors.white);
          },
          errorBuilder: (_, __, ___) => Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              Icon(Icons.broken_image, color: Colors.red, size: 60),
              SizedBox(height: 10),
              Text(
                "Image could not be loaded",
                style: TextStyle(color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------
// MAIN REPORTS SCREEN
// ------------------------------------------------------------------
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;
  final ImagePicker _picker = ImagePicker();

  bool _isUploading = false;
  String get uid => _auth.currentUser?.uid ?? '';

  Stream<QuerySnapshot<Map<String, dynamic>>> get _reportsStream {
    if (uid.isEmpty) return const Stream.empty();

    return _db
        .collection("reports")
        .where("userId", isEqualTo: uid)
        .orderBy("uploadedAt", descending: true)
        .snapshots();
  }

  // ------------------------------------------------------------------
  // UPLOAD → FLASK → AUTO-PREDICT → FIRESTORE
  // ------------------------------------------------------------------
  Future<void> _uploadReportAndPredict() async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );
      if (picked == null) return;

      setState(() => _isUploading = true);

      final uploadResp = await ApiService.uploadReport(picked);

      if (uploadResp["error"] != null) {
        throw uploadResp["error"];
      }

      final String fileUrl = uploadResp["file_url"] ?? "";
      final String fileName = uploadResp["file_name"] ?? "";
      final Map<String, dynamic> extracted =
          uploadResp["extracted_values"] ?? {};
      final Map<String, dynamic> prediction = uploadResp["prediction"] ?? {};

      if (fileUrl.isEmpty) {
        throw "Server did not return file_url";
      }

      await _db.collection("reports").add({
        "userId": uid,
        "fileUrl": fileUrl,
        "fileName": fileName,
        "uploadedAt": FieldValue.serverTimestamp(),
        "status": "completed",
        "extracted_values": extracted,
        "prediction": prediction,
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("✅ Report processed successfully")),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("❌ Error: $e")));
    } finally {
      setState(() => _isUploading = false);
    }
  }

  // ------------------------------------------------------------------
  // UI
  // ------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        title: Row(
          children: const [
            Icon(Icons.description_outlined, color: Color(0xFF22C55E)),
            SizedBox(width: 8),
            Text("Medical Reports"),
          ],
        ),
        backgroundColor: Colors.white,
        elevation: 1,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        child: Column(
          children: [
            _buildUploadCard(),
            const SizedBox(height: 16),
            _buildReportsList(),
            const SizedBox(height: 16),
            _buildTrendsChart(),
          ],
        ),
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 1),
    );
  }

  // ------------------------------------------------------------------
  // UPLOAD CARD
  // ------------------------------------------------------------------
  Widget _buildUploadCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 12)],
      ),
      child: GestureDetector(
        onTap: _isUploading ? null : _uploadReportAndPredict,
        child: Column(
          children: [
            _isUploading
                ? const CircularProgressIndicator(color: Colors.green)
                : const Icon(Icons.upload_file, color: Colors.green, size: 40),
            const SizedBox(height: 10),
            Text(
              _isUploading ? "Uploading..." : "Upload Report Image",
              style: GoogleFonts.inter(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------------
  // REPORT LIST WITH STATUS CHIPS
  // ------------------------------------------------------------------
  Widget _buildReportsList() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _reportsStream,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const CircularProgressIndicator();
        }

        final docs = snapshot.data!.docs;
        if (docs.isEmpty) return const Text("No reports yet");

        return Column(
          children: docs.map((doc) {
            final data = doc.data();
            final prediction = data["prediction"] ?? {};
            final imageUrl = data["fileUrl"] ?? "";

            return ListTile(
              leading: const Icon(Icons.description, color: Colors.green),
              title: Text(
                data["fileName"] ?? "Report",
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _statusChip("Diabetes", prediction["diabetes"]),
                  _statusChip("Cholesterol", prediction["cholesterol"]),
                  _statusChip("Triglycerides", prediction["triglycerides"]),
                  _statusChip("BP", prediction["hypertension"]),
                ],
              ),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ReportViewer(imageUrl: imageUrl),
                  ),
                );
              },
            );
          }).toList(),
        );
      },
    );
  }

  // ------------------------------------------------------------------
  // STATUS CHIP (IMPROVED + SAFE + NO OVERFLOW)
  // ------------------------------------------------------------------
  Widget _statusChip(String label, String? value) {
    final v = (value ?? "unknown").toLowerCase().trim();

    Color c;
    switch (v) {
      case "high":
        c = Colors.red;
        break;
      case "borderline":
        c = Colors.orange;
        break;
      case "low":
      case "normal":
        c = Colors.green;
        break;
      default:
        c = Colors.grey;
    }

    String displayValue = v.isEmpty
        ? "Unknown"
        : v[0].toUpperCase() + v.substring(1);

    return Container(
      margin: const EdgeInsets.only(right: 8, bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: c.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.withOpacity(0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 6, color: c),
          const SizedBox(width: 6),
          Text(
            "$label: $displayValue",
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: c,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------------
  // HEALTH TRENDS CHART
  // ------------------------------------------------------------------
  Widget _buildTrendsChart() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Text("Health Trends Graph (Coming Soon)"),
    );
  }
}
