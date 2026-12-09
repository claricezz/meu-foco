import 'dart:io';

import 'package:flutter/services.dart';

import 'repo.dart';

/// Lê o tempo de uso de apps do Android (UsageStatsManager, via MainActivity.kt)
/// e envia ao Supabase só os apps monitorados.
class UsageService {
  static const _ch = MethodChannel('meufoco/usage');

  static Future<bool> hasPermission() async {
    if (!Platform.isAndroid) return false;
    return (await _ch.invokeMethod<bool>('hasPermission')) ?? false;
  }

  static Future<void> openPermissionSettings() async {
    if (Platform.isAndroid) await _ch.invokeMethod('openSettings');
  }

  /// Minutos de uso hoje, por nome do pacote.
  static Future<Map<String, int>> todayByPackage() async {
    if (!await hasPermission()) return {};
    final raw = await _ch.invokeMapMethod<String, int>('todayUsage') ?? {};
    return raw;
  }

  static Future<void> syncToday() async {
    try {
      final byPkg = await todayByPackage();
      if (byPkg.isEmpty) return;
      final apps = await Repo.i.blockedApps();
      final perLabel = <String, int>{};
      for (final a in apps) {
        final m = byPkg[a.package];
        if (m != null) perLabel[a.label] = m;
      }
      await Repo.i.upsertUsage(DateTime.now(), perLabel);
    } catch (_) {
      // Sem permissão ou sem rede: tenta de novo na próxima abertura.
    }
  }
}
