import 'package:flutter/material.dart';

class ConfirmDialog extends StatefulWidget {
  final String title;
  final Widget childWidget;
  final Color bgColor;
  final Color btnYesColor;
  final Color btnNoColor;

  const ConfirmDialog({
    super.key,
    required this.title,
    required this.childWidget,
    required this.bgColor,
    required this.btnNoColor,
    required this.btnYesColor,
  });

  @override
  State<ConfirmDialog> createState() => _ConfirmDialogState();
}

class _ConfirmDialogState extends State<ConfirmDialog> {
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.title,
        style: const TextStyle(fontSize: 28.0),
        textAlign: TextAlign.center,
      ),
      backgroundColor: widget.bgColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(10.0)),
      ),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          widget.childWidget,
          const SizedBox(height: 20.0),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: <Widget>[
              Expanded(
                child: MaterialButton(
                  height: 50.0,
                  elevation: 2.0,
                  color: widget.btnYesColor,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(Radius.circular(10.0)),
                  ),
                  onPressed: () {
                    Navigator.pop(context, true);
                  },
                  child: const Text(
                    'YES',
                    style: TextStyle(fontSize: 20.0),
                  ),
                ),
              ),
              const SizedBox(width: 30.0),
              Expanded(
                child: MaterialButton(
                  height: 50.0,
                  elevation: 2.0,
                  color: widget.btnNoColor,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(Radius.circular(10.0)),
                  ),
                  onPressed: () {
                    Navigator.pop(context, false);
                  },
                  child: const Text(
                    'NO',
                    style: TextStyle(fontSize: 20.0),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
