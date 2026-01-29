import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nutri_ai/utils/app_bottom_nav.dart';

class MealRecommendationsScreen extends StatefulWidget {
  const MealRecommendationsScreen({super.key});

  @override
  State<MealRecommendationsScreen> createState() =>
      _MealRecommendationsScreenState();
}

class _MealRecommendationsScreenState extends State<MealRecommendationsScreen> {
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;
  String _selectedFilter = 'all';

  String get uid => _auth.currentUser?.uid ?? '';

  /// ✅ For now: always take the latest recommendation (dummy seed).
  /// If you later want per-user plans, you can add a userId filter again.
  Stream<QuerySnapshot<Map<String, dynamic>>> get _recommendationStream {
    return _db
        .collection('recommendations')
        .orderBy('createdAt', descending: true)
        .limit(1)
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        title: LayoutBuilder(
          builder: (context, constraints) {
            final availableWidth = constraints.maxWidth;
            final isSmallScreen = availableWidth < 360;

            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.restaurant_menu_rounded,
                  color: Color(0xFF22C55E),
                ),
                SizedBox(width: isSmallScreen ? 6 : 8),
                Flexible(
                  child: Text(
                    isSmallScreen ? "Meals" : "Meal Recommendations",
                    style: GoogleFonts.inter(
                      color: Colors.black87,
                      fontWeight: FontWeight.w600,
                      fontSize: isSmallScreen ? 16 : 18,
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ),
              ],
            );
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list_rounded, color: Colors.black54),
            onPressed: _showFilterDialog,
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _recommendationStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return _buildEmptyState();
          }

          final doc = snapshot.data!.docs.first.data();
          final plan = (doc['planSummary'] ?? {}) as Map<String, dynamic>;
          final meals = (doc['meals'] ?? []) as List<dynamic>;

          final filteredMeals = _selectedFilter == 'all'
              ? meals
              : meals
                    .where(
                      (m) =>
                          ((m as Map<String, dynamic>)['category'] ?? '')
                              .toString() ==
                          _selectedFilter,
                    )
                    .toList();

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _buildPlanHeader(plan),
                const SizedBox(height: 16),
                if (filteredMeals.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16.0),
                    child: Text(
                      "No meals in this category yet.",
                      style: GoogleFonts.inter(
                        color: Colors.grey[600],
                        fontSize: 13,
                      ),
                    ),
                  )
                else
                  ...filteredMeals.map(
                    (meal) => _MealCard(meal: (meal as Map<String, dynamic>)),
                  ),
                const SizedBox(height: 16),
                _buildAlternativeSuggestions(),
                const SizedBox(height: 100),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 2),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.no_food_rounded, size: 60, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              "No recommendations yet",
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Once your doctor or AI generates meal plans, they'll appear here.",
              style: GoogleFonts.inter(color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlanHeader(Map<String, dynamic> plan) {
    final calories = plan['calories'] ?? 0;
    final protein = plan['protein_g'] ?? 0;
    final carbs = plan['carbs_g'] ?? 0;
    final completion = (plan['completion'] ?? 0.0) as num;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF3B82F6), Color(0xFF7C3AED)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Today's Nutrition Plan",
            style: GoogleFonts.inter(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final isSmallScreen = constraints.maxWidth < 360;
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _PlanStat(
                    value: calories.toString(),
                    label: 'Calories',
                    isSmall: isSmallScreen,
                  ),
                  _PlanStat(
                    value: '${protein}g',
                    label: 'Protein',
                    isSmall: isSmallScreen,
                  ),
                  _PlanStat(
                    value: '${carbs}g',
                    label: 'Carbs',
                    isSmall: isSmallScreen,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: completion.toDouble().clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: Colors.white.withOpacity(0.3),
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            "${(completion * 100).round()}% of daily target completed",
            style: GoogleFonts.inter(
              color: Colors.white.withOpacity(0.9),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlternativeSuggestions() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.lightbulb, color: Color(0xFFFACC15)),
              SizedBox(width: 6),
              Text(
                "Alternative Suggestions",
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            "Based on your preferences, you might also like:",
            style: TextStyle(color: Colors.black54, fontSize: 13),
          ),
          const SizedBox(height: 12),
          const _SuggestionTile(
            iconBg: Color(0xFF22C55E),
            icon: Icons.eco_rounded,
            title: "Quinoa Salad Bowl",
            subtitle: "High protein, low glycemic index",
          ),
          const SizedBox(height: 8),
          const _SuggestionTile(
            iconBg: Color(0xFFF97316),
            icon: Icons.ramen_dining_rounded,
            title: "Lentil Soup",
            subtitle: "Rich in fiber and plant protein",
          ),
        ],
      ),
    );
  }

  void _showFilterDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) {
        final filters = ['all', 'breakfast', 'lunch', 'dinner', 'snacks'];
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Filter Meals',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                children: filters.map((f) {
                  final isActive = _selectedFilter == f;
                  return ChoiceChip(
                    label: Text(
                      f[0].toUpperCase() + f.substring(1),
                      style: TextStyle(
                        color: isActive ? Colors.white : Colors.black87,
                      ),
                    ),
                    selected: isActive,
                    selectedColor: const Color(0xFF22C55E),
                    onSelected: (_) {
                      setState(() => _selectedFilter = f);
                      Navigator.pop(context);
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }
}

class _PlanStat extends StatelessWidget {
  final String value;
  final String label;
  final bool isSmall;

  const _PlanStat({
    required this.value,
    required this.label,
    this.isSmall = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: GoogleFonts.inter(
            color: Colors.white,
            fontSize: isSmall ? 16 : 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.inter(
            color: Colors.white.withOpacity(0.9),
            fontSize: isSmall ? 11 : 12,
          ),
        ),
      ],
    );
  }
}

class _MealCard extends StatefulWidget {
  final Map<String, dynamic> meal;
  const _MealCard({required this.meal});

  @override
  State<_MealCard> createState() => _MealCardState();
}

class _MealCardState extends State<_MealCard> {
  bool _showWhy = false;
  bool _liked = false;
  bool _disliked = false;

  @override
  Widget build(BuildContext context) {
    final m = widget.meal;
    final category = (m['category'] ?? '').toString();
    final title = (m['title'] ?? 'Meal').toString();
    final calories = (m['calories'] ?? 0).toString();
    final protein = (m['protein_g'] ?? 0).toString();
    final carbs = (m['carbs_g'] ?? 0).toString();
    final why = (m['why'] ?? '').toString();
    final macros =
        (m['macros_pct'] ?? {'protein': 30, 'carbs': 50, 'fats': 20})
            as Map<String, dynamic>;

    final categoryLabel = category.isNotEmpty
        ? category[0].toUpperCase() + category.substring(1)
        : 'Meal';

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Removed image placeholder
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      categoryLabel,
                      style: GoogleFonts.inter(
                        color: Colors.grey[700],
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final isSmallScreen = constraints.maxWidth < 340;
                        return Wrap(
                          spacing: isSmallScreen ? 6 : 8,
                          runSpacing: 4,
                          children: [
                            _smallIconText(
                              Icons.local_fire_department,
                              "$calories cal",
                              isSmall: isSmallScreen,
                            ),
                            _smallIconText(
                              Icons.fitness_center,
                              "$protein g protein",
                              isSmall: isSmallScreen,
                            ),
                            _smallIconText(
                              Icons.bakery_dining,
                              "$carbs g carbs",
                              isSmall: isSmallScreen,
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Macros
          _macroBar("Protein", (macros['protein'] ?? 30) as num, Colors.blue),
          _macroBar("Carbs", (macros['carbs'] ?? 50) as num, Colors.green),
          _macroBar("Fats", (macros['fats'] ?? 20) as num, Colors.amber),
          const SizedBox(height: 8),

          // Why recommended
          GestureDetector(
            onTap: () => setState(() => _showWhy = !_showWhy),
            child: Row(
              children: [
                Icon(
                  _showWhy
                      ? Icons.expand_less_rounded
                      : Icons.expand_more_rounded,
                  color: Colors.blue,
                  size: 18,
                ),
                const SizedBox(width: 4),
                Text(
                  "Why recommended?",
                  style: GoogleFonts.inter(
                    color: Colors.blue,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 300),
            crossFadeState: _showWhy
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild: const SizedBox.shrink(),
            secondChild: Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.lightbulb_rounded,
                    color: Colors.amber,
                    size: 18,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      why,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: const Color(0xFF1E3A8A),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Like/Dislike + Add button (fixed overflow)
          LayoutBuilder(
            builder: (context, constraints) {
              final isSmallScreen = constraints.maxWidth < 350;

              if (isSmallScreen) {
                // Stacked layout for small screens
                return Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _likeButton(
                            label: "Like",
                            color: const Color(0xFF22C55E),
                            active: _liked,
                            icon: Icons.thumb_up,
                            onTap: () => setState(() {
                              _liked = true;
                              _disliked = false;
                            }),
                            isSmall: true,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _likeButton(
                            label: "Dislike",
                            color: const Color(0xFFEF4444),
                            active: _disliked,
                            icon: Icons.thumb_down,
                            onTap: () => setState(() {
                              _disliked = true;
                              _liked = false;
                            }),
                            isSmall: true,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      height: 36,
                      child: ElevatedButton.icon(
                        onPressed: () {},
                        icon: const Icon(Icons.add, size: 16),
                        label: const Text("Add to Plan"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF3B82F6),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              } else {
                // Horizontal layout for larger screens
                return Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Expanded(
                            child: _likeButton(
                              label: "Like",
                              color: const Color(0xFF22C55E),
                              active: _liked,
                              icon: Icons.thumb_up,
                              onTap: () => setState(() {
                                _liked = true;
                                _disliked = false;
                              }),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _likeButton(
                              label: "Dislike",
                              color: const Color(0xFFEF4444),
                              active: _disliked,
                              icon: Icons.thumb_down,
                              onTap: () => setState(() {
                                _disliked = true;
                                _liked = false;
                              }),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 36,
                      child: ElevatedButton.icon(
                        onPressed: () {},
                        icon: const Icon(Icons.add, size: 16),
                        label: const Text("Add"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF3B82F6),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _smallIconText(IconData icon, String text, {bool isSmall = false}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: isSmall ? 12 : 14, color: Colors.grey[600]),
        const SizedBox(width: 2),
        Text(
          text,
          style: GoogleFonts.inter(
            color: Colors.grey[700],
            fontSize: isSmall ? 10 : 12,
          ),
        ),
      ],
    );
  }

  Widget _macroBar(String label, num value, Color color) {
    final val = value.clamp(0, 100);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 50,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: val / 100,
                color: color,
                backgroundColor: const Color(0xFFE5E7EB),
                minHeight: 6,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text("${val.toInt()}%", style: const TextStyle(fontSize: 11)),
        ],
      ),
    );
  }

  Widget _likeButton({
    required String label,
    required Color color,
    required bool active,
    required IconData icon,
    required VoidCallback onTap,
    bool isSmall = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: isSmall ? 6 : 10,
          vertical: isSmall ? 8 : 6,
        ),
        decoration: BoxDecoration(
          color: active ? color.withOpacity(0.15) : const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(active ? 0.6 : 0.2)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: isSmall ? 12 : 14),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w500,
                fontSize: isSmall ? 11 : 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SuggestionTile extends StatelessWidget {
  final Color iconBg;
  final IconData icon;
  final String title;
  final String subtitle;

  const _SuggestionTile({
    required this.iconBg,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Coming soon'))),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF9FAFB),
          borderRadius: BorderRadius.circular(12),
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
              child: Icon(icon, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: GoogleFonts.inter(
                      color: Colors.grey[600],
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.blue),
          ],
        ),
      ),
    );
  }
}
