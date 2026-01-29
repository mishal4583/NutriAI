import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  int step = 1;
  String role = 'user'; // "patient" or "doctor"

  // Step 1 fields
  final TextEditingController firstNameCtrl = TextEditingController();
  final TextEditingController lastNameCtrl = TextEditingController();
  final TextEditingController emailCtrl = TextEditingController();
  final TextEditingController passwordCtrl = TextEditingController();
  final TextEditingController password2Ctrl = TextEditingController();

  // Step 2 fields
  final TextEditingController ageCtrl = TextEditingController();
  String gender = 'male';

  // Patient-specific
  final TextEditingController heightCtrl = TextEditingController();
  final TextEditingController weightCtrl = TextEditingController();
  String condition = 'none';
  String diet = 'non-vegetarian';

  // Doctor-specific
  final TextEditingController qualificationCtrl = TextEditingController();
  final TextEditingController experienceCtrl = TextEditingController();

  bool loading = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final arg = ModalRoute.of(context)?.settings.arguments;
    if (arg is String) role = arg;
  }

  @override
  void dispose() {
    firstNameCtrl.dispose();
    lastNameCtrl.dispose();
    emailCtrl.dispose();
    passwordCtrl.dispose();
    password2Ctrl.dispose();
    ageCtrl.dispose();
    heightCtrl.dispose();
    weightCtrl.dispose();
    qualificationCtrl.dispose();
    experienceCtrl.dispose();
    super.dispose();
  }

  Future<void> completeRegistration() async {
    if (passwordCtrl.text != password2Ctrl.text) {
      showSnack('Passwords do not match');
      return;
    }
    setState(() => loading = true);
    try {
      final uid = await AuthService.registerWithEmail(
        emailCtrl.text.trim(),
        passwordCtrl.text.trim(),
      );

      final commonData = {
        'firstName': firstNameCtrl.text.trim(),
        'lastName': lastNameCtrl.text.trim(),
        'email': emailCtrl.text.trim(),
        'role': role,
        'age': int.tryParse(ageCtrl.text) ?? 25,
        'gender': gender,
        'createdAt': FieldValue.serverTimestamp(),
      };

      // Store only relevant fields per role
      if (role == 'doctor') {
        commonData.addAll({
          'qualification': qualificationCtrl.text.trim(),
          'experience': int.tryParse(experienceCtrl.text) ?? 0,
        });
      } else {
        commonData.addAll({
          'height': double.tryParse(heightCtrl.text) ?? 170.0,
          'weight': double.tryParse(weightCtrl.text) ?? 65.0,
          'conditions': condition,
          'diet': diet,
        });
      }

      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .set(commonData);
      showSnack('Account created successfully');
      Navigator.pushReplacementNamed(context, '/login');
    } catch (e) {
      showSnack('Registration failed: ${e.toString()}');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void showSnack(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  Widget stepIndicator(int n) => Container(
    width: 36,
    height: 36,
    decoration: BoxDecoration(
      color: step == n
          ? Colors.white.withOpacity(0.12)
          : Colors.white.withOpacity(0.06),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(
        color: Colors.white.withOpacity(step == n ? 0.4 : 0.18),
      ),
    ),

    child: Center(
      child: Text('$n', style: const TextStyle(color: Colors.white)),
    ),
  );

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
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withOpacity(0.12)),
                ),
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: () {
                            Navigator.pop(context);
                          },
                          icon: const Icon(
                            Icons.arrow_back,
                            color: Colors.white,
                          ),
                        ),
                        const Spacer(),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.favorite,
                          color: Color(0xFF764BA2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    const Center(
                      child: Text(
                        'Create Account',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Center(
                      child: Text(
                        'Join NutriAI for personalized health',
                        style: TextStyle(color: Colors.white70),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        stepIndicator(1),
                        stepIndicator(2),
                        stepIndicator(3),
                      ],
                    ),
                    const SizedBox(height: 18),
                    if (step == 1) buildStep1(),
                    if (step == 2) buildStep2(),
                    if (step == 3) buildStep3(),
                    const SizedBox(height: 14),
                    if (step > 1)
                      TextButton(
                        onPressed: () => setState(() => step = step - 1),
                        child: const Text(
                          'Back',
                          style: TextStyle(color: Colors.white70),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget buildStep1() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: buildTextField(
                controller: firstNameCtrl,
                hint: 'First Name',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: buildTextField(
                controller: lastNameCtrl,
                hint: 'Last Name',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        buildTextField(
          controller: emailCtrl,
          hint: 'Email',
          keyboard: TextInputType.emailAddress,
        ),
        const SizedBox(height: 12),
        buildTextField(
          controller: passwordCtrl,
          hint: 'Password',
          obscure: true,
        ),
        const SizedBox(height: 12),
        buildTextField(
          controller: password2Ctrl,
          hint: 'Confirm Password',
          obscure: true,
        ),
        const SizedBox(height: 16),
        ElevatedButton(
          onPressed: () => setState(() => step = 2),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: const Color(0xFF764BA2),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: const Text(
            'Continue',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }

  Widget buildStep2() {
    return Column(
      children: [
        buildNumberField(controller: ageCtrl, hint: 'Age'),
        const SizedBox(height: 12),
        buildDropdown(
          value: gender,
          items: const {'male': 'Male', 'female': 'Female', 'other': 'Other'},
          onChanged: (String? v) => setState(() => gender = v ?? 'male'),
          label: 'Gender',
        ),
        const SizedBox(height: 12),
        if (role == 'doctor') ...[
          buildTextField(
            controller: qualificationCtrl,
            hint: 'Qualification (e.g. MBBS, MD)',
          ),
          const SizedBox(height: 12),
          buildNumberField(
            controller: experienceCtrl,
            hint: 'Experience (Years)',
          ),
        ] else ...[
          Row(
            children: [
              Expanded(
                child: buildNumberField(
                  controller: heightCtrl,
                  hint: 'Height (cm)',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: buildNumberField(
                  controller: weightCtrl,
                  hint: 'Weight (kg)',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          buildDropdown(
            value: condition,
            items: const {
              'none': 'None',
              'diabetes': 'Diabetes',
              'hypertension': 'Hypertension',
              'cholesterol': 'High Cholesterol',
            },
            onChanged: (String? v) => setState(() => condition = v ?? 'none'),
            label: 'Conditions',
          ),
          const SizedBox(height: 12),
          buildDropdown(
            value: diet,
            items: const {
              'vegetarian': 'Vegetarian',
              'vegan': 'Vegan',
              'non-vegetarian': 'Non-Vegetarian',
            },
            onChanged: (String? v) =>
                setState(() => diet = v ?? 'non-vegetarian'),
            label: 'Dietary Preference',
          ),
        ],
        const SizedBox(height: 18),
        ElevatedButton(
          onPressed: () => setState(() => step = 3),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: const Color(0xFF764BA2),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: const Text(
            'Continue',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }

  Widget buildStep3() {
    return Column(
      children: [
        const SizedBox(height: 12),
        const Text(
          'Confirm and Complete',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        loading
            ? const CircularProgressIndicator()
            : ElevatedButton(
                onPressed: completeRegistration,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF26A69A),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Complete Registration',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
      ],
    );
  }

  Widget buildTextField({
    required TextEditingController controller,
    required String hint,
    TextInputType keyboard = TextInputType.text,
    bool obscure = false,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboard,
      obscureText: obscure,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white54),
        filled: true,
        fillColor: Colors.white.withOpacity(0.06),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
      ),
    );
  }

  Widget buildNumberField({
    required TextEditingController controller,
    required String hint,
  }) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white54),
        filled: true,
        fillColor: Colors.white.withOpacity(0.06),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
      ),
    );
  }

  Widget buildDropdown({
    required String value,
    required Map<String, String> items,
    required void Function(String?) onChanged,
    required String label,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      onChanged: onChanged,
      items: items.entries
          .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
          .toList(),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white70),
        filled: true,
        fillColor: Colors.white.withOpacity(0.04),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
      ),
      style: const TextStyle(color: Colors.white),
    );
  }
}
