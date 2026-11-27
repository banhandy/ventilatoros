import 'package:flutter/material.dart';

class InfoBox extends StatelessWidget {
  final String upperText;
  final String lowerText;
  final double value;
  final Color bgColor;
  final bool isInteger;
  final bool frontUnit;
  final VoidCallback? onPress;

  final double _upperTextSize = 26.0;
  final double _lowerTextSize = 18.0;

  const InfoBox({
    super.key,
    required this.value,
    required this.upperText,
    required this.lowerText,
    required this.bgColor,
    required this.isInteger,
    this.frontUnit = false,
    this.onPress,
  });

  @override
  Widget build(BuildContext context) {
    final String formatted =
        isInteger ? value.toStringAsFixed(0) : value.toStringAsFixed(1);
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(2.0),
        child: Material(
          elevation: 1.0,
          color: bgColor,
          borderRadius: BorderRadius.circular(5.0),
          child: InkWell(
            borderRadius: BorderRadius.circular(5.0),
            onTap: onPress,
            child: Center(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.0),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: <Widget>[
                      Text(
                        upperText,
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: _upperTextSize),
                      ),
                      const SizedBox(height: 4.0),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: frontUnit
                            ? <Widget>[
                                Text(
                                  lowerText,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: _lowerTextSize),
                                ),
                                const SizedBox(width: 8.0),
                                Text(
                                  formatted,
                                  style: const TextStyle(fontSize: 36.0),
                                ),
                              ]
                            : <Widget>[
                                Text(
                                  formatted,
                                  style: const TextStyle(fontSize: 36.0),
                                ),
                                const SizedBox(width: 8.0),
                                Text(
                                  lowerText,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: _lowerTextSize),
                                ),
                              ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
