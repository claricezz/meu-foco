enum Area { pessoal, academico, trabalho }

extension AreaLabel on Area {
  String get label => switch (this) {
    Area.pessoal => 'Pessoal',
    Area.academico => 'Acadêmico',
    Area.trabalho => 'Trabalho',
  };
}

String _two(int n) => n.toString().padLeft(2, '0');
String dateKey(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';

class Task {
  final String? id;
  final String title;
  final Area area;
  final DateTime dueDate;
  final String? dueTime; // "HH:mm"
  final int blocks;
  final String? planWhen;
  final String? planThen;
  final bool isPriority;
  final bool done;

  const Task({
    this.id,
    required this.title,
    this.area = Area.pessoal,
    required this.dueDate,
    this.dueTime,
    this.blocks = 1,
    this.planWhen,
    this.planThen,
    this.isPriority = false,
    this.done = false,
  });

  factory Task.fromMap(Map<String, dynamic> m) => Task(
    id: m['id'] as String,
    title: m['title'] as String,
    area: Area.values.byName(m['area'] as String),
    dueDate: DateTime.parse(m['due_date'] as String),
    dueTime: (m['due_time'] as String?)?.substring(0, 5),
    blocks: m['blocks'] as int,
    planWhen: m['plan_when'] as String?,
    planThen: m['plan_then'] as String?,
    isPriority: m['is_priority'] as bool,
    done: m['done'] as bool,
  );

  Map<String, dynamic> toMap() => {
    'title': title,
    'area': area.name,
    'due_date': dateKey(dueDate),
    'due_time': dueTime,
    'blocks': blocks,
    'plan_when': planWhen,
    'plan_then': planThen,
    'is_priority': isPriority,
    'done': done,
  };

  String? get planSentence => (planWhen?.isNotEmpty ?? false) && (planThen?.isNotEmpty ?? false)
      ? 'Quando $planWhen, então eu vou $planThen.'
      : null;
}

class Hobby {
  final String? id;
  final String kind;
  final String name;
  final String? nextStep;
  const Hobby({this.id, required this.kind, required this.name, this.nextStep});

  factory Hobby.fromMap(Map<String, dynamic> m) => Hobby(
    id: m['id'] as String,
    kind: m['kind'] as String,
    name: m['name'] as String,
    nextStep: m['next_step'] as String?,
  );

  Map<String, dynamic> toMap() => {'kind': kind, 'name': name, 'next_step': nextStep};
}

class Settings {
  final String displayName;
  final int dailyLimitMin;
  final int pauseSeconds;
  final bool bedtimeEnabled;
  final String bedtimeStart;
  final String bedtimeEnd;
  const Settings({
    required this.displayName,
    required this.dailyLimitMin,
    required this.pauseSeconds,
    required this.bedtimeEnabled,
    required this.bedtimeStart,
    required this.bedtimeEnd,
  });

  factory Settings.fromMap(Map<String, dynamic> m) => Settings(
    displayName: (m['display_name'] as String?) ?? '',
    dailyLimitMin: m['daily_limit_min'] as int,
    pauseSeconds: m['pause_seconds'] as int,
    bedtimeEnabled: m['bedtime_enabled'] as bool,
    bedtimeStart: (m['bedtime_start'] as String).substring(0, 5),
    bedtimeEnd: (m['bedtime_end'] as String).substring(0, 5),
  );
}

class BlockedApp {
  final String id;
  final String package;
  final String label;
  final bool enabled;
  final int? ownLimitMin;
  const BlockedApp({
    required this.id,
    required this.package,
    required this.label,
    required this.enabled,
    this.ownLimitMin,
  });

  factory BlockedApp.fromMap(Map<String, dynamic> m) => BlockedApp(
    id: m['id'] as String,
    package: m['package'] as String,
    label: m['label'] as String,
    enabled: m['enabled'] as bool,
    ownLimitMin: m['own_limit_min'] as int?,
  );
}

class UsageDay {
  final DateTime day;
  final String app;
  final int minutes;
  final int opens;
  const UsageDay(this.day, this.app, this.minutes, [this.opens = 0]);
}

/// Uso de um app monitorado num dia, pronto para o banco.
class UsageRow {
  final String day; // yyyy-MM-dd
  final String label;
  final int minutes;
  final int opens;
  const UsageRow(this.day, this.label, this.minutes, this.opens);

  @override
  bool operator ==(Object other) =>
      other is UsageRow && other.day == day && other.label == label && other.minutes == minutes && other.opens == opens;
  @override
  int get hashCode => Object.hash(day, label, minutes, opens);
  @override
  String toString() => 'UsageRow($day, $label, ${minutes}min, $opens aberturas)';
}

/// Sugestões de limite diário, com a pesquisa de cada uma.
class LimitSuggestion {
  final int minutes;
  final String tag;
  final String why;
  final String source;
  const LimitSuggestion(this.minutes, this.tag, this.why, this.source);
}

const limitSuggestions = [
  LimitSuggestion(
    30,
    'Recomendado',
    'Limitar as redes a 30 min/dia por 3 semanas reduziu solidão e sintomas depressivos.',
    'Hunt et al. (2018)',
  ),
  LimitSuggestion(
    60,
    'Equilíbrio',
    'Até ~1h/dia de lazer na tela, a associação com o bem-estar é pequena.',
    'Twenge & Campbell (2018)',
  ),
  LimitSuggestion(
    120,
    'Teto',
    'Fica abaixo das 3h/dia ligadas a mais ansiedade e depressão em jovens.',
    'Riehm et al. (2019)',
  ),
];
