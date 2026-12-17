import 'dart:io';

import 'package:flutter/services.dart';

import 'models.dart';
import 'repo.dart';

/// Versões alternativas que contam como o mesmo app (ex.: TikTok tem outro pacote em
/// alguns países; Instagram Lite soma no Instagram).
const packageAliases = {
  'com.ss.android.ugc.trill': 'com.zhiliaoapp.musically',
  'com.instagram.lite': 'com.instagram.android',
  'com.facebook.lite': 'com.facebook.katana',
};

/// Junta o que o Android devolve (por pacote) nos apps monitorados (por nome).
/// Só entram apps ligados: são os que contam no limite diário.
List<UsageRow> aggregateUsage(List<Map<String, dynamic>> raw, List<BlockedApp> apps) {
  final labelByPackage = {for (final a in apps.where((a) => a.enabled)) a.package: a.label};
  final seconds = <(String, String), int>{};
  final opens = <(String, String), int>{};
  for (final r in raw) {
    final pkg = packageAliases[r['package']] ?? r['package'] as String;
    final label = labelByPackage[pkg];
    if (label == null) continue;
    final key = (r['day'] as String, label);
    seconds[key] = (seconds[key] ?? 0) + (r['seconds'] as int);
    opens[key] = (opens[key] ?? 0) + (r['opens'] as int);
  }
  return [
    for (final key in {...seconds.keys, ...opens.keys})
      UsageRow(key.$1, key.$2, ((seconds[key] ?? 0) / 60).round(), opens[key] ?? 0),
  ]..sort((a, b) => '${a.day}${a.label}'.compareTo('${b.day}${b.label}'));
}

/// Lê o tempo de uso das redes pelo próprio Android (MainActivity.kt, canal "meufoco/usage").
/// Instagram, TikTok etc. não têm API pública para isso; precisa da permissão "Acesso ao uso".
class UsageService {
  static const _channel = MethodChannel('meufoco/usage');

  /// Só Android tem essa leitura; no iPhone exigiria a API de Tempo de Uso da Apple.
  static bool get isSupported => Platform.isAndroid;

  static Future<bool> hasPermission() async {
    if (!isSupported) return false;
    return (await _channel.invokeMethod<bool>('hasPermission')) ?? false;
  }

  static Future<void> openPermissionSettings() async {
    if (isSupported) await _channel.invokeMethod('openSettings');
  }

  /// Quais destes pacotes estão instalados (inclui as versões alternativas).
  static Future<Set<String>> installedPackages(Iterable<String> packages) async {
    if (!isSupported) return {};
    final query = {...packages, ...packageAliases.keys};
    final found = await _channel.invokeListMethod<String>('installedPackages', {'packages': query.toList()}) ?? [];
    return {for (final p in found) packageAliases[p] ?? p};
  }

  /// Envia ao Supabase minutos e aberturas dos últimos [days] dias. Seguro chamar sempre:
  /// sem permissão ou sem rede, não faz nada e tenta de novo na próxima abertura.
  static Future<void> syncRecent({int days = 7}) async {
    try {
      if (!await hasPermission()) return;
      final apps = await Repo.i.blockedApps();
      final packages = {
        for (final a in apps.where((a) => a.enabled)) a.package,
        for (final e in packageAliases.entries)
          if (apps.any((a) => a.enabled && a.package == e.value)) e.key,
      };
      if (packages.isEmpty) return;
      final raw =
          await _channel.invokeListMethod<Map<dynamic, dynamic>>('usageByDay', {
            'days': days,
            'packages': packages.toList(),
          }) ??
          [];
      final rows = aggregateUsage([for (final r in raw) r.cast<String, dynamic>()], apps);
      await Repo.i.upsertUsageRows(rows);
    } catch (_) {
      // Sem permissão, sem rede ou aparelho sem o serviço: tenta de novo depois.
    }
  }
}
