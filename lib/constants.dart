import 'package:flutter/material.dart';

const Color kSecondaryColor = Color.fromRGBO(64, 75, 96, .9);
const Color kPrimaryColor = Color.fromRGBO(58, 66, 86, 1.0);
const Color kAccentColor = Colors.redAccent;

const BoxDecoration kBoxBorderOneSide = BoxDecoration(
  border: Border(right: BorderSide(width: 1.0, color: Colors.white24)),
);

int kLineSegment = 4;
int kMaxHeight = 250;
int kMinHeight = 130;
int kDataWidth = 150;
int kXSegment = 3;
double kVtIBW = 8;

String kVentSeries = 'V-900-SE AHR';
String kSerialNumber = 'S/N : 00001';

class InfoIdle {
  static bool bdelay = false;
}

class InfoPage {
  static bool bInfo = false;
  static int iStart = 0;
  static int iStartDB = 0;
  static int iEnd = 0;
  static int iLength = 150;
  static String startDate = '';
}

class LogPage {
  static int iStart = 0;
  static int iLength = 50;
  static int iTotalData = 0;
}
