import 'package:flutter/material.dart';
import 'package:flutterappventilator/component/reusablecard.dart';

class SettingButton extends StatelessWidget {
  final Color btnColor;
  final VoidCallback? onPress;
  final VoidCallback? onLongPress;
  final String title;
  final String unit;
  final int value;
  final bool unitFront;
  final double decimalValue;
  final bool isDecimal;

  const SettingButton({
    super.key,
    required this.btnColor,
    required this.title,
    this.value = 0,
    required this.unit,
    this.onPress,
    this.unitFront = false,
    this.decimalValue = 0.0,
    this.isDecimal = false,
    this.onLongPress,
  });

  Text checkUnitFront(bool unitFront, bool isDecimal) {
    if (unitFront) {
      final String text =
          isDecimal ? '$unit $decimalValue' : '$unit $value';
      return Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 18.0),
      );
    }
    return Text(
      isDecimal ? '$decimalValue $unit' : '$value $unit',
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 18.0),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onLongPress: onLongPress,
        child: ReusableCard(
          colour: btnColor,
          cardChild: Center(
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 4.0, vertical: 2.0),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 18.0),
                    ),
                    checkUnitFront(unitFront, isDecimal),
                  ],
                ),
              ),
            ),
          ),
          onPress: onPress,
        ),
      ),
    );
  }
}
