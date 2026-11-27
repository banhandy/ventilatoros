import 'package:flutter/material.dart';
import 'package:flutterappventilator/dtmodel.dart';

class RangeValuePickerDialog extends StatefulWidget {
  final MinMaxData minMaxData;
  final String title;
  final double minValue;
  final double maxValue;
  final String unit;
  final Color bgColor;
  final Color btnColor;
  final bool unitFront;
  final bool isDecimal;
  final double division;

  const RangeValuePickerDialog({
    super.key,
    required this.minMaxData,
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
  State<RangeValuePickerDialog> createState() => _RangeValuePickerDialogState();
}

class _RangeValuePickerDialogState extends State<RangeValuePickerDialog> {
  late MinMaxData _minMaxData;

  @override
  void initState() {
    super.initState();
    final minClamped =
        widget.minMaxData.min.clamp(widget.minValue, widget.maxValue).toDouble();
    final maxClamped =
        widget.minMaxData.max.clamp(minClamped, widget.maxValue).toDouble();
    _minMaxData = MinMaxData(min: minClamped, max: maxClamped);
  }

  Text _formatBound(double value) {
    final String valueStr =
        widget.isDecimal ? value.toStringAsFixed(1) : value.toInt().toString();
    final String text =
        widget.unitFront ? '${widget.unit} $valueStr' : '$valueStr ${widget.unit}';
    return Text(
      text,
      style: const TextStyle(fontSize: 28.0),
      textAlign: TextAlign.center,
    );
  }

  @override
  Widget build(BuildContext context) {
    final double step = widget.division != 1
        ? widget.division
        : (widget.isDecimal ? 0.1 : 1.0);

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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                _formatBound(_minMaxData.min),
                const SizedBox(width: 24.0),
                _formatBound(_minMaxData.max),
              ],
            ),
            const SizedBox(height: 10.0),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const SizedBox(width: 10.0),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _minMaxData.min = (_minMaxData.min - step)
                          .clamp(widget.minValue, _minMaxData.max)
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
                      rangeThumbShape:
                          RoundRangeSliderThumbShape(enabledThumbRadius: 15.0),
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
                      child: RangeSlider(
                        min: widget.minValue,
                        max: widget.maxValue,
                        values: RangeValues(
                          _minMaxData.min
                              .clamp(widget.minValue, widget.maxValue)
                              .toDouble(),
                          _minMaxData.max
                              .clamp(widget.minValue, widget.maxValue)
                              .toDouble(),
                        ),
                        onChanged: (rangeValue) {
                          setState(() {
                            _minMaxData.min = rangeValue.start;
                            _minMaxData.max = rangeValue.end;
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
                      _minMaxData.max = (_minMaxData.max + step)
                          .clamp(_minMaxData.min, widget.maxValue)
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
                Navigator.pop(context, _minMaxData);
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
