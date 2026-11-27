import 'package:flutter/material.dart';

class GraphWithPointer extends StatefulWidget {
  final int index;
  final double maxY;
  final double minY;
  final int totalSegmentY;
  final List<double> dataSet;
  final Color backgroundColor;
  final Color lineColor;
  final Color segmentYColor;

  const GraphWithPointer({
    super.key,
    required this.index,
    this.minY = 1.0,
    this.maxY = 0.0,
    required this.dataSet,
    this.totalSegmentY = 5,
    this.backgroundColor = Colors.black,
    this.segmentYColor = Colors.white,
    this.lineColor = Colors.redAccent,
  });

  @override
  State<GraphWithPointer> createState() => _GraphWithPointerState();
}

class _GraphWithPointerState extends State<GraphWithPointer> {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      color: widget.backgroundColor,
      child: ClipRect(
        child: CustomPaint(
          painter: Graphic(
            index: widget.index,
            maxData: widget.maxY * 1.2,
            minData: widget.minY * 1.2,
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
  final double minData;
  final double maxData;
  final int countLine;
  final List<double> dataSet;
  final int index;
  final Color bgColor;
  final Color helperLineColor;
  final Color lineColor;

  Graphic({
    required this.index,
    required this.minData,
    required this.maxData,
    required this.dataSet,
    required this.countLine,
    required this.bgColor,
    required this.helperLineColor,
    required this.lineColor,
  });

  double _maxDataY = 1.0;
  double _maxRangeY = 1.0;
  int _numberLine = 1;
  double _drawRatioY = 1.0;
  double _maxRangeX = 1.0;
  double _numberSeperationX = 1.0;
  double _segmentSpaceX = 1.0;
  double _segmentSpaceY = 1.0;

  double newMax = 0;
  double newMin = 0;

  @override
  void paint(Canvas canvas, Size size) {
    if (dataSet.isEmpty || size.width <= 30 || size.height <= 30) return;

    newMax = maxData;
    newMin = minData;
    for (int i = 0; i < dataSet.length; i++) {
      if (newMax < dataSet[i]) newMax = dataSet[i];
      if (newMin > dataSet[i]) newMin = dataSet[i];
    }

    _maxDataY = newMax - newMin;
    if (_maxDataY <= 0) _maxDataY = 1.0;
    _maxRangeY = size.height - 30;
    _numberLine = countLine > 0 ? countLine : 1;
    _drawRatioY = _maxDataY / _maxRangeY;
    if (_drawRatioY == 0) _drawRatioY = 1.0;
    _maxRangeX = size.width - 30;
    _numberSeperationX = dataSet.length.toDouble();
    _segmentSpaceX = _maxRangeX / _numberSeperationX;
    _segmentSpaceY = _maxRangeY / _numberLine;

    drawArea(canvas, size);
    drawData2(canvas, size);
    drawData3(canvas, size);
  }

  double originConvertX(double x) => x + 30;

  double originConvertY(double y, double height) => -1 * y + (height - 30);

  void drawData3(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = lineColor;

    final Path trace = Path();
    final safeIdx = index.clamp(0, dataSet.length - 1);

    if (safeIdx + 2 < dataSet.length) {
      trace.moveTo(
        originConvertX((safeIdx + 2) * _segmentSpaceX),
        originConvertY(
          (dataSet[safeIdx + 2] - newMin) / _drawRatioY,
          size.height,
        ),
      );

      for (int p = safeIdx + 2; p < dataSet.length; p++) {
        final double plotPoint =
            originConvertY((dataSet[p] - newMin) / _drawRatioY, size.height);
        trace.lineTo(originConvertX(p.toDouble() * _segmentSpaceX), plotPoint);
      }

      canvas.drawPath(trace, paint);
    }
  }

  void drawData2(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = lineColor;

    final Path trace = Path();
    final safeIdx = index.clamp(0, dataSet.length);
    if (safeIdx <= 0) return;

    trace.moveTo(
      originConvertX(0),
      originConvertY((dataSet[0] - newMin) / _drawRatioY, size.height),
    );

    for (int p = 1; p < safeIdx; p++) {
      final double plotPoint =
          originConvertY((dataSet[p] - newMin) / _drawRatioY, size.height);
      trace.lineTo(originConvertX(p.toDouble() * _segmentSpaceX), plotPoint);
    }

    canvas.drawPath(trace, paint);
  }

  void drawArea(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..color = helperLineColor;
    final paintAccent = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = Colors.white38;

    canvas.drawLine(
      const Offset(30, 0),
      Offset(30, size.height - 30),
      paint,
    );
    canvas.drawLine(
      Offset(30, size.height - 30),
      Offset(size.width, size.height - 30),
      paint,
    );

    for (int i = 1; i < dataSet.length; i++) {
      if (i % 30 == 0) {
        canvas.drawLine(
          Offset(originConvertX(i * _segmentSpaceX), originConvertY(0.0, size.height)),
          Offset(originConvertX(i * _segmentSpaceX), originConvertY(0.0, size.height)),
          paintAccent,
        );
        final TextPainter text = TextPainter(
          text: TextSpan(
            text: (i * 100 / 1000).toStringAsFixed(0),
            style: const TextStyle(color: Colors.white70, fontSize: 11.0),
          ),
          textDirection: TextDirection.ltr,
        )..layout(minWidth: 0, maxWidth: size.width);
        text.paint(
          canvas,
          Offset(originConvertX(i * _segmentSpaceX), originConvertY(0, size.height)),
        );
      }
    }

    for (int i = 0; i <= _numberLine; i++) {
      final TextPainter text = TextPainter(
        text: TextSpan(
          text: ((_drawRatioY * i * _segmentSpaceY) + newMin).toStringAsFixed(1),
          style: const TextStyle(color: Colors.white70, fontSize: 11.0),
        ),
        textDirection: TextDirection.ltr,
      )..layout(minWidth: 0, maxWidth: size.width);
      final double labelY =
          (originConvertY(i * _segmentSpaceY, size.height) - 6)
              .clamp(2.0, size.height - 16.0);
      text.paint(
        canvas,
        Offset(
          originConvertX(-28.0),
          labelY,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(Graphic oldDelegate) {
    return oldDelegate.index != index || oldDelegate.dataSet != dataSet;
  }
}
