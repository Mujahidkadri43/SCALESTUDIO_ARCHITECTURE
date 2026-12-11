import 'dart:math' as math;

enum LengthUnit {
  millimeters('mm', 0.001, isImperial: false),
  centimeters('cm', 0.01, isImperial: false),
  meters('m', 1.0, isImperial: false),
  kilometers('km', 1000.0, isImperial: false),
  inches('in', 0.0254, isImperial: true),
  fractionalInches('in (frac)', 0.0254, isImperial: true),
  feet('ft', 0.3048, isImperial: true),
  feetAndInches('ft-in', 0.3048, isImperial: true);

  const LengthUnit(this.symbol, this.metersPerUnit, {required this.isImperial});

  final String symbol;
  final double metersPerUnit;
  final bool isImperial;
}

enum AreaUnit {
  squareMillimeters('mm²', 1e-6, isImperial: false),
  squareCentimeters('cm²', 1e-4, isImperial: false),
  squareMeters('m²', 1.0, isImperial: false),
  squareInches('in²', 0.00064516, isImperial: true),
  squareFeet('ft²', 0.09290304, isImperial: true),
  acres('ac', 4046.8564224, isImperial: true),
  hectares('ha', 10000.0, isImperial: false);

  const AreaUnit(this.symbol, this.sqMetersPerUnit, {required this.isImperial});

  final String symbol;
  final double sqMetersPerUnit;
  final bool isImperial;
}

enum VolumeUnit {
  cubicCentimeters('cm³', 1e-6, isImperial: false),
  cubicMeters('m³', 1.0, isImperial: false),
  liters('L', 0.001, isImperial: false),
  cubicInches('in³', 1.6387064e-5, isImperial: true),
  cubicFeet('ft³', 0.028316846592, isImperial: true);

  const VolumeUnit(this.symbol, this.cubicMetersPerUnit, {required this.isImperial});

  final String symbol;
  final double cubicMetersPerUnit;
  final bool isImperial;
}

enum AngleUnit {
  degrees('°'),
  radians('rad');

  const AngleUnit(this.symbol);
  final String symbol;
}

class UnitDisplaySettings {
  const UnitDisplaySettings({
    this.primaryLengthUnit = LengthUnit.millimeters,
    this.secondaryLengthUnit,
    this.areaUnit = AreaUnit.squareMeters,
    this.volumeUnit = VolumeUnit.cubicMeters,
    this.angleUnit = AngleUnit.degrees,
    this.decimalPlaces = 2,
    this.fractionalPrecisionDenominator = 16,
  }) : assert(decimalPlaces >= 0 && decimalPlaces <= 6),
       assert(
         fractionalPrecisionDenominator == 2 ||
             fractionalPrecisionDenominator == 4 ||
             fractionalPrecisionDenominator == 8 ||
             fractionalPrecisionDenominator == 16 ||
             fractionalPrecisionDenominator == 32 ||
             fractionalPrecisionDenominator == 64,
       );

  final LengthUnit primaryLengthUnit;
  final LengthUnit? secondaryLengthUnit;
  final AreaUnit areaUnit;
  final VolumeUnit volumeUnit;
  final AngleUnit angleUnit;
  final int decimalPlaces;
  final int fractionalPrecisionDenominator;
}

class UnitEngine {
  const UnitEngine._();

  static double toCanonicalMeters(double value, LengthUnit unit) {
    if (!value.isFinite) {
      throw ArgumentError.value(value, 'value', 'Measurement must be finite.');
    }
    return value * unit.metersPerUnit;
  }

  static double fromCanonicalMeters(double meters, LengthUnit targetUnit) {
    if (!meters.isFinite) {
      throw ArgumentError.value(meters, 'meters', 'Canonical value must be finite.');
    }
    return meters / targetUnit.metersPerUnit;
  }

  static String formatLength(
    double canonicalMeters,
    UnitDisplaySettings settings,
  ) {
    final primary = _formatSingleLength(
      canonicalMeters,
      settings.primaryLengthUnit,
      settings.decimalPlaces,
      settings.fractionalPrecisionDenominator,
    );

    if (settings.secondaryLengthUnit == null ||
        settings.secondaryLengthUnit == settings.primaryLengthUnit) {
      return primary;
    }

    final secondary = _formatSingleLength(
      canonicalMeters,
      settings.secondaryLengthUnit!,
      settings.decimalPlaces,
      settings.fractionalPrecisionDenominator,
    );

    return '$primary ($secondary)';
  }

  static String _formatSingleLength(
    double canonicalMeters,
    LengthUnit unit,
    int decimalPlaces,
    int fractionDenominator,
  ) {
    if (unit == LengthUnit.fractionalInches) {
      final totalInches = fromCanonicalMeters(canonicalMeters, LengthUnit.inches);
      return _formatFractionalInches(totalInches, fractionDenominator);
    }

    if (unit == LengthUnit.feetAndInches) {
      final totalInches = fromCanonicalMeters(canonicalMeters, LengthUnit.inches);
      return _formatFeetAndInches(totalInches, fractionDenominator);
    }

    final converted = fromCanonicalMeters(canonicalMeters, unit);
    return '${converted.toStringAsFixed(decimalPlaces)} ${unit.symbol}';
  }

  static String _formatFractionalInches(double totalInches, int denominator) {
    final isNegative = totalInches < 0;
    final absInches = totalInches.abs();
    final totalTicks = (absInches * denominator).round();
    final wholeInches = totalTicks ~/ denominator;
    final remTicks = totalTicks % denominator;

    final sign = isNegative && totalTicks > 0 ? '-' : '';
    if (remTicks == 0) {
      return '$sign$wholeInches"';
    }

    final divisor = _gcd(remTicks, denominator);
    final num = remTicks ~/ divisor;
    final den = denominator ~/ divisor;

    if (wholeInches == 0) {
      return '$sign$num/$den"';
    }
    return '$sign$wholeInches $num/$den"';
  }

  static String _formatFeetAndInches(double totalInches, int denominator) {
    final isNegative = totalInches < 0;
    final absInches = totalInches.abs();
    final totalTicks = (absInches * denominator).round();

    final ticksPerFoot = 12 * denominator;
    final feet = totalTicks ~/ ticksPerFoot;
    final remainingTicks = totalTicks % ticksPerFoot;
    final inches = remainingTicks ~/ denominator;
    final fracTicks = remainingTicks % denominator;

    final sign = isNegative && totalTicks > 0 ? '-' : '';
    final buffer = StringBuffer('$sign$feet\' ');

    if (fracTicks == 0) {
      buffer.write('$inches"');
    } else {
      final divisor = _gcd(fracTicks, denominator);
      final num = fracTicks ~/ divisor;
      final den = denominator ~/ divisor;
      if (inches == 0) {
        buffer.write('$num/$den"');
      } else {
        buffer.write('$inches $num/$den"');
      }
    }
    return buffer.toString();
  }

  static double toCanonicalSquareMeters(double value, AreaUnit unit) {
    return value * unit.sqMetersPerUnit;
  }

  static double fromCanonicalSquareMeters(double sqMeters, AreaUnit targetUnit) {
    return sqMeters / targetUnit.sqMetersPerUnit;
  }

  static String formatArea(
    double canonicalSqMeters,
    UnitDisplaySettings settings,
  ) {
    final converted = fromCanonicalSquareMeters(canonicalSqMeters, settings.areaUnit);
    return '${converted.toStringAsFixed(settings.decimalPlaces)} ${settings.areaUnit.symbol}';
  }

  static double toCanonicalCubicMeters(double value, VolumeUnit unit) {
    return value * unit.cubicMetersPerUnit;
  }

  static double fromCanonicalCubicMeters(double cubicMeters, VolumeUnit targetUnit) {
    return cubicMeters / targetUnit.cubicMetersPerUnit;
  }

  static String formatVolume(
    double canonicalCubicMeters,
    UnitDisplaySettings settings,
  ) {
    final converted = fromCanonicalCubicMeters(canonicalCubicMeters, settings.volumeUnit);
    return '${converted.toStringAsFixed(settings.decimalPlaces)} ${settings.volumeUnit.symbol}';
  }

  static double degreesToRadians(double degrees) => degrees * math.pi / 180.0;

  static double radiansToDegrees(double radians) => radians * 180.0 / math.pi;

  static String formatAngle(
    double canonicalRadians,
    UnitDisplaySettings settings,
  ) {
    if (settings.angleUnit == AngleUnit.radians) {
      return '${canonicalRadians.toStringAsFixed(settings.decimalPlaces)} ${AngleUnit.radians.symbol}';
    }
    final deg = radiansToDegrees(canonicalRadians);
    return '${deg.toStringAsFixed(settings.decimalPlaces)}${AngleUnit.degrees.symbol}';
  }

  static int _gcd(int a, int b) {
    var x = a.abs();
    var y = b.abs();
    while (y != 0) {
      final t = y;
      y = x % y;
      x = t;
    }
    return x == 0 ? 1 : x;
  }
}
