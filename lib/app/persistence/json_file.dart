import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

/// A versioned JSON file that is written atomically: the data goes to a
/// temp file first, then a rename swaps it in, so a crash mid-write never
/// leaves a corrupt file behind.
class VersionedJsonFile {
  VersionedJsonFile(
    this.file, {
    required this.version,
    this.migrations = const {},
  });

  final File file;

  /// Current schema version, stored as `schemaVersion`.
  final int version;

  /// Upgrades from version `k` to `k + 1`, keyed by `k`.
  final Map<int, Map<String, Object?> Function(Map<String, Object?>)>
  migrations;

  /// The file's data migrated to [version], or null if it is missing,
  /// corrupt, or from a newer app version than this one understands.
  Future<Map<String, Object?>?> read() async {
    try {
      if (!await file.exists()) return null;
      var json = jsonDecode(await file.readAsString()) as Map<String, Object?>;
      var v = json['schemaVersion'] as int? ?? 1;
      if (v > version) return null;
      while (v < version) {
        final migrate = migrations[v];
        if (migrate == null) return null;
        json = migrate(json);
        v++;
      }
      return json;
    } catch (e) {
      debugPrint('Ignoring unreadable ${file.path}: $e');
      return null;
    }
  }

  Future<void> write(Map<String, Object?> data) async {
    final tmp = File('${file.path}.tmp');
    await tmp.parent.create(recursive: true);
    await tmp.writeAsString(
      jsonEncode({...data, 'schemaVersion': version}),
      flush: true,
    );
    await tmp.rename(file.path);
  }

  Future<void> delete() async {
    if (await file.exists()) await file.delete();
  }
}
