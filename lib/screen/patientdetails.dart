import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutterappventilator/component/reusablecard.dart';
import 'package:flutterappventilator/component/valuepickerdialog.dart';
import 'package:flutterappventilator/constants.dart';
import 'package:flutterappventilator/screen/monitor.dart';
import 'package:flutterappventilator/ventilator.dart';

class PatientDetailsPage extends StatefulWidget {
  static const String id = 'Patient Details';

  const PatientDetailsPage({super.key});

  @override
  State<PatientDetailsPage> createState() => _PatientDetailsPageState();
}

class _PatientDetailsPageState extends State<PatientDetailsPage> {
  DateTime selectedDate = DateTime(1990, 1, 1);
  final Color inactiveColor = kSecondaryColor;
  final Color activeColor = kAccentColor;
  String patientName = 'Demo Patient';
  int patientHeight = 170;
  String patientGender = Ventilator.genderMale;

  final double _fontSize = 24.0;
  String ventType = Ventilator.modeCMV;
  String patientType = Ventilator.optionAdult;
  late final TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: patientName);
    if (!kIsWeb) {
      try {
        SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
        SystemChrome.setPreferredOrientations(<DeviceOrientation>[
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]);
      } catch (_) {
        // Ignore platform orientation errors in widget tests.
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<DateTime> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(1910, 1),
      lastDate: DateTime.now(),
    );

    if (picked != null && picked != selectedDate) {
      setState(() {
        selectedDate = picked;
      });
    }
    return selectedDate;
  }

  Future<int?> _showValuePickerDialogInt(
    String title,
    int value,
    String unit,
    Color bgColor,
    Color btnColor,
    bool unitFront,
  ) async {
    final double? selectedValue = await showDialog<double>(
      context: context,
      builder: (context) => ValuePickerDialog(
        initialValue: value.toDouble(),
        minValue: kMinHeight.toDouble(),
        maxValue: kMaxHeight.toDouble(),
        title: title,
        unit: unit,
        bgColor: bgColor,
        btnColor: btnColor,
        unitFront: unitFront,
      ),
    );

    return selectedValue?.toInt();
  }

  Future<void> _saveAndLaunch({required bool isDemo}) async {
    final effectiveName =
        patientName.trim().isEmpty ? 'Demo Patient' : patientName.trim();
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('ventType', ventType);
    await prefs.setString('patientType', patientType);
    await prefs.setString('patientName', effectiveName);
    await prefs.setInt('patientHeight', patientHeight);
    await prefs.setString('birthdate', selectedDate.toIso8601String());
    await prefs.setString('patientGender', patientGender);

    if (!mounted) return;
    await Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(
        builder: (_) => MonitorPage(isDemo: isDemo),
      ),
    );
  }

  Future<void> _handleHardwareConnect() async {
    if (kIsWeb) {
      final bool? launchDemo = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: kSecondaryColor,
          title: const Text('USB Serial Requires Android Tablet'),
          content: const Text(
            'Direct USB OTG communication with the Zenmed 900 SE AHR hardware is available on Android tablets.\n\nWould you like to launch the interactive Demo Mode instead?',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amber.shade700,
                foregroundColor: Colors.black,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Launch Demo Mode'),
            ),
          ],
        ),
      );
      if (launchDemo == true) {
        await _saveAndLaunch(isDemo: true);
      }
      return;
    }

    await _saveAndLaunch(isDemo: false);
  }

  AppBar _generateHeaderWithTab() {
    return AppBar(
      backgroundColor: kPrimaryColor,
      toolbarHeight: 72.0,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Hero(
            tag: 'logo',
            child: Image.asset(
              'images/logo.png',
              height: 40.0,
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(width: 12.0),
          const Text(
            'Ventilator',
            style: TextStyle(fontSize: 22.0, fontWeight: FontWeight.w600),
          ),
        ],
      ),
      actions: <Widget>[
        Padding(
          padding: const EdgeInsets.only(right: 16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(
                kVentSeries,
                style: const TextStyle(fontSize: 20.0),
              ),
              Text(
                kSerialNumber,
                style: const TextStyle(fontSize: 13.0, color: Colors.white70),
              ),
            ],
          ),
        ),
      ],
      bottom: TabBar(
        indicatorColor: kAccentColor,
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white70,
        tabs: <Widget>[
          Tab(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                const FaIcon(FontAwesomeIcons.userInjured, size: 22.0),
                const SizedBox(width: 10.0),
                Flexible(
                  child: Text(
                    'Patient Details',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: _fontSize * 0.85),
                  ),
                ),
              ],
            ),
          ),
          Tab(
            child: Center(
              child: Text(
                'Mode : $ventType - $patientType',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: _fontSize * 0.85),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return SizedBox(
      height: 58.0,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amber.shade700,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.0),
                ),
              ),
              icon: const Icon(Icons.play_circle_fill, size: 26.0),
              label: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'Launch Demo Mode',
                  style: TextStyle(
                    fontSize: _fontSize * 0.9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              onPressed: () => _saveAndLaunch(isDemo: true),
            ),
          ),
          const SizedBox(width: 12.0),
          Expanded(
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: kAccentColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.0),
                ),
              ),
              icon: const Icon(Icons.usb, size: 26.0),
              label: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  kIsWeb
                      ? 'Connect To Machine (Android)'
                      : 'Connect To Machine',
                  style: TextStyle(
                    fontSize: _fontSize * 0.9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              onPressed: _handleHardwareConnect,
            ),
          ),
        ],
      ),
    );
  }

  Widget _modeCard(String modeLabel) {
    return Expanded(
      child: ReusableCard(
        colour: ventType == modeLabel ? activeColor : inactiveColor,
        cardChild: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                modeLabel,
                style: TextStyle(fontSize: _fontSize),
              ),
            ),
          ),
        ),
        onPress: () {
          setState(() {
            ventType = modeLabel;
          });
        },
      ),
    );
  }

  Widget _generateVentMode() {
    return Padding(
      padding: const EdgeInsets.all(12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'Ventilator Option',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: _fontSize),
          ),
          const SizedBox(height: 6.0),
          Expanded(
            flex: 2,
            child: Row(
              children: <Widget>[
                Expanded(
                  child: ReusableCard(
                    colour: patientType == Ventilator.optionAdult
                        ? activeColor
                        : inactiveColor,
                    cardChild: Center(
                      child: Text(
                        Ventilator.optionAdult,
                        style: TextStyle(fontSize: _fontSize),
                      ),
                    ),
                    onPress: () {
                      setState(() {
                        patientType = Ventilator.optionAdult;
                      });
                    },
                  ),
                ),
                Expanded(
                  child: ReusableCard(
                    colour: patientType == Ventilator.optionPediatric
                        ? activeColor
                        : inactiveColor,
                    cardChild: Center(
                      child: Text(
                        Ventilator.optionPediatric,
                        style: TextStyle(fontSize: _fontSize),
                      ),
                    ),
                    onPress: () {
                      setState(() {
                        patientType = Ventilator.optionPediatric;
                      });
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6.0),
          Text(
            'Ventilator Mode',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: _fontSize),
          ),
          const SizedBox(height: 6.0),
          Expanded(
            flex: 3,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  flex: 2,
                  child: Center(
                    child: Text(
                      'Volume Cycle',
                      style: TextStyle(fontSize: _fontSize * 0.9),
                    ),
                  ),
                ),
                const Spacer(flex: 2),
                _modeCard(Ventilator.modeCMV),
                _modeCard(Ventilator.modeSIMV),
                _modeCard(Ventilator.modeSCMV),
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  flex: 2,
                  child: Center(
                    child: Text(
                      'Pressure Cycle',
                      style: TextStyle(fontSize: _fontSize * 0.9),
                    ),
                  ),
                ),
                _modeCard(Ventilator.modePSV),
                _modeCard(Ventilator.modePCMV),
                _modeCard(Ventilator.modeSpontaneous),
                _modeCard(Ventilator.modePSIMV),
                _modeCard(Ventilator.modeCPAP),
              ],
            ),
          ),
          const SizedBox(height: 10.0),
          _buildActionButtons(),
        ],
      ),
    );
  }

  Widget _generatePatientDetails() {
    return Padding(
      padding: const EdgeInsets.all(12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Patient',
                    style: TextStyle(fontSize: _fontSize),
                  ),
                ),
                const SizedBox(width: 10.0),
                Expanded(
                  child: TextField(
                    controller: _nameController,
                    onChanged: (value) {
                      patientName = value;
                    },
                    style: TextStyle(fontSize: _fontSize),
                    decoration: const InputDecoration(
                      hintText: 'Enter patient name',
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Height',
                    style: TextStyle(fontSize: _fontSize),
                  ),
                ),
                const SizedBox(width: 10.0),
                Expanded(
                  child: InkWell(
                    onTap: () async {
                      final int? selectedValue = await _showValuePickerDialogInt(
                        'Select Height',
                        patientHeight,
                        'cm',
                        kSecondaryColor,
                        kAccentColor,
                        false,
                      );
                      if (selectedValue != null) {
                        setState(() {
                          patientHeight = selectedValue;
                        });
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8.0),
                      child: Text(
                        '${patientHeight.toStringAsFixed(0)} cm',
                        style: TextStyle(fontSize: _fontSize),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Birth Date',
                    style: TextStyle(fontSize: _fontSize),
                  ),
                ),
                const SizedBox(width: 10.0),
                Expanded(
                  child: InkWell(
                    onTap: () => _selectDate(context),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8.0),
                      child: Text(
                        '${selectedDate.toLocal()}'.split(' ')[0],
                        style: TextStyle(fontSize: _fontSize),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Text(
            'Gender',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: _fontSize),
          ),
          const SizedBox(height: 4.0),
          Expanded(
            child: Row(
              children: <Widget>[
                Expanded(
                  child: ReusableCard(
                    colour: patientGender == Ventilator.genderMale
                        ? activeColor
                        : inactiveColor,
                    cardChild: Center(
                      child: Text(
                        Ventilator.genderMale,
                        style: TextStyle(fontSize: _fontSize),
                      ),
                    ),
                    onPress: () {
                      setState(() {
                        patientGender = Ventilator.genderMale;
                      });
                    },
                  ),
                ),
                Expanded(
                  child: ReusableCard(
                    colour: patientGender == Ventilator.genderFemale
                        ? activeColor
                        : inactiveColor,
                    cardChild: Center(
                      child: Text(
                        Ventilator.genderFemale,
                        style: TextStyle(fontSize: _fontSize),
                      ),
                    ),
                    onPress: () {
                      setState(() {
                        patientGender = Ventilator.genderFemale;
                      });
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12.0),
          _buildActionButtons(),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: _generateHeaderWithTab(),
        body: SafeArea(
          child: TabBarView(
            children: <Widget>[
              _generatePatientDetails(),
              _generateVentMode(),
            ],
          ),
        ),
      ),
    );
  }
}
