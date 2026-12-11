import 'dart:math' as math;

enum MeasurementSource {
  verifiedDrawingScale,
  referenceCalibratedPhoto,
  perspectiveCorrectedPhoto,
  depthAssistedMeasurement,
  liveArMeasurement,
  bluetoothLaserMeasurement,
  aiEstimatedMeasurement,
  manuallyEnteredMeasurement,
  importedBimGeometry,
}

enum CalibrationReliability {
  verified,
  caution,
  unreliable,
  estimated,
}

class Point2D {
  const Point2D(this.x, this.y);

  final double x;
  final double y;

  double distanceTo(Point2D other) {
    final dx = x - other.x;
    final dy = y - other.y;
    return math.sqrt(dx * dx + dy * dy);
  }

  @override
  String toString() => 'Point2D($x, $y)';
}

class CalibrationReference {
  const CalibrationReference({
    required this.label,
    required this.startPixel,
    required this.endPixel,
    required this.knownPhysicalMeters,
  }) : assert(knownPhysicalMeters > 0, 'Known physical distance must be > 0.');

  final String label;
  final Point2D startPixel;
  final Point2D endPixel;
  final double knownPhysicalMeters;

  double get pixelLength => startPixel.distanceTo(endPixel);
}

class ReferenceCheckResult {
  const ReferenceCheckResult({
    required this.label,
    required this.expectedMeters,
    required this.measuredMeters,
    required this.absoluteErrorMeters,
    required this.percentageDeviation,
  });

  final String label;
  final double expectedMeters;
  final double measuredMeters;
  final double absoluteErrorMeters;
  final double percentageDeviation;
}

class ScaleVerificationReport {
  const ScaleVerificationReport({
    required this.pixelsPerMeter,
    required this.checks,
    required this.maxPercentageDeviation,
    required this.meanPercentageDeviation,
    required this.reliability,
    required this.warningMessage,
  });

  final double pixelsPerMeter;
  final List<ReferenceCheckResult> checks;
  final double maxPercentageDeviation;
  final double meanPercentageDeviation;
  final CalibrationReliability reliability;
  final String? warningMessage;
}

class CalibrationEngine {
  const CalibrationEngine._();

  static double computePixelsPerMeter(CalibrationReference reference) {
    final px = reference.pixelLength;
    if (px <= 1e-6) {
      throw ArgumentError('Reference points are too close to compute a valid scale.');
    }
    return px / reference.knownPhysicalMeters;
  }

  static double computeStandardDrawingScalePixelsPerMeter({
    required double scaleDenominator,
    required double renderedDpi,
  }) {
    if (scaleDenominator <= 0 || renderedDpi <= 0) {
      throw ArgumentError('Scale denominator and DPI must be positive.');
    }
    final pixelsPerPaperMeter = renderedDpi / 0.0254;
    return pixelsPerPaperMeter / scaleDenominator;
  }

  static ScaleVerificationReport verifyScale({
    required double primaryPixelsPerMeter,
    required List<CalibrationReference> verificationReferences,
    double verifiedThresholdPercent = 0.5,
    double cautionThresholdPercent = 2.0,
  }) {
    if (primaryPixelsPerMeter <= 0) {
      throw ArgumentError('Primary pixelsPerMeter must be > 0.');
    }

    if (verificationReferences.isEmpty) {
      return ScaleVerificationReport(
        pixelsPerMeter: primaryPixelsPerMeter,
        checks: const [],
        maxPercentageDeviation: 0.0,
        meanPercentageDeviation: 0.0,
        reliability: CalibrationReliability.caution,
        warningMessage:
            'Single-reference calibration only. Add at least one independent reference dimension to verify scale consistency.',
      );
    }

    final checks = <ReferenceCheckResult>[];
    var maxDev = 0.0;
    var sumDev = 0.0;

    for (final ref in verificationReferences) {
      final measuredMeters = ref.pixelLength / primaryPixelsPerMeter;
      final absError = (measuredMeters - ref.knownPhysicalMeters).abs();
      final pctDev = (absError / ref.knownPhysicalMeters) * 100.0;

      if (pctDev > maxDev) maxDev = pctDev;
      sumDev += pctDev;

      checks.add(
        ReferenceCheckResult(
          label: ref.label,
          expectedMeters: ref.knownPhysicalMeters,
          measuredMeters: measuredMeters,
          absoluteErrorMeters: absError,
          percentageDeviation: pctDev,
        ),
      );
    }

    final meanDev = sumDev / checks.length;
    final CalibrationReliability reliability;
    String? warning;

    if (maxDev <= verifiedThresholdPercent) {
      reliability = CalibrationReliability.verified;
      warning = null;
    } else if (maxDev <= cautionThresholdPercent) {
      reliability = CalibrationReliability.caution;
      warning =
          'Minor scale deviation detected (${maxDev.toStringAsFixed(2)}%). '
          'Verify drawing print/scan uniformity before using for critical dimensions.';
    } else {
      reliability = CalibrationReliability.unreliable;
      warning =
          'High scale deviation detected (${maxDev.toStringAsFixed(2)}%). '
          'Possible distorted scan, non-uniform aspect ratio, wrong page scale, or out-of-plane photo points.';
    }

    return ScaleVerificationReport(
      pixelsPerMeter: primaryPixelsPerMeter,
      checks: checks,
      maxPercentageDeviation: maxDev,
      meanPercentageDeviation: meanDev,
      reliability: reliability,
      warningMessage: warning,
    );
  }

  static double computePolygonAreaSqMeters(List<Point2D> physicalPointsMeters) {
    if (physicalPointsMeters.length < 3) return 0.0;
    var sum = 0.0;
    for (var i = 0; i < physicalPointsMeters.length; i++) {
      final curr = physicalPointsMeters[i];
      final next = physicalPointsMeters[(i + 1) % physicalPointsMeters.length];
      sum += (curr.x * next.y) - (next.x * curr.y);
    }
    return sum.abs() * 0.5;
  }

  static double computePolylineLengthMeters(
    List<Point2D> physicalPointsMeters, {
    bool closed = false,
  }) {
    if (physicalPointsMeters.length < 2) return 0.0;
    var total = 0.0;
    for (var i = 0; i < physicalPointsMeters.length - 1; i++) {
      total += physicalPointsMeters[i].distanceTo(physicalPointsMeters[i + 1]);
    }
    if (closed && physicalPointsMeters.length > 2) {
      total += physicalPointsMeters.last.distanceTo(physicalPointsMeters.first);
    }
    return total;
  }

  static double computeAngleRadians(Point2D a, Point2D vertexB, Point2D c) {
    final bax = a.x - vertexB.x;
    final bay = a.y - vertexB.y;
    final bcx = c.x - vertexB.x;
    final bcy = c.y - vertexB.y;

    final magBA = math.sqrt(bax * bax + bay * bay);
    final magBC = math.sqrt(bcx * bcx + bcy * bcy);
    if (magBA <= 1e-9 || magBC <= 1e-9) {
      throw ArgumentError('Degenerate angle: points must not coincide with vertex.');
    }

    final cosTheta = ((bax * bcx + bay * bcy) / (magBA * magBC)).clamp(-1.0, 1.0);
    return math.acos(cosTheta);
  }
}

class PlanarHomography {
  const PlanarHomography._(this.matrix);

  final List<double> matrix;

  factory PlanarHomography.fromFourPoints({
    required List<Point2D> imageQuad,
    required List<Point2D> worldQuadMeters,
  }) {
    if (imageQuad.length != 4 || worldQuadMeters.length != 4) {
      throw ArgumentError('Exactly 4 point correspondences are required.');
    }

    final a = List.generate(8, (_) => List<double>.filled(9, 0.0));

    for (var i = 0; i < 4; i++) {
      final x = imageQuad[i].x;
      final y = imageQuad[i].y;
      final u = worldQuadMeters[i].x;
      final v = worldQuadMeters[i].y;

      final r1 = 2 * i;
      a[r1][0] = x;
      a[r1][1] = y;
      a[r1][2] = 1.0;
      a[r1][6] = -u * x;
      a[r1][7] = -u * y;
      a[r1][8] = u;

      final r2 = 2 * i + 1;
      a[r2][3] = x;
      a[r2][4] = y;
      a[r2][5] = 1.0;
      a[r2][6] = -v * x;
      a[r2][7] = -v * y;
      a[r2][8] = v;
    }

    final h = _solveLinearSystem(a);
    return PlanarHomography._([
      h[0], h[1], h[2],
      h[3], h[4], h[5],
      h[6], h[7], 1.0,
    ]);
  }

  Point2D transformPixelToWorldMeters(Point2D pixel) {
    final w = matrix[6] * pixel.x + matrix[7] * pixel.y + matrix[8];
    if (w.abs() <= 1e-12) {
      throw StateError('Homography projection singular at point $pixel.');
    }
    final x = (matrix[0] * pixel.x + matrix[1] * pixel.y + matrix[2]) / w;
    final y = (matrix[3] * pixel.x + matrix[4] * pixel.y + matrix[5]) / w;
    return Point2D(x, y);
  }

  double measurePlanarDistanceMeters(Point2D p1, Point2D p2) {
    final w1 = transformPixelToWorldMeters(p1);
    final w2 = transformPixelToWorldMeters(p2);
    return w1.distanceTo(w2);
  }

  static List<double> _solveLinearSystem(List<List<double>> aug) {
    final n = aug.length;
    for (var col = 0; col < n; col++) {
      var pivotRow = col;
      var maxVal = aug[col][col].abs();
      for (var row = col + 1; row < n; row++) {
        final val = aug[row][col].abs();
        if (val > maxVal) {
          maxVal = val;
          pivotRow = row;
        }
      }

      if (maxVal <= 1e-12) {
        throw ArgumentError(
          'Degenerate homography: ensure no 3 calibration points are collinear.',
        );
      }

      if (pivotRow != col) {
        final tmp = aug[col];
        aug[col] = aug[pivotRow];
        aug[pivotRow] = tmp;
      }

      final pivot = aug[col][col];
      for (var row = col + 1; row < n; row++) {
        final factor = aug[row][col] / pivot;
        for (var j = col; j <= n; j++) {
          aug[row][j] -= factor * aug[col][j];
        }
      }
    }

    final x = List<double>.filled(n, 0.0);
    for (var row = n - 1; row >= 0; row--) {
      var sum = aug[row][n];
      for (var col = row + 1; col < n; col++) {
        sum -= aug[row][col] * x[col];
      }
      x[row] = sum / aug[row][row];
    }
    return x;
  }
}
