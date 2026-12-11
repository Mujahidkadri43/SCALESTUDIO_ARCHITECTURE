import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:scalestudio/core/math/calibration_engine.dart';
import 'package:scalestudio/core/units/unit_engine.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ScaleStudioApp());
}

class ScaleStudioApp extends StatefulWidget {
  const ScaleStudioApp({super.key});

  @override
  State<ScaleStudioApp> createState() => _ScaleStudioAppState();
}

class _ScaleStudioAppState extends State<ScaleStudioApp> {
  ThemeMode _themeMode = ThemeMode.system;
  UnitDisplaySettings _unitSettings = const UnitDisplaySettings(
    primaryLengthUnit: LengthUnit.millimeters,
    secondaryLengthUnit: LengthUnit.feetAndInches,
    areaUnit: AreaUnit.squareMeters,
    volumeUnit: VolumeUnit.cubicMeters,
    decimalPlaces: 1,
  );

  void _toggleTheme() {
    setState(() {
      _themeMode =
          _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    });
  }

  void _updateUnits(UnitDisplaySettings updated) {
    setState(() => _unitSettings = updated);
  }

  @override
  Widget build(BuildContext context) {
    const seedColor = Color(0xFF0F4C81);

    return MaterialApp(
      title: 'ScaleStudio',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seedColor,
          brightness: Brightness.light,
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: Colors.grey.shade300),
          ),
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seedColor,
          brightness: Brightness.dark,
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: Colors.grey.shade800),
          ),
        ),
      ),
      home: ScaleStudioShell(
        unitSettings: _unitSettings,
        onUpdateUnits: _updateUnits,
        onToggleTheme: _toggleTheme,
      ),
    );
  }
}

class FloorModel {
  FloorModel({required this.name, this.elevationMeters = 0.0});
  final String name;
  final double elevationMeters;
}

class BuildingModel {
  BuildingModel({required this.name, required this.floors});
  final String name;
  final List<FloorModel> floors;
}

class ProjectModel {
  ProjectModel({
    required this.name,
    required this.client,
    required this.projectNumber,
    required this.location,
    required this.buildings,
  });

  final String name;
  final String client;
  final String projectNumber;
  final String location;
  final List<BuildingModel> buildings;
}

class PhotoMeasurementRecord {
  const PhotoMeasurementRecord({
    required this.label,
    required this.start,
    required this.end,
    required this.canonicalMeters,
    required this.source,
  });

  final String label;
  final Point2D start;
  final Point2D end;
  final double canonicalMeters;
  final MeasurementSource source;
}

class ScaleStudioShell extends StatefulWidget {
  const ScaleStudioShell({
    super.key,
    required this.unitSettings,
    required this.onUpdateUnits,
    required this.onToggleTheme,
  });

  final UnitDisplaySettings unitSettings;
  final ValueChanged<UnitDisplaySettings> onUpdateUnits;
  final VoidCallback onToggleTheme;

  @override
  State<ScaleStudioShell> createState() => _ScaleStudioShellState();
}

class _ScaleStudioShellState extends State<ScaleStudioShell> {
  int _selectedIndex = 0;

  final List<ProjectModel> _projects = [
    ProjectModel(
      name: 'Commercial Tower Retrofit',
      client: 'Apex Engineering Consultants',
      projectNumber: 'SS-2026-001',
      location: 'Sharjah, UAE',
      buildings: [
        BuildingModel(
          name: 'Building A',
          floors: [
            FloorModel(name: 'Basement', elevationMeters: -3.5),
            FloorModel(name: 'Ground Floor', elevationMeters: 0.0),
            FloorModel(name: 'First Floor', elevationMeters: 4.2),
            FloorModel(name: 'Roof', elevationMeters: 8.4),
          ],
        ),
      ],
    ),
  ];

  static const _destinations = [
    NavigationDestination(
      icon: Icon(Icons.straighten_outlined),
      selectedIcon: Icon(Icons.straighten),
      label: 'Measure',
    ),
    NavigationDestination(
      icon: Icon(Icons.view_in_ar_outlined),
      selectedIcon: Icon(Icons.view_in_ar),
      label: 'Live AR',
    ),
    NavigationDestination(
      icon: Icon(Icons.deployed_code_outlined),
      selectedIcon: Icon(Icons.deployed_code),
      label: '3D Studio',
    ),
    NavigationDestination(
      icon: Icon(Icons.architecture_outlined),
      selectedIcon: Icon(Icons.architecture),
      label: 'Arch & Eng',
    ),
    NavigationDestination(
      icon: Icon(Icons.folder_outlined),
      selectedIcon: Icon(Icons.folder),
      label: 'Projects',
    ),
  ];

  void _openUnitSettingsSheet() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return _UnitSettingsSheet(
          current: widget.unitSettings,
          onChanged: widget.onUpdateUnits,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 720;

    final pages = [
      PhotoMeasureWorkspace(unitSettings: widget.unitSettings),
      const _ModuleRoadmapView(
        title: 'Live AR & Bluetooth Laser',
        phase: 'Phase 3',
        icon: Icons.view_in_ar,
        description:
            'Real-time ARCore/ARKit measurement, Depth API / LiDAR room scanning, '
            'and Bluetooth Low Energy laser distance meter (Leica DISTO / Bosch GLM) '
            'integration will be enabled via native Kotlin & Swift platform channels.',
        capabilities: [
          'Automatic hardware depth & LiDAR capability detection',
          'ARCore / ARKit anchored distance, height & room perimeter',
          'BLE Laser meter live reading transfer into calibrations',
        ],
      ),
      const _ModuleRoadmapView(
        title: '3D Studio & Photogrammetry',
        phase: 'Phase 5',
        icon: Icons.deployed_code,
        description:
            'Interactive 3D viewer with PBR materials, section clipping planes, '
            'multi-photo photogrammetry (COLMAP pipeline), and replaceable AI '
            'single-photo-to-3D reconstruction.',
        capabilities: [
          'Interactive horizontal & vertical 3D section cutting',
          'Architectural PBR material library (Concrete, Timber, Glass, Steel)',
          'GLB, glTF, OBJ/MTL, STL, and USDZ export',
        ],
      ),
      ArchEngineeringWorkspace(unitSettings: widget.unitSettings),
      ProjectsWorkspace(
        projects: _projects,
        onAddProject: (project) => setState(() => _projects.insert(0, project)),
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.square_foot),
            SizedBox(width: 8),
            Text('ScaleStudio', style: TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Unit System & Dual Display',
            icon: const Icon(Icons.tune),
            onPressed: _openUnitSettingsSheet,
          ),
          IconButton(
            tooltip: 'Toggle Light / Dark Theme',
            icon: const Icon(Icons.brightness_6_outlined),
            onPressed: widget.onToggleTheme,
          ),
        ],
      ),
      body: Row(
        children: [
          if (isWide)
            NavigationRail(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (i) => setState(() => _selectedIndex = i),
              labelType: NavigationRailLabelType.all,
              destinations: _destinations
                  .map(
                    (d) => NavigationRailDestination(
                      icon: d.icon,
                      selectedIcon: d.selectedIcon,
                      label: Text(d.label),
                    ),
                  )
                  .toList(),
            ),
          Expanded(child: pages[_selectedIndex]),
        ],
      ),
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (i) => setState(() => _selectedIndex = i),
              destinations: _destinations,
            ),
    );
  }
}

enum _CanvasMode { calibrate, verify, measure }

class PhotoMeasureWorkspace extends StatefulWidget {
  const PhotoMeasureWorkspace({super.key, required this.unitSettings});
  final UnitDisplaySettings unitSettings;

  @override
  State<PhotoMeasureWorkspace> createState() => _PhotoMeasureWorkspaceState();
}

class _PhotoMeasureWorkspaceState extends State<PhotoMeasureWorkspace> {
  final ImagePicker _picker = ImagePicker();
  File? _imageFile;

  _CanvasMode _mode = _CanvasMode.calibrate;
  Point2D? _pendingStart;

  double? _pixelsPerMeter;
  CalibrationReference? _primaryReference;
  final List<CalibrationReference> _verificationRefs = [];
  ScaleVerificationReport? _verificationReport;
  final List<PhotoMeasurementRecord> _measurements = [];

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(source: source);
      if (picked == null) return;
      setState(() {
        _imageFile = File(picked.path);
        _resetCalibration();
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to load image: $e')),
      );
    }
  }

  void _resetCalibration() {
    setState(() {
      _pendingStart = null;
      _pixelsPerMeter = null;
      _primaryReference = null;
      _verificationRefs.clear();
      _verificationReport = null;
      _measurements.clear();
      _mode = _CanvasMode.calibrate;
    });
  }

  Future<void> _handleCanvasTap(Offset localPosition) async {
    final tapped = Point2D(localPosition.dx, localPosition.dy);

    if (_pendingStart == null) {
      setState(() => _pendingStart = tapped);
      return;
    }

    final start = _pendingStart!;
    setState(() => _pendingStart = null);

    if (start.distanceTo(tapped) < 4.0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Points are too close. Tap two distinct points.')),
      );
      return;
    }

    if (_mode == _CanvasMode.calibrate) {
      final meters = await _promptPhysicalDistance('Enter Calibration Reference');
      if (meters == null) return;

      final ref = CalibrationReference(
        label: 'Primary Reference',
        startPixel: start,
        endPixel: tapped,
        knownPhysicalMeters: meters,
      );
      final ppm = CalibrationEngine.computePixelsPerMeter(ref);
      setState(() {
        _primaryReference = ref;
        _pixelsPerMeter = ppm;
        _verificationRefs.clear();
        _verificationReport = CalibrationEngine.verifyScale(
          primaryPixelsPerMeter: ppm,
          verificationReferences: const [],
        );
        _mode = _CanvasMode.measure;
      });
    } else if (_mode == _CanvasMode.verify) {
      if (_pixelsPerMeter == null) return;
      final meters = await _promptPhysicalDistance('Enter Verification Reference');
      if (meters == null) return;

      final checkRef = CalibrationReference(
        label: 'Check #${_verificationRefs.length + 1}',
        startPixel: start,
        endPixel: tapped,
        knownPhysicalMeters: meters,
      );
      setState(() {
        _verificationRefs.add(checkRef);
        _verificationReport = CalibrationEngine.verifyScale(
          primaryPixelsPerMeter: _pixelsPerMeter!,
          verificationReferences: _verificationRefs,
        );
      });
    } else {
      if (_pixelsPerMeter == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Calibrate the scale before measuring.')),
        );
        return;
      }
      final canonicalMeters = start.distanceTo(tapped) / _pixelsPerMeter!;
      setState(() {
        _measurements.add(
          PhotoMeasurementRecord(
            label: 'M${_measurements.length + 1}',
            start: start,
            end: tapped,
            canonicalMeters: canonicalMeters,
            source: MeasurementSource.referenceCalibratedPhoto,
          ),
        );
      });
    }
  }

  Future<double?> _promptPhysicalDistance(String title) async {
    final controller = TextEditingController();
    var selectedUnit = widget.unitSettings.primaryLengthUnit ==
                LengthUnit.feetAndInches ||
            widget.unitSettings.primaryLengthUnit == LengthUnit.fractionalInches
        ? LengthUnit.millimeters
        : widget.unitSettings.primaryLengthUnit;

    return showDialog<double>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(title),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: controller,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Known physical distance',
                      hintText: 'e.g. 1200',
                      border: OutlineInputBorder(),
                    ),
                    autofocus: true,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<LengthUnit>(
                    value: selectedUnit,
                    decoration: const InputDecoration(
                      labelText: 'Input Unit',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      LengthUnit.millimeters,
                      LengthUnit.centimeters,
                      LengthUnit.meters,
                      LengthUnit.inches,
                      LengthUnit.feet,
                    ]
                        .map(
                          (u) => DropdownMenuItem(
                            value: u,
                            child: Text(u.symbol),
                          ),
                        )
                        .toList(),
                    onChanged: (u) {
                      if (u != null) setDialogState(() => selectedUnit = u);
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    final parsed = double.tryParse(controller.text.trim());
                    if (parsed == null || parsed <= 0) return;
                    Navigator.pop(
                      context,
                      UnitEngine.toCanonicalMeters(parsed, selectedUnit),
                    );
                  },
                  child: const Text('Apply'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Color _reliabilityColor(CalibrationReliability r) {
    switch (r) {
      case CalibrationReliability.verified:
        return Colors.green;
      case CalibrationReliability.caution:
        return Colors.orange;
      case CalibrationReliability.unreliable:
        return Colors.red;
      case CalibrationReliability.estimated:
        return Colors.blueGrey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final report = _verificationReport;

    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              FilledButton.tonalIcon(
                onPressed: () => _pickImage(ImageSource.camera),
                icon: const Icon(Icons.camera_alt_outlined),
                label: const Text('Camera'),
              ),
              const SizedBox(width: 8),
              FilledButton.tonalIcon(
                onPressed: () => _pickImage(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Gallery'),
              ),
              const SizedBox(width: 12),
              SegmentedButton<_CanvasMode>(
                segments: const [
                  ButtonSegment(
                    value: _CanvasMode.calibrate,
                    label: Text('Calibrate'),
                    icon: Icon(Icons.architecture, size: 18),
                  ),
                  ButtonSegment(
                    value: _CanvasMode.verify,
                    label: Text('Verify'),
                    icon: Icon(Icons.verified_outlined, size: 18),
                  ),
                  ButtonSegment(
                    value: _CanvasMode.measure,
                    label: Text('Measure'),
                    icon: Icon(Icons.straighten, size: 18),
                  ),
                ],
                selected: {_mode},
                onSelectionChanged: (set) {
                  setState(() {
                    _mode = set.first;
                    _pendingStart = null;
                  });
                },
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Reset Calibration',
                onPressed: _resetCalibration,
                icon: const Icon(Icons.restart_alt),
              ),
            ],
          ),
        ),
        if (report != null)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _reliabilityColor(report.reliability).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: _reliabilityColor(report.reliability).withValues(alpha: 0.5),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.verified_user_outlined,
                  color: _reliabilityColor(report.reliability),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    report.warningMessage ??
                        'Scale Verified (${report.checks.length} checks, max deviation ${report.maxPercentageDeviation.toStringAsFixed(2)}%). '
                            'Same-plane measurements only.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        Expanded(
          child: Container(
            margin: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Theme.of(context).dividerColor),
            ),
            clipBehavior: Clip.antiAlias,
            child: GestureDetector(
              onTapDown: (details) => _handleCanvasTap(details.localPosition),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (_imageFile != null)
                    Image.file(_imageFile!, fit: BoxFit.contain)
                  else
                    const _BlueprintGridBackground(),
                  CustomPaint(
                    painter: _MeasurementOverlayPainter(
                      primaryRef: _primaryReference,
                      pendingStart: _pendingStart,
                      measurements: _measurements,
                      unitSettings: widget.unitSettings,
                    ),
                  ),
                  Positioned(
                    left: 12,
                    bottom: 12,
                    child: Chip(
                      label: Text(
                        _pendingStart == null
                            ? 'Tap start point (${_mode.name.toUpperCase()})'
                            : 'Tap end point (${_mode.name.toUpperCase()})',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_measurements.isNotEmpty)
          SizedBox(
            height: 92,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              itemCount: _measurements.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final m = _measurements[index];
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${m.label} • Calibrated Photo',
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          UnitEngine.formatLength(
                            m.canonicalMeters,
                            widget.unitSettings,
                          ),
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _BlueprintGridBackground extends StatelessWidget {
  const _BlueprintGridBackground();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _GridPainter(
        lineColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.14),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Load a Photo or tap directly on this Architectural Grid\n'
            '1. Calibrate 2 points  →  2. Verify Scale  →  3. Measure',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  const _GridPainter({required this.lineColor});
  final Color lineColor;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = 1.0;
    const step = 32.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter oldDelegate) =>
      oldDelegate.lineColor != lineColor;
}

class _MeasurementOverlayPainter extends CustomPainter {
  const _MeasurementOverlayPainter({
    required this.primaryRef,
    required this.pendingStart,
    required this.measurements,
    required this.unitSettings,
  });

  final CalibrationReference? primaryRef;
  final Point2D? pendingStart;
  final List<PhotoMeasurementRecord> measurements;
  final UnitDisplaySettings unitSettings;

  @override
  void paint(Canvas canvas, Size size) {
    if (primaryRef != null) {
      _drawDimensionLine(
        canvas,
        Offset(primaryRef!.startPixel.x, primaryRef!.startPixel.y),
        Offset(primaryRef!.endPixel.x, primaryRef!.endPixel.y),
        Colors.amber.shade700,
        'REF: ${UnitEngine.formatLength(primaryRef!.knownPhysicalMeters, unitSettings)}',
      );
    }

    for (final m in measurements) {
      _drawDimensionLine(
        canvas,
        Offset(m.start.x, m.start.y),
        Offset(m.end.x, m.end.y),
        Colors.cyan.shade600,
        '${m.label}: ${UnitEngine.formatLength(m.canonicalMeters, unitSettings)}',
      );
    }

    if (pendingStart != null) {
      final dotPaint = Paint()..color = Colors.redAccent;
      canvas.drawCircle(
        Offset(pendingStart!.x, pendingStart!.y),
        6.0,
        dotPaint,
      );
    }
  }

  void _drawDimensionLine(
    Canvas canvas,
    Offset a,
    Offset b,
    Color color,
    String label,
  ) {
    final linePaint = Paint()
      ..color = color
      ..strokeWidth = 2.5;
    canvas.drawLine(a, b, linePaint);
    canvas.drawCircle(a, 5.0, linePaint);
    canvas.drawCircle(b, 5.0, linePaint);

    final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
    final tp = TextPainter(
      text: TextSpan(
        text: ' $label ',
        style: const TextStyle(
          color: Colors.white,
          backgroundColor: Color(0xCC0F172A),
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    tp.paint(canvas, mid - Offset(tp.width / 2, tp.height + 6));
  }

  @override
  bool shouldRepaint(covariant _MeasurementOverlayPainter oldDelegate) => true;
}

class ArchEngineeringWorkspace extends StatefulWidget {
  const ArchEngineeringWorkspace({super.key, required this.unitSettings});
  final UnitDisplaySettings unitSettings;

  @override
  State<ArchEngineeringWorkspace> createState() =>
      _ArchEngineeringWorkspaceState();
}

class _ArchEngineeringWorkspaceState extends State<ArchEngineeringWorkspace> {
  final _lengthCtrl = TextEditingController(text: '6.0');
  final _heightCtrl = TextEditingController(text: '3.2');
  final _openingsCtrl = TextEditingController(text: '2.4');
  final _thicknessCtrl = TextEditingController(text: '0.20');

  @override
  void dispose() {
    _lengthCtrl.dispose();
    _heightCtrl.dispose();
    _openingsCtrl.dispose();
    _thicknessCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final length = double.tryParse(_lengthCtrl.text) ?? 0.0;
    final height = double.tryParse(_heightCtrl.text) ?? 0.0;
    final openings = double.tryParse(_openingsCtrl.text) ?? 0.0;
    final thickness = double.tryParse(_thicknessCtrl.text) ?? 0.0;

    final grossWallArea = math.max(0.0, length * height);
    final netWallArea = math.max(0.0, grossWallArea - openings);
    final netVolume = netWallArea * math.max(0.0, thickness);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Architectural Quantity Takeoff (Wall / Plaster / Concrete)',
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          'All formulas are displayed explicitly. Inputs are in canonical meters (m) and m².',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _lengthCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Wall Length L (m)',
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _heightCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Wall Height H (m)',
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _openingsCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Openings Deduction (m²)',
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _thicknessCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Wall Thickness T (m)',
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Calculated Quantities & Audit Formulas',
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const Divider(height: 20),
                _ResultRow(
                  label: 'Gross Wall Area',
                  formula: 'L × H = $length × $height',
                  value: UnitEngine.formatArea(
                    grossWallArea,
                    widget.unitSettings,
                  ),
                ),
                const SizedBox(height: 10),
                _ResultRow(
                  label: 'Net Paint / Plaster Area',
                  formula: '(L × H) − Openings = ${grossWallArea.toStringAsFixed(2)} − $openings',
                  value: UnitEngine.formatArea(
                    netWallArea,
                    widget.unitSettings,
                  ),
                ),
                const SizedBox(height: 10),
                _ResultRow(
                  label: 'Net Concrete / Masonry Volume',
                  formula: 'Net Area × T = ${netWallArea.toStringAsFixed(2)} × $thickness',
                  value: UnitEngine.formatVolume(
                    netVolume,
                    widget.unitSettings,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({
    required this.label,
    required this.formula,
    required this.value,
  });

  final String label;
  final String formula;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(formula, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        Text(
          value,
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}

class ProjectsWorkspace extends StatelessWidget {
  const ProjectsWorkspace({
    super.key,
    required this.projects,
    required this.onAddProject,
  });

  final List<ProjectModel> projects;
  final ValueChanged<ProjectModel> onAddProject;

  Future<void> _createProjectDialog(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final clientCtrl = TextEditingController();
    final locationCtrl = TextEditingController();

    final created = await showDialog<ProjectModel>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New Project'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Project Name',
                border: OutlineInputBorder(),
              ),
              autofocus: true,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: clientCtrl,
              decoration: const InputDecoration(
                labelText: 'Client Name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: locationCtrl,
              decoration: const InputDecoration(
                labelText: 'Location',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (nameCtrl.text.trim().isEmpty) return;
              Navigator.pop(
                context,
                ProjectModel(
                  name: nameCtrl.text.trim(),
                  client: clientCtrl.text.trim().isEmpty
                      ? 'Unassigned Client'
                      : clientCtrl.text.trim(),
                  projectNumber:
                      'SS-${DateTime.now().year}-${projects.length + 1}',
                  location: locationCtrl.text.trim().isEmpty
                      ? 'Unspecified'
                      : locationCtrl.text.trim(),
                  buildings: [
                    BuildingModel(
                      name: 'Building A',
                      floors: [
                        FloorModel(name: 'Ground Floor', elevationMeters: 0.0),
                        FloorModel(name: 'First Floor', elevationMeters: 3.5),
                      ],
                    ),
                  ],
                ),
              );
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );

    if (created != null) onAddProject(created);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _createProjectDialog(context),
        icon: const Icon(Icons.add),
        label: const Text('New Project'),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
        itemCount: projects.length,
        itemBuilder: (context, index) {
          final p = projects[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ExpansionTile(
              title: Text(
                p.name,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text('${p.projectNumber} • ${p.client} • ${p.location}'),
              children: p.buildings.map((b) {
                return ListTile(
                  leading: const Icon(Icons.apartment),
                  title: Text(b.name),
                  subtitle: Text(
                    b.floors.map((f) => f.name).join('  •  '),
                  ),
                );
              }).toList(),
            ),
          );
        },
      ),
    );
  }
}

class _UnitSettingsSheet extends StatefulWidget {
  const _UnitSettingsSheet({required this.current, required this.onChanged});
  final UnitDisplaySettings current;
  final ValueChanged<UnitDisplaySettings> onChanged;

  @override
  State<_UnitSettingsSheet> createState() => _UnitSettingsSheetState();
}

class _UnitSettingsSheetState extends State<_UnitSettingsSheet> {
  late LengthUnit _primary;
  LengthUnit? _secondary;

  @override
  void initState() {
    super.initState();
    _primary = widget.current.primaryLengthUnit;
    _secondary = widget.current.secondaryLengthUnit;
  }

  void _emit() {
    widget.onChanged(
      UnitDisplaySettings(
        primaryLengthUnit: _primary,
        secondaryLengthUnit: _secondary,
        areaUnit: widget.current.areaUnit,
        volumeUnit: widget.current.volumeUnit,
        decimalPlaces: widget.current.decimalPlaces,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Unit Management (Canonical SI Storage)',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<LengthUnit>(
            value: _primary,
            decoration: const InputDecoration(
              labelText: 'Primary Length Unit',
              border: OutlineInputBorder(),
            ),
            items: LengthUnit.values
                .map((u) => DropdownMenuItem(value: u, child: Text(u.symbol)))
                .toList(),
            onChanged: (u) {
              if (u == null) return;
              setState(() => _primary = u);
              _emit();
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<LengthUnit?>(
            value: _secondary,
            decoration: const InputDecoration(
              labelText: 'Secondary Simultaneous Unit (Optional)',
              border: OutlineInputBorder(),
            ),
            items: [
              const DropdownMenuItem<LengthUnit?>(
                value: null,
                child: Text('None'),
              ),
              ...LengthUnit.values.map(
                (u) => DropdownMenuItem<LengthUnit?>(
                  value: u,
                  child: Text(u.symbol),
                ),
              ),
            ],
            onChanged: (u) {
              setState(() => _secondary = u);
              _emit();
            },
          ),
        ],
      ),
    );
  }
}

class _ModuleRoadmapView extends StatelessWidget {
  const _ModuleRoadmapView({
    required this.title,
    required this.phase,
    required this.icon,
    required this.description,
    required this.capabilities,
  });

  final String title;
  final String phase;
  final IconData icon;
  final String description;
  final List<String> capabilities;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Card(
          margin: const EdgeInsets.all(20),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 48, color: Theme.of(context).colorScheme.primary),
                const SizedBox(height: 12),
                Chip(label: Text('Scheduled for $phase')),
                const SizedBox(height: 8),
                Text(
                  title,
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                Text(description, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                ...capabilities.map(
                  (c) => ListTile(
                    dense: true,
                    leading: const Icon(Icons.check_circle_outline, size: 18),
                    title: Text(c),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
