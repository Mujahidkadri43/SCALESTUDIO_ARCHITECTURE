import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:scalestudio/core/math/calibration_engine.dart';
import 'package:scalestudio/core/units/unit_engine.dart';

void main() {
  group('UnitEngine - Canonical Conversions & Formatting', () {
    test('Canonical meter conversion preserves exact values across Metric and Imperial', () {
      const meters = 1.2;
      expect(UnitEngine.fromCanonicalMeters(meters, LengthUnit.millimeters), closeTo(1200.0, 1e-9));
      expect(UnitEngine.fromCanonicalMeters(meters, LengthUnit.centimeters), closeTo(120.0, 1e-9));
      expect(UnitEngine.fromCanonicalMeters(meters, LengthUnit.inches), closeTo(47.244094488, 1e-6));
      expect(UnitEngine.fromCanonicalMeters(meters, LengthUnit.feet), closeTo(3.937007874, 1e-6));

      final inches = UnitEngine.fromCanonicalMeters(meters, LengthUnit.inches);
      expect(UnitEngine.toCanonicalMeters(inches, LengthUnit.inches), closeTo(meters, 1e-9));
    });

    test('Formats fractional inches and feet-and-inches accurately', () {
      const canonicalMeters = 18.5 * 0.0254;

      const fracSettings = UnitDisplaySettings(
        primaryLengthUnit: LengthUnit.fractionalInches,
        fractionalPrecisionDenominator: 16,
      );
      expect(UnitEngine.formatLength(canonicalMeters, fracSettings), '18 1/2"');

      const ftInSettings = UnitDisplaySettings(
        primaryLengthUnit: LengthUnit.feetAndInches,
        fractionalPrecisionDenominator: 16,
      );
      expect(UnitEngine.formatLength(canonicalMeters, ftInSettings), '1\' 6 1/2"');
    });

    test('Supports simultaneous Metric and Imperial dual display', () {
      const settings = UnitDisplaySettings(
        primaryLengthUnit: LengthUnit.millimeters,
        secondaryLengthUnit: LengthUnit.feet,
        decimalPlaces: 1,
      );
      expect(UnitEngine.formatLength(3.048, settings), '3048.0 mm (10.0 ft)');
    });

    test('Converts Area, Volume, and Angles accurately', () {
      expect(
        UnitEngine.fromCanonicalSquareMeters(10.0, AreaUnit.squareFeet),
        closeTo(107.639104, 1e-5),
      );
      expect(
        UnitEngine.fromCanonicalCubicMeters(1.0, VolumeUnit.liters),
        closeTo(1000.0, 1e-9),
      );
      expect(
        UnitEngine.radiansToDegrees(math.pi / 2),
        closeTo(90.0, 1e-9),
      );
    });
  });

  group('CalibrationEngine - Scale Calibration & PDF Verification', () {
    test('Verifies consistent multi-reference PDF scale as Verified', () {
      const ref1 = CalibrationReference(
        label: 'Ref 1 (5000 mm)',
        startPixel: Point2D(0, 0),
        endPixel: Point2D(500, 0),
        knownPhysicalMeters: 5.0,
      );
      final ppm = CalibrationEngine.computePixelsPerMeter(ref1);
      expect(ppm, closeTo(100.0, 1e-9));

      final report = CalibrationEngine.verifyScale(
        primaryPixelsPerMeter: ppm,
        verificationReferences: const [
          CalibrationReference(
            label: 'Ref 2 (3000 mm)',
            startPixel: Point2D(0, 0),
            endPixel: Point2D(300.6, 0),
            knownPhysicalMeters: 3.0,
          ),
          CalibrationReference(
            label: 'Ref 3 (1200 mm)',
            startPixel: Point2D(0, 0),
            endPixel: Point2D(0, 119.7),
            knownPhysicalMeters: 1.2,
          ),
        ],
      );

      expect(report.reliability, CalibrationReliability.verified);
      expect(report.warningMessage, isNull);
      expect(report.maxPercentageDeviation, lessThanOrEqualTo(0.5));
    });

    test('Flags distorted PDF scan (> 2% deviation) as Unreliable with warning', () {
      final report = CalibrationEngine.verifyScale(
        primaryPixelsPerMeter: 100.0,
        verificationReferences: const [
          CalibrationReference(
            label: 'Vertical Axis Check',
            startPixel: Point2D(0, 0),
            endPixel: Point2D(0, 315.0),
            knownPhysicalMeters: 3.0,
          ),
        ],
      );

      expect(report.reliability, CalibrationReliability.unreliable);
      expect(report.maxPercentageDeviation, closeTo(5.0, 1e-6));
      expect(report.warningMessage, contains('High scale deviation'));
    });

    test('Computes Polygon Area, Perimeter, and Angles accurately', () {
      const room = [
        Point2D(0, 0),
        Point2D(4, 0),
        Point2D(4, 3),
        Point2D(0, 3),
      ];
      expect(CalibrationEngine.computePolygonAreaSqMeters(room), closeTo(12.0, 1e-9));
      expect(CalibrationEngine.computePolylineLengthMeters(room, closed: true), closeTo(14.0, 1e-9));

      final rightAngle = CalibrationEngine.computeAngleRadians(
        const Point2D(4, 0),
        const Point2D(0, 0),
        const Point2D(0, 3),
      );
      expect(UnitEngine.radiansToDegrees(rightAngle), closeTo(90.0, 1e-9));
    });
  });

  group('PlanarHomography - 4-Point Perspective Correction', () {
    test('Recovers exact planar distances under projective trapezoid distortion', () {
      const imageQuad = [
        Point2D(100, 400),
        Point2D(500, 400),
        Point2D(440, 200),
        Point2D(160, 200),
      ];
      const worldQuad = [
        Point2D(0.0, 0.0),
        Point2D(2.0, 0.0),
        Point2D(2.0, 1.0),
        Point2D(0.0, 1.0),
      ];

      final homography = PlanarHomography.fromFourPoints(
        imageQuad: imageQuad,
        worldQuadMeters: worldQuad,
      );

      for (var i = 0; i < 4; i++) {
        final projected = homography.transformPixelToWorldMeters(imageQuad[i]);
        expect(projected.x, closeTo(worldQuad[i].x, 1e-6));
        expect(projected.y, closeTo(worldQuad[i].y, 1e-6));
      }

      final diagonal = homography.measurePlanarDistanceMeters(
        imageQuad[0],
        imageQuad[2],
      );
      expect(diagonal, closeTo(math.sqrt(5.0), 1e-6));
    });

    test('Throws ArgumentError when calibration points are collinear', () {
      const collinear = [
        Point2D(0, 0),
        Point2D(10, 10),
        Point2D(20, 20),
        Point2D(30, 0),
      ];
      const world = [
        Point2D(0, 0),
        Point2D(1, 0),
        Point2D(1, 1),
        Point2D(0, 1),
      ];

      expect(
        () => PlanarHomography.fromFourPoints(
          imageQuad: collinear,
          worldQuadMeters: world,
        ),
        throwsArgumentError,
      );
    });
  });
}
