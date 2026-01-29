import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart' as intl;
import 'package:nutri_ai/screens/chat_screen.dart';
import 'package:nutri_ai/screens/doctor_details_screen.dart';
import 'package:nutri_ai/screens/meal_recommendations.dart';
import 'package:nutri_ai/utils/app_bottom_nav.dart';
import 'package:url_launcher/url_launcher.dart';

class PatientDashboard extends StatefulWidget {
  const PatientDashboard({super.key});

  @override
  State<PatientDashboard> createState() => _PatientDashboardState();
}

class _PatientDashboardState extends State<PatientDashboard> {
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;
  final _feedbackCtrl = TextEditingController();

  String get uid => _auth.currentUser?.uid ?? '';

  // ────────────────────────── STREAMS ──────────────────────────

  Stream<DocumentSnapshot<Map<String, dynamic>>> get _userStream {
    try {
      if (uid.isEmpty) {
        return const Stream<DocumentSnapshot<Map<String, dynamic>>>.empty();
      }
      return _db.collection('users').doc(uid).snapshots().handleError((error) {
        debugPrint('User stream error: $error');
      });
    } catch (e) {
      debugPrint('Error creating user stream: $e');
      return const Stream<DocumentSnapshot<Map<String, dynamic>>>.empty();
    }
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> get _reportsStream {
    try {
      if (uid.isEmpty) {
        return const Stream<QuerySnapshot<Map<String, dynamic>>>.empty();
      }
      return _db
          .collection('reports')
          .where('userId', isEqualTo: uid)
          .orderBy('createdAt', descending: true)
          .limit(3)
          .snapshots()
          .handleError((error) {
            debugPrint('Reports stream error: $error');
          });
    } catch (e) {
      debugPrint('Error creating reports stream: $e');
      return const Stream<QuerySnapshot<Map<String, dynamic>>>.empty();
    }
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> get _recommendationStream {
    try {
      if (uid.isEmpty) {
        return const Stream<QuerySnapshot<Map<String, dynamic>>>.empty();
      }
      return _db
          .collection('recommendations')
          .where('userId', isEqualTo: uid)
          .where('status', whereIn: ['approved', 'pending', 'draft'])
          .orderBy('createdAt', descending: true)
          .limit(1)
          .snapshots()
          .handleError((error) {
            debugPrint('Recommendations stream error: $error');
          });
    } catch (e) {
      debugPrint('Error creating recommendations stream: $e');
      return const Stream<QuerySnapshot<Map<String, dynamic>>>.empty();
    }
  }

  // ──────────────────────── CALC HELPERS ───────────────────────

  double _bmi(num? weightKg, num? heightCm) {
    if (weightKg == null || heightCm == null || heightCm == 0) return 0;
    final h = heightCm / 100.0;
    return (weightKg / (h * h)).toDouble();
  }

  String _bmiLabel(double bmi) {
    if (bmi == 0) return '—';
    if (bmi < 18.5) return 'Underweight';
    if (bmi < 25) return 'Healthy';
    if (bmi < 30) return 'Overweight';
    return 'Obese';
  }

  Color _bmiColor(double bmi) {
    if (bmi == 0) return Colors.grey;
    if (bmi < 18.5) return Colors.orange;
    if (bmi < 25) return Colors.green;
    if (bmi < 30) return Colors.orange;
    return Colors.red;
  }

  int _caloriesEstimate({
    required int age,
    required String gender,
    required num heightCm,
    required num weightKg,
  }) {
    final s = gender.toLowerCase().startsWith('m') ? 5 : -161;
    final bmr = (10 * weightKg) + (6.25 * heightCm) - (5 * age) + s;
    return (bmr * 1.2).round();
  }

  String _getRiskLevel(double bmi, String conditions) {
    if (bmi == 0) return 'Unknown';
    if (bmi >= 30 || conditions.toLowerCase() != 'none') {
      return 'Moderate';
    } else if (bmi >= 25) {
      return 'Low';
    }
    return 'Very Low';
  }

  double _calculateRiskPercent(double bmi, String conditions) {
    if (bmi == 0) return 0.1;
    double risk = 0.0;
    if (bmi >= 30) {
      risk += 0.6;
    } else if (bmi >= 25) {
      risk += 0.3;
    } else {
      risk += 0.1;
    }
    if (conditions.toLowerCase() != 'none') risk += 0.3;
    return risk.clamp(0.0, 1.0);
  }

  String _getHealthMessage(double bmi, String diet, String conditions) {
    if (bmi == 0) {
      return 'Complete your profile to get personalized health insights.';
    }

    final messages = <String>[];

    if (bmi < 18.5) {
      messages.add(
        'Your BMI suggests you are underweight. Consider increasing calorie intake.',
      );
    } else if (bmi < 25) {
      messages.add(
        'Great! Your BMI is in the healthy range. Maintain your current lifestyle.',
      );
    } else if (bmi < 30) {
      messages.add(
        'Your BMI indicates overweight. Consider increasing physical activity.',
      );
    } else {
      messages.add(
        'Your BMI suggests obesity. Consult with a healthcare professional.',
      );
    }

    if (diet.toLowerCase().contains('non-veg')) {
      messages.add(
        'Your non-vegetarian diet provides good protein. Balance with vegetables.',
      );
    } else {
      messages.add(
        'Your vegetarian diet is rich in fiber. Ensure adequate protein intake.',
      );
    }

    if (conditions.toLowerCase() != 'none') {
      messages.add('Manage your health conditions with regular check-ups.');
    }

    return messages.join(' ');
  }

  // ──────────────────────── NAVIGATE TO CHAT ───────────────────────

  Future<void> _openChat() async {
    try {
      // Get user's assigned doctor
      final userDoc = await _db.collection('users').doc(uid).get();
      final doctorId = userDoc.data()?['doctorId'] as String?;

      if (doctorId == null || doctorId.isEmpty || doctorId == 'unassigned') {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No doctor assigned. Please contact support.'),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return;
      }

      // Get doctor details
      final doctorDoc = await _db.collection('users').doc(doctorId).get();
      final doctorData = doctorDoc.data();

      if (doctorData == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Doctor not found.'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      final doctorName =
          '${doctorData['firstName'] ?? ''} ${doctorData['lastName'] ?? ''}'
              .trim();

      // Navigate to chat
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChatScreen(
              receiverId: doctorId,
              receiverName: doctorName.isEmpty ? 'Doctor' : doctorName,
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error opening chat: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to open chat: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // ─────────────────────────── UI ───────────────────────────

  @override
  Widget build(BuildContext context) {
    final gradient = const LinearGradient(
      colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: gradient),
        child: SafeArea(
          child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: _userStream,
            builder: (context, snap) {
              if (uid.isEmpty) {
                return _buildErrorState('Not signed in');
              }
              if (snap.connectionState == ConnectionState.waiting) {
                return _buildLoadingState();
              }
              if (snap.hasError) {
                debugPrint('User data error: ${snap.error}');
                return _buildErrorState('Error loading profile');
              }
              if (!snap.hasData || !snap.data!.exists) {
                return _buildErrorState('Profile not found');
              }

              final u = snap.data!.data()!;
              return _buildDashboardContent(u);
            },
          ),
        ),
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 0),
    );
  }

  Widget _buildDashboardContent(Map<String, dynamic> userData) {
    final firstName = (userData['firstName'] ?? '').toString();
    final gender = (userData['gender'] ?? 'male').toString();
    final age = (userData['age'] ?? 22) is int
        ? userData['age'] as int
        : (userData['age'] as num).toInt();
    final height = (userData['height'] ?? 170) as num;
    final weight = (userData['weight'] ?? 70) as num;
    final diet = (userData['diet'] ?? 'non-vegetarian').toString();
    final conditions = (userData['conditions'] ?? 'none').toString();

    final bmi = _bmi(weight, height);
    final bmiColor = _bmiColor(bmi);
    final kcal = _caloriesEstimate(
      age: age,
      gender: gender,
      heightCm: height,
      weightKg: weight,
    );

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
          child: _HeroHeader(
            name: firstName.isEmpty ? 'User' : firstName,
            subtitle: "Let's check your health status today",
            bmiLabel: _bmiLabel(bmi),
            bmiColor: bmiColor,
          ),
        ),
        Expanded(
          child: Container(
            decoration: const BoxDecoration(
              color: Color(0xFFF7F7FB),
              borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 110),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Health Overview
                  _GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Text(
                                'Health Overview',
                                style: _titleStyle(context),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            _Pill(text: _bmiLabel(bmi), color: bmiColor),
                          ],
                        ),
                        const SizedBox(height: 12),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final isSmallScreen = constraints.maxWidth < 360;
                            return Row(
                              children: [
                                Expanded(
                                  child: _MetricBlock(
                                    value: bmi == 0
                                        ? '—'
                                        : bmi.toStringAsFixed(1),
                                    label: 'BMI',
                                    isSmall: isSmallScreen,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _MetricBlock(
                                    value: intl.NumberFormat.decimalPattern()
                                        .format(kcal),
                                    label: 'Daily Calories',
                                    isSmall: isSmallScreen,
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 8),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final isVerySmall = constraints.maxWidth < 320;
                            return Row(
                              children: [
                                Expanded(
                                  child: _SmallMetric(
                                    value: '${weight}kg',
                                    label: 'Weight',
                                    isSmall: isVerySmall,
                                  ),
                                ),
                                SizedBox(width: isVerySmall ? 8 : 12),
                                Expanded(
                                  child: _SmallMetric(
                                    value: '${height}cm',
                                    label: 'Height',
                                    isSmall: isVerySmall,
                                  ),
                                ),
                                SizedBox(width: isVerySmall ? 8 : 12),
                                Expanded(
                                  child: _SmallMetric(
                                    value: '$age yrs',
                                    label: 'Age',
                                    isSmall: isVerySmall,
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Metric Tiles
                  GridView.count(
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.85,
                    children: const [
                      _MetricTile(
                        icon: Icons.favorite,
                        iconBg: Color(0xFFFFE5E5),
                        iconColor: Color(0xFFE11D48),
                        unit: 'bpm',
                        value: '72',
                        label: 'Heart Rate',
                        progressColor: Color(0xFFE11D48),
                        progress: 0.72,
                      ),
                      _MetricTile(
                        icon: Icons.directions_walk_rounded,
                        iconBg: Color(0xFFE2E8FF),
                        iconColor: Color(0xFF3B82F6),
                        unit: 'steps',
                        value: '8,432',
                        label: 'Steps Today',
                        progressColor: Color(0xFF3B82F6),
                        progress: 0.84,
                      ),
                      _MetricTile(
                        icon: Icons.restaurant,
                        iconBg: Color(0xFFE8F5E9),
                        iconColor: Color(0xFF22C55E),
                        unit: 'meals',
                        value: '3/4',
                        label: 'Meals Today',
                        progressColor: Color(0xFF22C55E),
                        progress: 0.75,
                      ),
                      _MetricTile(
                        icon: Icons.opacity,
                        iconBg: Color(0xFFE0F7FA),
                        iconColor: Color(0xFF06B6D4),
                        unit: 'glasses',
                        value: '6/8',
                        label: 'Water Intake',
                        progressColor: Color(0xFF06B6D4),
                        progress: 0.75,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Health Assessment
                  _GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.shield_outlined,
                              color: Color(0xFF22C55E),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'Health Assessment',
                                style: _titleStyle(context),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _RiskBar(
                          label: 'Overall Risk Level',
                          statusText: _getRiskLevel(bmi, conditions),
                          percent: _calculateRiskPercent(bmi, conditions),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _getHealthMessage(bmi, diet, conditions),
                          style: _smallMuted(context),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // AI Recommendations
                  StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: _recommendationStream,
                    builder: (context, recSnap) {
                      final doc = (recSnap.data?.docs ?? []).isNotEmpty
                          ? recSnap.data!.docs.first
                          : null;

                      return _GlassCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.smart_toy_outlined,
                                  color: Color(0xFF22C55E),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    'Your Recommendation',
                                    style: _titleStyle(context),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const Spacer(),
                                if (doc != null)
                                  _Pill(
                                    text: (doc.data()['status'] ?? 'draft')
                                        .toString(),
                                    color: Colors.blue,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            if (doc == null)
                              Text(
                                "No recommendations yet. Once your doctor reviews, it will appear here.",
                                style: _bodyStyle(context),
                              )
                            else ...[
                              Text(
                                'Prediction: ${(doc.data()['prediction'] ?? '-').toString()}',
                                style: _bodyStyle(
                                  context,
                                ).copyWith(fontWeight: FontWeight.w600),
                              ),
                              if (doc.data().containsKey('confidence'))
                                Padding(
                                  padding: const EdgeInsets.only(top: 4.0),
                                  child: Text(
                                    'Confidence: ${((doc.data()['confidence'] ?? 0) as num).toStringAsFixed(2)}',
                                    style: _smallMuted(context),
                                  ),
                                ),
                              const SizedBox(height: 6),
                              Text(
                                (doc.data()['advice'] ??
                                        'Doctor advice will appear here.')
                                    .toString(),
                                style: _bodyStyle(context),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 14),

                  // Today's Meals
                  _GlassCard(
                    child: Column(
                      children: const [
                        _SectionHeader(title: "Today's Meals", onTap: _noop),
                        SizedBox(height: 8),
                        _MealTile(
                          color: Color(0xFFFFEDD5),
                          badgeColor: Color(0xFF22C55E),
                          iconBg: Color(0xFFF97316),
                          icon: Icons.egg_rounded,
                          title: 'Breakfast',
                          subtitle: 'Idli & Sambar · 280 cal',
                          badgeText: 'Completed',
                        ),
                        SizedBox(height: 8),
                        _MealTile(
                          color: Color(0xFFE8F5E9),
                          badgeColor: Color(0xFF22C55E),
                          iconBg: Color(0xFF22C55E),
                          icon: Icons.rice_bowl_rounded,
                          title: 'Lunch',
                          subtitle: 'Dal Rice & Vegetables · 420 cal',
                          badgeText: 'Completed',
                        ),
                        SizedBox(height: 8),
                        _MealTile(
                          color: Color(0xFFF3E8FF),
                          badgeColor: Color(0xFF22C55E),
                          iconBg: Color(0xFF7C3AED),
                          icon: Icons.apple_rounded,
                          title: 'Evening Snack',
                          subtitle: 'Mixed Nuts & Fruits · 180 cal',
                          badgeText: 'Completed',
                        ),
                        SizedBox(height: 8),
                        _MealTile(
                          color: Color(0xFFE3F2FD),
                          badgeColor: Color(0xFF1D4ED8),
                          iconBg: Color(0xFF1D4ED8),
                          icon: Icons.set_meal_rounded,
                          title: 'Dinner',
                          subtitle: 'Fish & Quinoa · 380 cal',
                          badgeText: 'Upcoming',
                          pulse: true,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Quick Actions
                  _GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.bolt_rounded,
                              color: Color(0xFFF59E0B),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'Quick Actions',
                                style: _titleStyle(context),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        GridView.count(
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisCount: 2,
                          shrinkWrap: true,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 1.1,
                          children: [
                            _ActionButton(
                              label: 'Chat with Doctor',
                              color: const Color(0xFFE0F2FE),
                              icon: Icons.chat_bubble_outline_rounded,
                              iconColor: const Color(0xFF0284C7),
                              onTap: _openChat,
                            ),
                            _ActionButton(
                              label: 'Get Meals',
                              color: const Color(0xFFE8F5E9),
                              icon: Icons.restaurant_menu_rounded,
                              iconColor: const Color(0xFF22C55E),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const MealRecommendationsScreen(),
                                  ),
                                );
                              },
                            ),
                            _ActionButton(
                              label: 'Doctor Details',
                              color: const Color(0xFFFEF3C7),
                              icon: Icons.medical_information_rounded,
                              iconColor: const Color(0xFFF59E0B),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const DoctorDetailsScreen(),
                                  ),
                                );
                              },
                            ),
                            _ActionButton(
                              label: 'View Reports',
                              color: const Color(0xFFFFF7ED),
                              icon: Icons.description_rounded,
                              iconColor: const Color(0xFFF97316),
                              onTap: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Reports – coming soon'),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Recent Reports
                  _buildRecentReportsSection(),
                  const SizedBox(height: 14),

                  // Feedback to Doctor
                  _GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.chat_bubble_outline,
                              color: Color(0xFF2563EB),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'Feedback to Doctor',
                                style: _titleStyle(context),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _feedbackCtrl,
                          minLines: 2,
                          maxLines: 5,
                          decoration: InputDecoration(
                            hintText:
                                'Write a message to your doctor (e.g., How I felt today...)',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            contentPadding: const EdgeInsets.all(12),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: ElevatedButton.icon(
                            onPressed: _sendFeedback,
                            icon: const Icon(Icons.send_rounded, size: 16),
                            label: const Text('Send'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF2563EB),
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ──────────────────────── SECTIONS ───────────────────────

  Widget _buildRecentReportsSection() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _reportsStream,
      builder: (context, repSnap) {
        if (repSnap.connectionState == ConnectionState.waiting) {
          return _GlassCard(
            child: Center(
              child: CircularProgressIndicator(
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          );
        }

        if (repSnap.hasError) {
          return _GlassCard(
            child: Text('Unable to load reports', style: _bodyStyle(context)),
          );
        }

        final docs = repSnap.data?.docs ?? [];
        if (docs.isEmpty) {
          return _GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Recent Reports', style: _titleStyle(context)),
                const SizedBox(height: 8),
                Text(
                  'No reports yet. Upload a medical report to get started.',
                  style: _bodyStyle(context),
                ),
              ],
            ),
          );
        }

        return _GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Recent Reports', style: _titleStyle(context)),
              const SizedBox(height: 8),
              ...docs.map((d) {
                final data = d.data();
                final ts = data['uploadedAt'] as Timestamp?;
                final date = ts != null
                    ? intl.DateFormat('MMM d, yyyy').format(ts.toDate())
                    : 'Unknown date';
                final status = (data['status'] ?? 'pending').toString();
                final prediction = (data['prediction'] ?? '—').toString();
                final risk = (data['risk'] ?? '—').toString();
                final summary = (data['summary'] ?? 'No summary available')
                    .toString();
                final fileUrl = (data['fileUrl'] ?? '').toString();
                final fileName = (data['fileName'] ?? 'Medical Report')
                    .toString();

                return _ExpandableReportCard(
                  title: fileName,
                  date: date,
                  status: status,
                  prediction: prediction,
                  risk: risk,
                  summary: summary,
                  fileUrl: fileUrl,
                );
              }),
            ],
          ),
        );
      },
    );
  }

  // ──────────────────────── UTILS ───────────────────────

  Future<void> _sendFeedback() async {
    final text = _feedbackCtrl.text.trim();
    if (text.isEmpty || uid.isEmpty) return;

    try {
      final userDoc = await _db.collection('users').doc(uid).get();
      final doctorId = (userDoc.data()?['doctorId'] ?? 'unassigned').toString();

      await _db.collection('feedbacks').add({
        'userId': uid,
        'doctorId': doctorId,
        'message': text,
        'createdAt': FieldValue.serverTimestamp(),
      });

      _feedbackCtrl.clear();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ Feedback sent to your doctor')),
        );
      }
    } catch (e) {
      debugPrint('Feedback send error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('⚠️ Failed to send feedback')),
        );
      }
    }
  }

  Widget _buildLoadingState() {
    return const Center(child: CircularProgressIndicator(color: Colors.white));
  }

  Widget _buildErrorState(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, color: Colors.white, size: 48),
          const SizedBox(height: 16),
          Text(
            message,
            style: GoogleFonts.inter(color: Colors.white, fontSize: 16),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => setState(() {}),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF667EEA),
            ),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _feedbackCtrl.dispose();
    super.dispose();
  }
}

// ---------- UI Components ----------

void _noop() {}

TextStyle _titleStyle(BuildContext ctx) => GoogleFonts.inter(
  fontSize: 16,
  fontWeight: FontWeight.w600,
  color: const Color(0xFF111827),
);

TextStyle _bodyStyle(BuildContext ctx) =>
    GoogleFonts.inter(fontSize: 14, color: const Color(0xFF374151));

TextStyle _smallMuted(BuildContext ctx) =>
    GoogleFonts.inter(fontSize: 12, color: const Color(0xFF6B7280));

class _HeroHeader extends StatelessWidget {
  final String name;
  final String subtitle;
  final String bmiLabel;
  final Color bmiColor;

  const _HeroHeader({
    required this.name,
    required this.subtitle,
    required this.bmiLabel,
    required this.bmiColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final isSmallScreen = constraints.maxWidth < 360;
            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Good ${_greeting()}, $name! 👋',
                        style: GoogleFonts.inter(
                          color: Colors.white,
                          fontSize: isSmallScreen ? 18 : 22,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: GoogleFonts.inter(
                          color: Colors.white70,
                          fontSize: isSmallScreen ? 12 : 13,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: isSmallScreen ? 40 : 46,
                  height: isSmallScreen ? 40 : 46,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.medical_services_rounded,
                    color: Colors.white,
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.12),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withOpacity(0.18)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'Health Overview',
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: bmiColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.favorite, color: Colors.white, size: 16),
                    const SizedBox(width: 6),
                    Text(
                      bmiLabel,
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Morning';
    if (h < 17) return 'Afternoon';
    return 'Evening';
  }
}

class _GlassCard extends StatelessWidget {
  final Widget child;
  const _GlassCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _MetricBlock extends StatelessWidget {
  final String value;
  final String label;
  final bool isSmall;

  const _MetricBlock({
    required this.value,
    required this.label,
    this.isSmall = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: isSmall ? 16 : 20,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF111827),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: isSmall ? 11 : 12,
              color: const Color(0xFF6B7280),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _SmallMetric extends StatelessWidget {
  final String value;
  final String label;
  final bool isSmall;

  const _SmallMetric({
    required this.value,
    required this.label,
    this.isSmall = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: isSmall ? 10 : 12,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF374151),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: isSmall ? 9 : 10,
              color: const Color(0xFF6B7280),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String text;
  final Color color;
  const _Pill({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.18),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String unit;
  final String value;
  final String label;
  final Color progressColor;
  final double progress;

  const _MetricTile({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.unit,
    required this.value,
    required this.label,
    required this.progressColor,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x1A000000)),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              Flexible(
                child: Text(
                  unit,
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    color: const Color(0xFF6B7280),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF111827),
            ),
          ),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 11,
              color: const Color(0xFF6B7280),
            ),
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress.clamp(0, 1),
              backgroundColor: const Color(0xFFE5E7EB),
              color: progressColor,
              minHeight: 4,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final VoidCallback onTap;
  const _SectionHeader({required this.title, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Flexible(
          child: Text(
            title,
            style: _titleStyle(context),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const Spacer(),
        TextButton.icon(
          onPressed: onTap,
          icon: const Icon(Icons.chevron_right, size: 16),
          label: const Text('View All'),
          style: TextButton.styleFrom(foregroundColor: const Color(0xFF2563EB)),
        ),
      ],
    );
  }
}

class _MealTile extends StatelessWidget {
  final Color color;
  final Color iconBg;
  final IconData icon;
  final String title;
  final String subtitle;
  final String badgeText;
  final bool pulse;
  final Color badgeColor;

  const _MealTile({
    required this.color,
    required this.iconBg,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.badgeText,
    this.pulse = false,
    required this.badgeColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF111827),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: const Color(0xFF6B7280),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _Pill(text: badgeText, color: badgeColor),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final Color color;
  final IconData icon;
  final Color iconColor;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.color,
    required this.icon,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.7), width: 2),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: iconColor, size: 24),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: iconColor.withOpacity(0.9),
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _RiskBar extends StatelessWidget {
  final String label;
  final String statusText;
  final double percent;

  const _RiskBar({
    required this.label,
    required this.statusText,
    required this.percent,
  });

  @override
  Widget build(BuildContext context) {
    final p = percent.clamp(0.0, 1.0);
    final Color color = p < 0.33
        ? const Color(0xFF22C55E)
        : (p < 0.66 ? const Color(0xFFF59E0B) : const Color(0xFFE11D48));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                label,
                style: _bodyStyle(context),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Spacer(),
            Flexible(
              child: Text(
                statusText,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: p,
            minHeight: 8,
            backgroundColor: const Color(0xFFE5E7EB),
            color: color,
          ),
        ),
      ],
    );
  }
}

class _ExpandableReportCard extends StatefulWidget {
  final String title;
  final String date;
  final String status;
  final String prediction;
  final String risk;
  final String summary;
  final String fileUrl;

  const _ExpandableReportCard({
    required this.title,
    required this.date,
    required this.status,
    required this.prediction,
    required this.risk,
    required this.summary,
    required this.fileUrl,
  });

  @override
  State<_ExpandableReportCard> createState() => _ExpandableReportCardState();
}

class _ExpandableReportCardState extends State<_ExpandableReportCard>
    with SingleTickerProviderStateMixin {
  bool _expanded = false;
  late final AnimationController _controller;
  late final Animation<double> _arrowRotation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    _arrowRotation = Tween<double>(
      begin: 0,
      end: 0.5,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'processed':
        return const Color(0xFF22C55E);
      case 'pending':
        return const Color(0xFFF59E0B);
      case 'rejected':
        return const Color(0xFFEF4444);
      default:
        return Colors.grey;
    }
  }

  void _toggleExpanded() {
    setState(() => _expanded = !_expanded);
    if (_expanded) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(widget.status);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.withOpacity(0.15)),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
      child: Column(
        children: [
          ListTile(
            leading: const Icon(
              Icons.picture_as_pdf_rounded,
              color: Color(0xFF1D4ED8),
              size: 20,
            ),
            title: Text(
              widget.title,
              style: _bodyStyle(context).copyWith(fontWeight: FontWeight.w600),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(widget.date, style: _smallMuted(context)),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: _Pill(text: widget.status, color: color),
                ),
                const SizedBox(width: 4),
                RotationTransition(
                  turns: _arrowRotation,
                  child: const Icon(
                    Icons.expand_more_rounded,
                    color: Colors.black54,
                    size: 20,
                  ),
                ),
              ],
            ),
            onTap: _toggleExpanded,
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 250),
            crossFadeState: _expanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild: const SizedBox.shrink(),
            secondChild: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: Color(0xFFF3F4F6),
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(14),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.insights,
                        size: 16,
                        color: Colors.blueAccent,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Prediction: ${widget.prediction}',
                          style: _bodyStyle(context),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        size: 16,
                        color: Colors.orange,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Risk Level: ${widget.risk}',
                          style: _bodyStyle(context),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(widget.summary, style: _bodyStyle(context)),
                  const SizedBox(height: 12),
                  if (widget.fileUrl.isNotEmpty)
                    Align(
                      alignment: Alignment.centerRight,
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final uri = Uri.parse(widget.fileUrl);
                          if (await canLaunchUrl(uri)) {
                            await launchUrl(
                              uri,
                              mode: LaunchMode.externalApplication,
                            );
                          } else if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Could not open PDF link'),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.open_in_new, size: 16),
                        label: const Text('View PDF'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF1D4ED8),
                          side: const BorderSide(color: Color(0xFF1D4ED8)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
