# ScaleStudio — Master Software Architecture & Engineering Blueprint

**Target Platforms:** Android (API 26+) & iOS (iOS 15+)
**Core Framework:** Flutter (Stable) with Native Kotlin & Swift Platform Modules
**Architecture Pattern:** Local-First, Clean Architecture + Feature-First Modularization

## Canonical Storage Rules
All physical measurements are stored internally in **canonical SI units**:
- Length: meters (m)
- Area: square meters (m^2)
- Volume: cubic meters (m^3)
- Angle: radians (rad)

Changing display units never mutates stored canonical values.

## Multi-Reference PDF Scale Verification Thresholds
- **Verified:** max percentage deviation <= 0.5%
- **Caution:** 0.5% < max percentage deviation <= 2.0% (or single-reference only)
- **Unreliable:** max percentage deviation > 2.0% (triggers distortion warning)

## Feature Implementation Tracker (Phases 1–7)
| Phase | Feature Module | Status | Tests |
| :--- | :--- | :--- | :--- |
| 1 | Canonical Unit Engine (Metric/Imperial/Fractional) | Implemented | Tested |
| 1 | Photo/PDF Calibration, Verification & 4-Pt Homography | Implemented | Tested |
| 1 | Main 5-Tab Navigation, Theme & Photo Measurement Canvas | Implemented | Tested |
| 1 | SQLite Local-First Persistence (Drift) & PDF Report Export | Planned | Not Started |
| 2 | Drawing Revision Comparison & Engineering Layers | Planned | Not Started |
| 3 | BLE Laser Distance Meters (Leica/Bosch) & Live AR | Planned | Not Started |
| 4 | Parametric 2D Floor Plan Editor & Schedules | Planned | Not Started |
| 5 | 3D Studio Viewer, PBR Materials, Photogrammetry & AI 3D | Planned | Not Started |
| 6 | BIM / IFC Import & AR Furniture Placement | Planned | Not Started |
| 7 | Production Release, Security Audit & Full CI/CD | Planned | Not Started |
