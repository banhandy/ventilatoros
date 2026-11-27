import 'package:flutter/material.dart';

class ReusableButton extends StatelessWidget {
  final VoidCallback? onPress;
  final String title;
  final Color btnColor;
  final double? height;

  const ReusableButton({
    super.key,
    required this.title,
    this.onPress,
    required this.btnColor,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPress,
      child: Container(
        height: height,
        margin: const EdgeInsets.all(10.0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10.0),
          color: btnColor,
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Colors.black54,
              blurRadius: 5.0,
              spreadRadius: 0.0,
              offset: Offset(2.0, 2.0),
            ),
          ],
        ),
        child: Center(
          child: Text(
            title,
            style: const TextStyle(fontSize: 30.0),
          ),
        ),
      ),
    );
  }
}
