import 'package:flutter/material.dart';
import 'package:flutterappventilator/constants.dart';
import 'package:flutterappventilator/dtmodel.dart';

class SimpleGraph extends StatefulWidget {
  final double maxY;
  final double minY;
  final double minX;
  final double maxX;
  final int totalSegmentY;
  final List<GraphXYData> dataSet;
  final Color backgroundColor;
  final Color lineColor;
  final Color segmentYColor;

  const SimpleGraph({
    super.key,
    this.minY = 0.0,
    this.maxY = 1.0,
    this.maxX = 1.0,
    this.minX = 0.0,
    required this.dataSet,
    this.totalSegmentY = 5,
    this.backgroundColor = Colors.black,
    this.segmentYColor = Colors.white,
    this.lineColor = Colors.redAccent,
  });

  @override
  State<SimpleGraph> createState() => _SimpleGraphState();
}

class _SimpleGraphState extends State<SimpleGraph> {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      color: widget.backgroundColor,
      child: ClipRect(
        child: CustomPaint(
          painter: Graphic(
            maxYData: widget.maxY * 1.2,
            minYData: widget.minY * 1.2,
            maxXData: widget.maxX * 1.2,
            minXData: widget.minX * 1.2,
            countLine: widget.totalSegmentY,
            dataSet: widget.dataSet,
            bgColor: widget.backgroundColor,
            lineColor: widget.lineColor,
            helperLineColor: widget.segmentYColor,
          ),
        ),
      ),
    );
  }
}

class Graphic extends CustomPainter {
  final double minYData;
  final double maxYData;
  final double minXData;
  final double maxXData;
  final int countLine;
  final List<GraphXYData> dataSet;
  final Color bgColor;
  final Color helperLineColor;
  final Color lineColor;

  Graphic({
    required this.minYData,
    required this.maxYData,
    required this.minXData,
    required this.maxXData,
    required this.dataSet,
    required this.countLine,
    required this.bgColor,
    required this.helperLineColor,
    required this.lineColor,
  });

  double _maxDataY = 1.0;
  double _maxDataX = 1.0;
  double _maxRangeY = 1.0;
  int _numberLine = 1;
  double _drawRatioY = 1.0;
  double _drawRatioX = 1.0;
  double _maxRangeX = 1.0;
  int _numberSeperationX = 1;
  double _segmentSpaceX = 1.0;
  double _segmentSpaceY = 1.0;
  double newMinY = 0;
  double newMaxY = 0;
  double newMaxX = 0;
  double newMinX = 0;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 30 || size.height <= 30) return;

    newMaxY = maxYData;
    newMinY = minYData;
    newMaxX = maxXData;
    newMinX = minXData;

    for (int i = 0; i < dataSet.length; i++) {
      if (newMaxY < dataSet[i].y) newMaxY = dataSet[i].y;
      if (newMinY > dataSet[i].y) newMinY = dataSet[i].y;
      if (newMaxX < dataSet[i].x) newMaxX = dataSet[i].x;
      if (newMinX > dataSet[i].x) newMinX = dataSet[i].x;
    }

    _maxDataY = newMaxY - newMinY;
    if (_maxDataY <= 0) _maxDataY = 1.0;
    _maxDataX = newMaxX - newMinX;
    if (_maxDataX <= 0) _maxDataX = 1.0;

    _maxRangeY = size.height - 30;
    _numberLine = countLine > 0 ? countLine : 1;
    _drawRatioY = _maxDataY / _maxRangeY;
    if (_drawRatioY == 0) _drawRatioY = 1.0;

    _maxRangeX = size.width - 30;
    _drawRatioX = _maxDataX / _maxRangeX;
    if (_drawRatioX == 0) _drawRatioX = 1.0;

    _numberSeperationX = kXSegment > 0 ? kXSegment : 1;
    _segmentSpaceX = _maxRangeX / _numberSeperationX;
    _segmentSpaceY = _maxRangeY / _numberLine;

    drawArea(canvas, size);
    drawData(canvas, size);
  }

  double originConvertX(double x) => x + 30;

  double originConvertY(double y, double height) => -1 * y + (height - 30);

  void drawData(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..color = lineColor;

    final Path trace = Path();
    if (dataSet.isNotEmpty) {
      trace.moveTo(
        originConvertX((dataSet[0].x - newMinX) / _drawRatioX),
        originConvertY((dataSet[0].y - newMinY) / _drawRatioY, size.height),
      );
      for (int p = 1; p < dataSet.length; p++) {
        final double plotPoint =
            originConvertY((dataSet[p].y - newMinY) / _drawRatioY, size.height);
        final double plotPointX =
            originConvertX((dataSet[p].x - newMinX) / _drawRatioX);
        trace.lineTo(plotPointX, plotPoint);
      }
    }
    canvas.drawPath(trace, paint);
  }

  void drawArea(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..color = helperLineColor;
    canvas.drawLine(const Offset(30, 0), Offset(30, size.height - 30), paint);
    canvas.drawLine(
      Offset(30, size.height - 30),
      Offset(size.width, size.height - 30),
      paint,
    );

    for (int i = 0; i <= _numberLine; i++) {
      canvas.drawLine(
        Offset(
          originConvertX(-5.0),
          originConvertY(i * _segmentSpaceY, size.height),
        ),
        Offset(0.0, originConvertY(i * _segmentSpaceY, size.height)),
        paint,
      );
      canvas.drawLine(
        Offset(
          originConvertX(0.0),
          originConvertY(i * _segmentSpaceY, size.height),
        ),
        Offset(size.width, originConvertY(i * _segmentSpaceY, size.height)),
        paint,
      );
      final TextPainter text = TextPainter(
        text: TextSpan(
          text: ((_drawRatioY * i * _segmentSpaceY) + newMinY).toStringAsFixed(1),
          style: const TextStyle(color: Colors.white70, fontSize: 11.0),
        ),
        textDirection: TextDirection.ltr,
      )..layout(minWidth: 0, maxWidth: size.width);
      text.paint(
        canvas,
        Offset(
          originConvertX(-25.0),
          originConvertY(i * _segmentSpaceY, size.height) - 6,
        ),
      );
    }

    for (int i = 1; i <= _numberSeperationX; i++) {
      canvas.drawLine(
        Offset(
          originConvertX(i * _segmentSpaceX),
          originConvertY(0.0, size.height),
        ),
        Offset(
          originConvertX(i * _segmentSpaceX),
          originConvertY(0.0, size.height),
        ),
        paint,
      );
      final TextPainter text = TextPainter(
        text: TextSpan(
          text: ((_drawRatioX * i * _segmentSpaceX) + newMinX).toStringAsFixed(1),
          style: const TextStyle(color: Colors.white70, fontSize: 11.0),
        ),
        textDirection: TextDirection.ltr,
      )..layout(minWidth: 0, maxWidth: size.width);
      text.paint(
        canvas,
        Offset(
          originConvertX(i * _segmentSpaceX),
          originConvertY(0, size.height),
        ),
      );
    }
  }

  @override
  bool shouldRepaint(Graphic oldDelegate) {
    return oldDelegate.dataSet != dataSet;
  }
}
