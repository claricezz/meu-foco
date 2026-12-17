import 'package:flutter_test/flutter_test.dart';
import 'package:meu_foco/models.dart';
import 'package:meu_foco/usage_service.dart';

const apps = [
  BlockedApp(id: '1', package: 'com.instagram.android', label: 'Instagram', enabled: true),
  BlockedApp(id: '2', package: 'com.zhiliaoapp.musically', label: 'TikTok', enabled: true),
  BlockedApp(id: '3', package: 'com.facebook.katana', label: 'Facebook', enabled: false),
];

Map<String, dynamic> raw(String day, String pkg, int seconds, int opens) =>
    {'day': day, 'package': pkg, 'seconds': seconds, 'opens': opens};

void main() {
  test('converte segundos em minutos arredondados por app e dia', () {
    final rows = aggregateUsage([
      raw('2026-12-15', 'com.instagram.android', 1250, 8), // 20,8 min
      raw('2026-12-16', 'com.instagram.android', 89, 2), // 1,5 min
    ], apps);
    expect(rows, const [
      UsageRow('2026-12-15', 'Instagram', 21, 8),
      UsageRow('2026-12-16', 'Instagram', 1, 2),
    ]);
  });

  test('soma a versão alternativa do TikTok no TikTok', () {
    final rows = aggregateUsage([
      raw('2026-12-16', 'com.zhiliaoapp.musically', 600, 3),
      raw('2026-12-16', 'com.ss.android.ugc.trill', 300, 1),
    ], apps);
    expect(rows, const [UsageRow('2026-12-16', 'TikTok', 15, 4)]);
  });

  test('ignora apps desligados e apps que não são monitorados', () {
    final rows = aggregateUsage([
      raw('2026-12-16', 'com.facebook.katana', 900, 5),
      raw('2026-12-16', 'com.whatsapp', 3000, 40),
    ], apps);
    expect(rows, isEmpty);
  });

  test('mantém aberturas mesmo com menos de 30 segundos de uso', () {
    final rows = aggregateUsage([raw('2026-12-16', 'com.instagram.android', 20, 1)], apps);
    expect(rows, const [UsageRow('2026-12-16', 'Instagram', 0, 1)]);
  });
}
