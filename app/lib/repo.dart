import 'package:supabase_flutter/supabase_flutter.dart';

import 'models.dart';

/// Acesso aos dados no Supabase. A segurança (cada um vê só o que é seu)
/// é garantida pelas políticas RLS do banco.
class Repo {
  Repo._();
  static final Repo i = Repo._();

  SupabaseClient get _db => Supabase.instance.client;
  String get _uid => _db.auth.currentUser!.id;

  // ---------- Configurações ----------
  Future<Settings> settings() async {
    final row = await _db.from('settings').select().eq('user_id', _uid).single();
    return Settings.fromMap(row);
  }

  Future<void> updateSettings(Map<String, dynamic> patch) => _db.from('settings').update(patch).eq('user_id', _uid);

  // ---------- Tarefas ----------
  Future<List<Task>> tasksBetween(DateTime from, DateTime to) async {
    final rows = await _db
        .from('tasks')
        .select()
        .gte('due_date', dateKey(from))
        .lte('due_date', dateKey(to))
        .order('due_date')
        .order('due_time', nullsFirst: false);
    return rows.map(Task.fromMap).toList();
  }

  Future<void> saveTask(Task t) async {
    if (t.id == null) {
      await _db.from('tasks').insert(t.toMap());
    } else {
      await _db.from('tasks').update(t.toMap()).eq('id', t.id!);
    }
  }

  Future<void> setTaskDone(String id, bool done) => _db.from('tasks').update({'done': done}).eq('id', id);
  Future<void> deleteTask(String id) => _db.from('tasks').delete().eq('id', id);

  // ---------- Hobbies ----------
  Future<List<Hobby>> hobbies() async {
    final rows = await _db.from('hobbies').select().order('created_at');
    return rows.map(Hobby.fromMap).toList();
  }

  Future<void> saveHobby(Hobby h) async {
    if (h.id == null) {
      await _db.from('hobbies').insert(h.toMap());
    } else {
      await _db.from('hobbies').update(h.toMap()).eq('id', h.id!);
    }
  }

  Future<void> deleteHobby(String id) => _db.from('hobbies').delete().eq('id', id);

  // ---------- Apps bloqueados ----------
  Future<List<BlockedApp>> blockedApps() async {
    final rows = await _db.from('blocked_apps').select().order('label');
    return rows.map(BlockedApp.fromMap).toList();
  }

  Future<void> updateBlockedApp(String id, Map<String, dynamic> patch) =>
      _db.from('blocked_apps').update(patch).eq('id', id);

  // ---------- Foco ----------
  Future<void> logFocus({required DateTime startedAt, required int minutes, String? taskId}) => _db
      .from('focus_sessions')
      .insert({'started_at': startedAt.toUtc().toIso8601String(), 'minutes': minutes, 'task_id': taskId});

  Future<List<DateTime>> focusDays({int lastDays = 60}) async {
    final since = DateTime.now().subtract(Duration(days: lastDays));
    final rows = await _db
        .from('focus_sessions')
        .select('started_at')
        .gte('started_at', since.toUtc().toIso8601String());
    return rows.map((r) => DateTime.parse(r['started_at'] as String).toLocal()).toList();
  }

  // ---------- Pausa consciente ----------
  Future<void> logUrge(String app, String outcome, {String? hobbyId}) =>
      _db.from('urge_events').insert({'app_label': app, 'outcome': outcome, 'hobby_id': hobbyId});

  // ---------- Uso de redes ----------
  Future<void> upsertUsageRows(List<UsageRow> rows) async {
    if (rows.isEmpty) return;
    await _db.from('usage_daily').upsert([
      for (final r in rows) {'day': r.day, 'app_label': r.label, 'minutes': r.minutes, 'opens': r.opens},
    ]);
  }

  Future<List<UsageDay>> usage({int lastDays = 7}) async {
    final since = DateTime.now().subtract(Duration(days: lastDays - 1));
    final rows = await _db.from('usage_daily').select().gte('day', dateKey(since)).order('day');
    return rows
        .map(
          (r) => UsageDay(
            DateTime.parse(r['day'] as String),
            r['app_label'] as String,
            r['minutes'] as int,
            (r['opens'] as int?) ?? 0,
          ),
        )
        .toList();
  }

  Future<int> leaves() async {
    final row = await _db.from('progress_summary').select('leaves').eq('user_id', _uid).maybeSingle();
    return (row?['leaves'] as int?) ?? 0;
  }
}
