import 'package:flutter/material.dart';

class GraphDBWithPointer extends StatefulWidget {
  final int index;
  final double maxY;
  final double minY;
  final int totalSegmentY;
  final List<double> dataSet;
  final Color backgroundColor;
  final Color lineColor;
  final Color segmentYColor;

  const GraphDBWithPointer({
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
  State<GraphDBWithPointer> createState() => _GraphDBWithPointerState();
}

class _GraphDBWithPointerState extends State<GraphDBWithPointer> {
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
    drawPosition2(canvas, size);
    drawData(canvas, size);
    drawBubbleText(canvas, size);
  }

  double originConvertX(double x) => x + 30;

  double originConvertY(double y, double height) => -1 * y + (height - 30);

  void drawBubbleText(Canvas canvas, Size size) {
    final safeIdx = index.clamp(0, dataSet.length - 1);
    final paintShadow = Paint()
      ..style = PaintingStyle.fill
      ..color = Colors.black12;

    int factor = 1;
    if (dataSet.length == 150) factor = 1;
    if (dataSet.length == 300) factor = 2;
    if (dataSet.length == 600) factor = 4;

    final Offset center = Offset(
      originConvertX(
        (safeIdx > 60 * factor
                ? safeIdx - (10 * factor)
                : safeIdx + (9 * factor)) *
            _segmentSpaceX,
      ),
      originConvertY((dataSet[safeIdx] - newMin) / _drawRatioY, size.height),
    );

    final Path path = Path()
      ..moveTo(center.dx - 100 / 2 + 2, center.dy - 2 + 40 / 1.8)
      ..lineTo(center.dx + 100 / 2 + 2, center.dy - 2 + 40 / 1.8)
      ..lineTo(center.dx + 100 / 2 + 2, center.dy - 2 - 40 / 3);
    canvas.drawPath(path, paintShadow);

    final paintBubble = Paint()
      ..style = PaintingStyle.fill
      ..color = Colors.redAccent;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        _fromCenter(center: center, width: 100.0, height: 40.0),
        const Radius.circular(5.0),
      ),
      paintBubble,
    );

    final TextPainter text = TextPainter(
      textAlign: TextAlign.center,
      text: TextSpan(
        text: dataSet[safeIdx].toStringAsFixed(0),
        style: const TextStyle(color: Colors.white, fontSize: 20.0),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    text.paint(
      canvas,
      Offset(center.dx - text.width / 2, center.dy - 2 - 40 / 3.5),
    );
  }

  void drawPosition2(Canvas canvas, Size size) {
    final safeIdx = index.clamp(0, dataSet.length - 1);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0 * _segmentSpaceX
      ..color = Colors.red;

    final Path trace = Path()
      ..moveTo(originConvertX(safeIdx * _segmentSpaceX), 0)
      ..lineTo(originConvertX(safeIdx * _segmentSpaceX), size.height - 30);
    canvas.drawPath(trace, paint);

    final paintCircle = Paint()
      ..style = PaintingStyle.fill
      ..color = lineColor;

    canvas.drawCircle(
      Offset(
        originConvertX(safeIdx * _segmentSpaceX),
        originConvertY((dataSet[safeIdx] - newMin) / _drawRatioY, size.height),
      ),
      5.0,
      paintCircle,
    );
  }

  Rect _fromCenter({
    required Offset center,
    required double width,
    required double height,
  }) =>
      Rect.fromLTRB(
        center.dx - width / 2,
        center.dy - height / 2,
        center.dx + width / 2,
        center.dy + height / 2,
      );

  void drawData(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = lineColor;

    final Path trace = Path()
      ..moveTo(
        originConvertX(0),
        originConvertY((dataSet[0] - newMin) / _drawRatioY, size.height),
      );

    for (int p = 1; p < dataSet.length; p++) {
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
      canvas.drawLine(
        Offset(
          originConvertX(-5.0),
          originConvertY(i * _segmentSpaceY, size.height),
        ),
        Offset(0.0, originConvertY(i * _segmentSpaceY, size.height)),
        paintAccent,
      );
      canvas.drawLine(
        Offset(
          originConvertX(0.0),
          originConvertY(i * _segmentSpaceY, size.height),
        ),
        Offset(size.width, originConvertY(i * _segmentSpaceY, size.height)),
        paintAccent,
      );
      final TextPainter text = TextPainter(
        text: TextSpan(
          text: ((_drawRatioY * i * _segmentSpaceY) + newMin).toStringAsFixed(1),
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
  }

  @override
  bool shouldRepaint(Graphic oldDelegate) {
    return oldDelegate.index != index || oldDelegate.dataSet != dataSet;
  }
}
