import 'package:flutter/material.dart';

class ValuePickerDialog extends StatefulWidget {
  final double initialValue;
  final String title;
  final double minValue;
  final double maxValue;
  final String unit;
  final Color bgColor;
  final Color btnColor;
  final bool unitFront;
  final bool isDecimal;
  final double division;

  const ValuePickerDialog({
    super.key,
    required this.initialValue,
    required this.title,
    required this.minValue,
    required this.maxValue,
    required this.unit,
    required this.bgColor,
    required this.btnColor,
    this.unitFront = false,
    this.isDecimal = false,
    this.division = 1,
  });

  @override
  State<ValuePickerDialog> createState() => _ValuePickerDialogState();
}

class _ValuePickerDialogState extends State<ValuePickerDialog> {
  late double _selectedValue;

  @override
  void initState() {
    super.initState();
    _selectedValue =
        widget.initialValue.clamp(widget.minValue, widget.maxValue).toDouble();
  }

  Text _buildValueDisplay() {
    final String valueStr = widget.isDecimal
        ? _selectedValue.toStringAsFixed(1)
        : _selectedValue.toInt().toString();
    final String text =
        widget.unitFront ? '${widget.unit} $valueStr' : '$valueStr ${widget.unit}';
    return Text(
      text,
      style: const TextStyle(fontSize: 30.0),
      textAlign: TextAlign.center,
    );
  }

  @override
  Widget build(BuildContext context) {
    final double step = widget.division != 1
        ? widget.division
        : (widget.isDecimal ? 0.1 : 1.0);
    final int divisions =
        ((widget.maxValue - widget.minValue) / widget.division)
            .round()
            .clamp(1, 1000);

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
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            _buildValueDisplay(),
            const SizedBox(height: 10.0),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const SizedBox(width: 10.0),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedValue = (_selectedValue - step)
                          .clamp(widget.minValue, widget.maxValue)
                          .toDouble();
                    });
                  },
                  child: Text(
                    widget.minValue.toInt().toString(),
                    style: const TextStyle(fontSize: 26.0),
                  ),
                ),
                const SizedBox(width: 10.0),
                Flexible(
                  child: SliderTheme(
                    data: const SliderThemeData(
                      thumbShape: RoundSliderThumbShape(enabledThumbRadius: 15.0),
                      thumbColor: Color(0xFFEB1555),
                      activeTrackColor: Colors.white,
                      overlayColor: Color(0x29EB1555),
                      inactiveTrackColor: Color(0xFF8D8E98),
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: 220.0,
                        maxWidth: 400.0,
                      ),
                      child: Slider(
                        divisions: divisions,
                        value: _selectedValue
                            .clamp(widget.minValue, widget.maxValue)
                            .toDouble(),
                        min: widget.minValue,
                        max: widget.maxValue,
                        onChanged: (value) {
                          setState(() {
                            _selectedValue = value;
                          });
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10.0),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedValue = (_selectedValue + step)
                          .clamp(widget.minValue, widget.maxValue)
                          .toDouble();
                    });
                  },
                  child: Text(
                    widget.maxValue.toInt().toString(),
                    style: const TextStyle(fontSize: 26.0),
                  ),
                ),
                const SizedBox(width: 10.0),
              ],
            ),
            const SizedBox(height: 20.0),
            MaterialButton(
              height: 50.0,
              elevation: 2.0,
              color: widget.btnColor,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(10.0)),
              ),
              onPressed: () {
                Navigator.pop(context, _selectedValue);
              },
              child: const Text(
                'DONE',
                style: TextStyle(fontSize: 20.0),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
