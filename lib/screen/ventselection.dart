import 'package:flutter/material.dart';
import 'package:flutterappventilator/screen/patientdetails.dart';

/// Tabbed setup screen alias kept for backward-compatible route references.
class VentSelectionPage extends StatelessWidget {
  static const String id = 'Vent Selection Page';

  const VentSelectionPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const PatientDetailsPage();
  }
}
