import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'doctor_patients_screen.dart';
import 'doctor_reports_screen.dart';
import 'doctor_profile_screen.dart';

// -----------------------------------------------------------------------------
// DOCTOR DASHBOARD
// -----------------------------------------------------------------------------
class DoctorDashboard extends StatefulWidget {
  const DoctorDashboard({super.key});

  @override
  State<DoctorDashboard> createState() => _DoctorDashboardState();
}

class _DoctorDashboardState extends State<DoctorDashboard> {
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;
  int _navIndex = 0;

  String get doctorId => _auth.currentUser?.uid ?? '';

  // ---------------------- STREAMS ----------------------

  Stream<QuerySnapshot<Map<String, dynamic>>> get _patientsStream {
    try {
      return _db
          .collection('users')
          .where('role', isEqualTo: 'patient') // or 'user' if that's your value
          .orderBy('createdAt', descending: true)
          .snapshots()
          .handleError((e) => debugPrint('Patients stream error: $e'));
    } catch (e) {
      debugPrint('Error creating patients stream: $e');
      return const Stream<QuerySnapshot<Map<String, dynamic>>>.empty();
    }
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> get _pendingRecsStream {
    try {
      return _db
          .collection('recommendations')
          .where('status', whereIn: ['generated', 'pending', 'draft'])
          .orderBy('createdAt', descending: true)
          .snapshots()
          .handleError((e) => debugPrint('Recommendations stream error: $e'));
    } catch (e) {
      debugPrint('Error creating recommendations stream: $e');
      return const Stream<QuerySnapshot<Map<String, dynamic>>>.empty();
    }
  }

  // ---------------------- UI BUILD ----------------------

  @override
  Widget build(BuildContext context) {
    final username = _auth.currentUser?.email?.split('@').first ?? 'Doctor';
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 360;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.all(Radius.circular(12)),
              ),
              child: const Icon(Icons.medical_services, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Doctor Dashboard",
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w700,
                      fontSize: isSmallScreen ? 16 : 18,
                      color: Colors.black87,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    "Welcome, Dr. $username",
                    style: GoogleFonts.inter(
                      fontSize: isSmallScreen ? 11 : 13,
                      color: Colors.grey[600],
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          Stack(
            children: [
              IconButton(
                icon: const Icon(
                  Icons.notifications_none_rounded,
                  color: Colors.black87,
                ),
                onPressed: () {},
              ),
              Positioned(
                right: 10,
                top: 10,
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Colors.black87),
            onPressed: () async {
              await _auth.signOut();
              if (mounted) Navigator.pushReplacementNamed(context, '/login');
            },
          ),
        ],
      ),

      // ---------------------- BODY ----------------------
      body: LayoutBuilder(
        builder: (context, constraints) {
          final screenWidth = constraints.maxWidth;
          final crossAxisCount = screenWidth < 600 ? 2 : 4;
          final isSmallScreen = screenWidth < 360;
          final paddingValue = isSmallScreen ? 12.0 : 16.0;

          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: paddingValue,
              vertical: 10,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildStatsSection(isSmallScreen, crossAxisCount),
                const SizedBox(height: 20),
                _SectionTitle(
                  icon: Icons.flash_on,
                  color: Colors.amber,
                  title: "Quick Actions",
                ),
                const SizedBox(height: 8),
                _buildQuickActionsSection(isSmallScreen),
                const SizedBox(height: 25),
                _SectionTitle(
                  icon: Icons.history,
                  color: Colors.purple,
                  title: "Recent Patients",
                ),
                const SizedBox(height: 8),
                _buildRecentPatientsSection(isSmallScreen),
                const SizedBox(height: 25),
                _SectionTitle(
                  icon: Icons.timer,
                  color: Colors.orange,
                  title: "Pending Reviews",
                ),
                const SizedBox(height: 8),
                _buildPendingReviewsSection(isSmallScreen),
                const SizedBox(height: 60),
              ],
            ),
          );
        },
      ),

      // ---------------------- BOTTOM NAV ----------------------
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _navIndex,
        selectedItemColor: const Color(0xFF667EEA),
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        onTap: (i) {
          setState(() => _navIndex = i);

          if (i == 0) {
            // Already on dashboard
          } else if (i == 1) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const DoctorPatientsScreen()),
            );
          } else if (i == 2) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const DoctorReportsScreen()),
            );
          } else if (i == 3) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const DoctorProfileScreen()),
            );
          }
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_rounded),
            label: "Home",
          ),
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

  // ---------------------------------------------------------------------------
  // STATS SECTION
  // ---------------------------------------------------------------------------
  Widget _buildStatsSection(bool isSmallScreen, int crossAxisCount) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _patientsStream,
      builder: (context, patientSnap) {
        if (patientSnap.connectionState == ConnectionState.waiting) {
          return _buildStatsLoading(isSmallScreen);
        }

        if (patientSnap.hasError) {
          debugPrint('Patients stream error: ${patientSnap.error}');
          return _buildStatsPlaceholder(
            isSmallScreen,
            'Err',
            'Err',
            'Err',
            'Err',
          );
        }

        if (!patientSnap.hasData) {
          return _buildStatsPlaceholder(isSmallScreen, '0', '0', '0', '0');
        }

        final totalPatients = patientSnap.data!.docs.length;
        final newThisWeek = totalPatients > 0 ? (totalPatients / 3).round() : 0;
        final activePlans = totalPatients > 0 ? (totalPatients / 2).round() : 0;

        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _pendingRecsStream,
          builder: (context, recSnap) {
            final pendingReviews = recSnap.hasData
                ? recSnap.data!.docs.length
                : 0;

            return GridView.count(
              crossAxisCount: crossAxisCount,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: isSmallScreen ? 8 : 10,
              mainAxisSpacing: isSmallScreen ? 8 : 10,
              childAspectRatio: 1.2,
              children: [
                _StatCard(
                  "Total Patients",
                  "$totalPatients",
                  Colors.blue,
                  Icons.people,
                  isSmallScreen: isSmallScreen,
                ),
                _StatCard(
                  "New This Week",
                  "$newThisWeek",
                  Colors.green,
                  Icons.person_add,
                  isSmallScreen: isSmallScreen,
                ),
                _StatCard(
                  "Pending Reviews",
                  "$pendingReviews",
                  Colors.orange,
                  Icons.access_time,
                  isSmallScreen: isSmallScreen,
                ),
                _StatCard(
                  "Active Plans",
                  "$activePlans",
                  Colors.purple,
                  Icons.assignment_turned_in,
                  isSmallScreen: isSmallScreen,
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // QUICK ACTIONS SECTION
  // ---------------------------------------------------------------------------
  Widget _buildQuickActionsSection(bool isSmallScreen) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: isSmallScreen ? 8 : 12,
      mainAxisSpacing: isSmallScreen ? 8 : 12,
      childAspectRatio: 1.1,
      children: [
        _ActionButton(
          Icons.people,
          "View Patients",
          Colors.blue[100]!,
          Colors.blue,
          () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const DoctorPatientsScreen()),
            );
          },
          isSmallScreen: isSmallScreen,
        ),
        _ActionButton(
          Icons.file_copy,
          "Review Reports",
          Colors.green[100]!,
          Colors.green,
          () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const DoctorReportsScreen()),
            );
          },
          isSmallScreen: isSmallScreen,
        ),
        _ActionButton(
          Icons.restaurant_menu,
          "Create Plan",
          Colors.purple[100]!,
          Colors.purple,
          () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Create plan feature coming soon!")),
            );
          },
          isSmallScreen: isSmallScreen,
        ),
        _ActionButton(
          Icons.calendar_today,
          "Schedule",
          Colors.orange[100]!,
          Colors.orange,
          () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Schedule feature coming soon!")),
            );
          },
          isSmallScreen: isSmallScreen,
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // RECENT PATIENTS SECTION
  // ---------------------------------------------------------------------------
  Widget _buildRecentPatientsSection(bool isSmallScreen) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _patientsStream,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return _buildLoadingList();
        }

        if (snap.hasError) {
          debugPrint('Recent patients error: ${snap.error}');
          return _buildEmptyState(
            Icons.people_outline,
            "Unable to load patients",
            "Please check your connection",
          );
        }

        if (!snap.hasData || snap.data!.docs.isEmpty) {
          return _buildEmptyState(
            Icons.people_outline,
            "No patients yet",
            "Patients will appear here once registered",
          );
        }

        final patients = snap.data!.docs;

        return Column(
          children: patients.take(3).map((doc) {
            final p = doc.data();
            final firstName = p['firstName']?.toString() ?? 'Unknown';
            final lastName = p['lastName']?.toString() ?? '';
            final email = p['email']?.toString() ?? 'No email';

            final initials = _safeInitials(firstName, lastName);
            const status = 'Active';
            final statusColor = Colors.green;
            final statusBgColor = Colors.green[100]!;

            return GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PatientDetailScreen(userId: doc.id),
                ),
              ),
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 6),
                padding: EdgeInsets.all(isSmallScreen ? 10 : 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.grey[200]!),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: isSmallScreen ? 40 : 48,
                      height: isSmallScreen ? 40 : 48,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: Text(
                          initials,
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: isSmallScreen ? 12 : 14,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: isSmallScreen ? 8 : 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  "$firstName $lastName",
                                  style: GoogleFonts.inter(
                                    fontSize: isSmallScreen ? 12 : 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: statusBgColor,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  status,
                                  style: TextStyle(
                                    fontSize: isSmallScreen ? 10 : 11,
                                    color: statusColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Text(
                            email,
                            style: GoogleFonts.inter(
                              fontSize: isSmallScreen ? 10 : 12,
                              color: Colors.grey[700],
                            ),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // PENDING REVIEWS SECTION
  // ---------------------------------------------------------------------------
  Widget _buildPendingReviewsSection(bool isSmallScreen) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _pendingRecsStream,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return _buildLoadingList();
        }

        if (snap.hasError || !snap.hasData || snap.data!.docs.isEmpty) {
          return _buildEmptyState(
            Icons.description,
            "No pending reviews",
            "All reports are up to date",
          );
        }

        final reviews = snap.data!.docs;

        return Column(
          children: reviews.take(3).map((doc) {
            final d = doc.data();
            final userId = d['userId']?.toString() ?? 'Unknown';
            final shortId = doc.id.length > 8
                ? '${doc.id.substring(0, 8)}...'
                : doc.id;
            final shortUserId = userId.length > 8
                ? '${userId.substring(0, 8)}...'
                : userId;

            return Container(
              margin: const EdgeInsets.symmetric(vertical: 6),
              padding: EdgeInsets.all(isSmallScreen ? 10 : 14),
              decoration: BoxDecoration(
                color: Colors.orange[50],
                borderRadius: BorderRadius.circular(14),
                boxShadow: const [
                  BoxShadow(color: Colors.black12, blurRadius: 4),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: isSmallScreen ? 32 : 40,
                    height: isSmallScreen ? 32 : 40,
                    decoration: BoxDecoration(
                      color: Colors.orange[100],
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.description,
                      color: Colors.orange,
                      size: isSmallScreen ? 18 : 24,
                    ),
                  ),
                  SizedBox(width: isSmallScreen ? 8 : 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Report: $shortId",
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w600,
                            fontSize: isSmallScreen ? 11 : 13,
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                        Text(
                          "User: $shortUserId",
                          style: GoogleFonts.inter(
                            fontSize: isSmallScreen ? 10 : 12,
                            color: Colors.grey[700],
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            RecommendationReviewScreen(recId: doc.id),
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      padding: EdgeInsets.symmetric(
                        horizontal: isSmallScreen ? 10 : 14,
                        vertical: isSmallScreen ? 6 : 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      "Review",
                      style: TextStyle(
                        fontSize: isSmallScreen ? 10 : 12,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // HELPERS
  // ---------------------------------------------------------------------------
  String _safeInitials(String f, String l) {
    final a = f.isNotEmpty ? f[0] : '';
    final b = l.isNotEmpty ? l[0] : '';
    return (a + b).isNotEmpty ? (a + b).toUpperCase() : 'PT';
  }

  Widget _buildStatsLoading(bool small) => GridView.count(
    crossAxisCount: 2,
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    crossAxisSpacing: small ? 8 : 10,
    mainAxisSpacing: small ? 8 : 10,
    childAspectRatio: 1.2,
    children: List.generate(4, (i) => _buildStatCardSkeleton(small)),
  );

  Widget _buildStatCardSkeleton(bool small) => Container(
    padding: EdgeInsets.all(small ? 10 : 14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      boxShadow: const [
        BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, 3)),
      ],
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 30,
              height: 20,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 6),
            Container(
              width: 60,
              height: 12,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ],
        ),
        Container(
          width: small ? 36 : 42,
          height: small ? 36 : 42,
          decoration: BoxDecoration(
            color: Colors.grey[300],
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ],
    ),
  );

  Widget _buildStatsPlaceholder(
    bool small,
    String a,
    String b,
    String c,
    String d,
  ) => GridView.count(
    crossAxisCount: 2,
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    crossAxisSpacing: small ? 8 : 10,
    mainAxisSpacing: small ? 8 : 10,
    childAspectRatio: 1.2,
    children: [
      _StatCard(
        "Total Patients",
        a,
        Colors.blue,
        Icons.people,
        isSmallScreen: small,
      ),
      _StatCard(
        "New This Week",
        b,
        Colors.green,
        Icons.person_add,
        isSmallScreen: small,
      ),
      _StatCard(
        "Pending Reviews",
        c,
        Colors.orange,
        Icons.access_time,
        isSmallScreen: small,
      ),
      _StatCard(
        "Active Plans",
        d,
        Colors.purple,
        Icons.assignment_turned_in,
        isSmallScreen: small,
      ),
    ],
  );

  Widget _buildLoadingList() => Column(
    children: List.generate(
      3,
      (i) => Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4)],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 120,
                    height: 16,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: 80,
                    height: 12,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _buildEmptyState(IconData icon, String title, String subtitle) =>
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.grey[50],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey[200]!),
        ),
        child: Column(
          children: [
            Icon(icon, size: 48, color: Colors.grey[400]),
            const SizedBox(height: 8),
            Text(
              title,
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.grey[700],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: GoogleFonts.inter(fontSize: 12, color: Colors.grey[500]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
}

// -----------------------------------------------------------------------------
// REUSABLE WIDGETS
// -----------------------------------------------------------------------------
class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final Color color;
  final IconData icon;
  final bool isSmallScreen;

  const _StatCard(
    this.title,
    this.value,
    this.color,
    this.icon, {
    required this.isSmallScreen,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(isSmallScreen ? 10 : 14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      boxShadow: const [
        BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, 3)),
      ],
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: GoogleFonts.inter(
                  fontSize: isSmallScreen ? 16 : 20,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: isSmallScreen ? 10 : 12,
                  color: Colors.grey[600],
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 2,
              ),
            ],
          ),
        ),
        Container(
          width: isSmallScreen ? 36 : 42,
          height: isSmallScreen ? 36 : 42,
          decoration: BoxDecoration(
            color: color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: isSmallScreen ? 18 : 22),
        ),
      ],
    ),
  );
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color bgColor;
  final Color iconColor;
  final VoidCallback onPressed;
  final bool isSmallScreen;

  const _ActionButton(
    this.icon,
    this.title,
    this.bgColor,
    this.iconColor,
    this.onPressed, {
    required this.isSmallScreen,
  });

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onPressed,
    borderRadius: BorderRadius.circular(14),
    child: Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: iconColor.withOpacity(0.3), width: 1.5),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: iconColor, size: isSmallScreen ? 24 : 28),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              title,
              style: GoogleFonts.inter(
                fontSize: isSmallScreen ? 10 : 12,
                color: iconColor,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              maxLines: 2,
            ),
          ),
        ],
      ),
    ),
  );
}

class _SectionTitle extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;

  const _SectionTitle({
    required this.icon,
    required this.color,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    final small = MediaQuery.of(context).size.width < 360;
    return Row(
      children: [
        Icon(icon, color: color, size: small ? 16 : 18),
        const SizedBox(width: 6),
        Text(
          title,
          style: GoogleFonts.inter(
            fontSize: small ? 13 : 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// PATIENT DETAIL SCREEN
// -----------------------------------------------------------------------------
class PatientDetailScreen extends StatelessWidget {
  final String userId;
  const PatientDetailScreen({super.key, required this.userId});

  @override
  Widget build(BuildContext context) {
    final db = FirebaseFirestore.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('Patient Details')),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: db.collection('users').doc(userId).snapshots(),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final u = snap.data!.data()!;
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${u['firstName']} ${u['lastName']}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text('Email: ${u['email']}'),
                Text('Age: ${u['age']}  Gender: ${u['gender']}'),
                Text('Diet: ${u['diet']}'),
                const SizedBox(height: 16),
                const Text(
                  'Reports',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: db
                        .collection('reports')
                        .where('userId', isEqualTo: userId)
                        .orderBy('createdAt', descending: true)
                        .snapshots(),
                    builder: (context, rs) {
                      if (!rs.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final reports = rs.data!.docs;
                      if (reports.isEmpty) return const Text('No reports yet.');
                      return ListView.builder(
                        itemCount: reports.length,
                        itemBuilder: (_, i) {
                          final r = reports[i].data();
                          return ListTile(
                            leading: const Icon(Icons.description_outlined),
                            title: Text(r['meta']?['test'] ?? 'Report'),
                            subtitle: Text('Status: ${r['status']}'),
                            trailing: Text(
                              (r['createdAt'] as Timestamp?) != null
                                  ? (r['createdAt'] as Timestamp)
                                        .toDate()
                                        .toLocal()
                                        .toString()
                                        .split('.')
                                        .first
                                  : '',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// REVIEW SCREEN
// -----------------------------------------------------------------------------
class RecommendationReviewScreen extends StatelessWidget {
  final String recId;
  const RecommendationReviewScreen({super.key, required this.recId});

  @override
  Widget build(BuildContext context) {
    final db = FirebaseFirestore.instance;
    final auth = FirebaseAuth.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('Review Recommendation')),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: db.collection('recommendations').doc(recId).snapshots(),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final d = snap.data!.data()!;
          final ctrl = TextEditingController(text: d['advice'] ?? '');
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Prediction: ${d['prediction']}'),
                const SizedBox(height: 8),
                TextField(
                  controller: ctrl,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'Doctor Advice',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    ElevatedButton(
                      onPressed: () async {
                        await db
                            .collection('recommendations')
                            .doc(recId)
                            .update({
                              'advice': ctrl.text,
                              'status': 'approved',
                              'doctorId': auth.currentUser?.uid,
                              'updatedAt': FieldValue.serverTimestamp(),
                            });
                        if (context.mounted) Navigator.pop(context);
                      },
                      child: const Text('Approve'),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton(
                      onPressed: () async {
                        await db
                            .collection('recommendations')
                            .doc(recId)
                            .update({
                              'advice': ctrl.text,
                              'status': 'draft',
                              'updatedAt': FieldValue.serverTimestamp(),
                            });
                        if (context.mounted) Navigator.pop(context);
                      },
                      child: const Text('Save Draft'),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
