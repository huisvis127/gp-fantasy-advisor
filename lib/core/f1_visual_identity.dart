import 'dart:ui';

import 'team_colors.dart';
export 'team_colors.dart' show prettifyId;

/// Visual identity resolved from a constructor, driver ID, code, or name.
class F1VisualIdentity {
  const F1VisualIdentity({
    required this.id,
    required this.name,
    required this.constructorId,
    required this.color,
    required this.ink,
    required this.number,
    required this.code,
    required this.isConstructor,
  });

  final String id;
  final String name;
  final String? constructorId;
  final Color color;
  final Color ink;

  /// Season competition number. Null means the number is not verified.
  final int? number;
  final String? code;
  final bool isConstructor;
}

/// Resolves one stable visual identity for a 2026 constructor or driver.
///
/// A known driver always uses the constructor associated with the driver
/// registry, even if a stale [teamName] was supplied. Unknown assets keep the
/// caller's label and may inherit a color from a recognized [teamName]. No
/// competition number is inferred for an unknown driver.
F1VisualIdentity visualIdentityFor(
  String assetId, {
  String? name,
  String? teamName,
  int? number,
  bool isConstructor = false,
}) {
  final driver = isConstructor
      ? null
      : driverPaletteFor(assetId) ?? driverPaletteFor(name);
  final constructorAsset =
      isConstructor ||
      (driver == null && constructorPaletteFor(assetId) != null);

  final constructor = constructorAsset
      ? constructorPaletteFor(assetId) ??
            constructorPaletteFor(name) ??
            constructorPaletteFor(teamName)
      : constructorPaletteFor(driver?.constructorId) ??
            constructorPaletteFor(teamName);

  final rawName = name?.trim();
  final fallbackName = rawName == null || rawName.isEmpty
      ? prettifyId(assetId)
      : rawName;
  final identityId = constructorAsset
      ? constructor?.id ?? normalizeF1IdentityKey(assetId)
      : driver?.id ?? normalizeF1IdentityKey(assetId);

  return F1VisualIdentity(
    id: identityId.isEmpty ? assetId : identityId,
    name: constructorAsset
        ? constructor?.name ?? fallbackName
        : driver?.name ?? fallbackName,
    constructorId: constructor?.id,
    color: constructor?.color ?? const Color(0xFF64748B),
    ink: constructor?.ink ?? const Color(0xFFFFFFFF),
    number: constructorAsset ? null : driver?.number ?? number,
    code: constructorAsset ? constructor?.code : driver?.code,
    isConstructor: constructorAsset,
  );
}
