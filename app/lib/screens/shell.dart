import 'package:material_ui/material_ui.dart';

import '../usage_service.dart';
import 'focus.dart';
import 'progress.dart';
import 'today.dart';
import 'week.dart';

/// Barra de navegação fixa: Hoje, Semana, Foco, Progresso.
class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    UsageService.syncToday();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) UsageService.syncToday();
  }

  @override
  Widget build(BuildContext context) {
    const pages = [TodayScreen(), WeekScreen(), FocusScreen(), ProgressScreen()];
    return Scaffold(
      body: SafeArea(child: IndexedStack(index: _tab, children: pages)),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Hoje'),
          NavigationDestination(icon: Icon(Icons.calendar_month_outlined), label: 'Semana'),
          NavigationDestination(icon: Icon(Icons.timer_outlined), label: 'Foco'),
          NavigationDestination(icon: Icon(Icons.eco_outlined), label: 'Progresso'),
        ],
      ),
    );
  }
}
