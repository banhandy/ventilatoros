import 'package:flutter/material.dart';
import 'package:flutterappventilator/constants.dart';

class LogCard extends StatelessWidget {
  final String log;
  final DateTime date;

  const LogCard({
    super.key,
    required this.date,
    required this.log,
  });

  String generateMonth(int month) {
    const months = <String>[
      '',
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MAY',
      'JUN',
      'JUL',
      'AUG',
      'SEP',
      'OCT',
      'NOV',
      'DEC',
    ];
    return (month >= 1 && month <= 12) ? months[month] : '';
  }

  @override
  Widget build(BuildContext context) {
    final hh = date.hour.toString().padLeft(2, '0');
    final mm = date.minute.toString().padLeft(2, '0');
    final ss = date.second.toString().padLeft(2, '0');

    return Card(
      elevation: 1.0,
      margin: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 6.0),
      child: Container(
        decoration: const BoxDecoration(color: kPrimaryColor),
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 10.0, vertical: 5.0),
          leading: Container(
            padding: const EdgeInsets.only(right: 10.0),
            decoration: kBoxBorderOneSide,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  '${date.day} ${generateMonth(date.month)}',
                  style: const TextStyle(fontSize: 18.0),
                ),
                Text(
                  date.year.toString(),
                  style: const TextStyle(fontSize: 18.0),
                ),
              ],
            ),
          ),
          title: Text(
            log,
            style: const TextStyle(fontSize: 18.0),
          ),
          subtitle: Text(
            '$hh:$mm:$ss',
            style: const TextStyle(fontSize: 16.0),
          ),
        ),
      ),
    );
  }
}
