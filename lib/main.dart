import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:flutterappventilator/constants.dart';
import 'package:flutterappventilator/screen/monitor.dart';
import 'package:flutterappventilator/screen/patientdetails.dart';
import 'package:flutterappventilator/screen/ventselection.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Zenmed+ Ventilator',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        primaryColor: kPrimaryColor,
        scaffoldBackgroundColor: kPrimaryColor,
        colorScheme: const ColorScheme.dark(
          primary: kPrimaryColor,
          secondary: kAccentColor,
          surface: kSecondaryColor,
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(foregroundColor: Colors.white),
        ),
      ),
      initialRoute: PatientDetailsPage.id,
      routes: <String, WidgetBuilder>{
        PatientDetailsPage.id: (context) => const PatientDetailsPage(),
        VentSelectionPage.id: (context) => const VentSelectionPage(),
      },
      onGenerateRoute: (settings) {
        if (settings.name == MonitorPage.id) {
          final bool isDemoArg = settings.arguments == true || kIsWeb;
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => MonitorPage(isDemo: isDemoArg),
          );
        }
        return null;
      },
    );
  }
}
