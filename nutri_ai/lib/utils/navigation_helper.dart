import 'package:flutter/material.dart';
import '../screens/patient_dashboard.dart';
import '../screens/doctor_dashboard.dart';

void navigateAfterLogin(BuildContext context, String role) {
  if (role == 'patient') {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const PatientDashboard()),
    );
  } else {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const DoctorDashboard()),
    );
  }
}
