import 'package:material_ui/material_ui.dart';

import '../fa_icons.dart';

import '../theme.dart';

/// Tom do alerta: claro (padrão), escuro (telas de foco) ou perigo (excluir).
enum MFAlertTone { light, dark, danger }

/// Abre um alerta com o visual do Meu Foco. Retorna o valor passado no pop.
Future<T?> showMFAlert<T>(
  BuildContext context, {
  required Widget Function(BuildContext) builder,
  bool dismissible = true,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: dismissible,
    barrierLabel: 'Fechar',
    barrierColor: const Color(0x99101A14),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (c, _, _) => builder(c),
    transitionBuilder: (_, anim, _, child) {
      final a = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: a,
        child: ScaleTransition(scale: Tween(begin: 0.94, end: 1.0).animate(a), child: child),
      );
    },
  );
}

/// Atalho para confirmar algo (ex.: excluir). Retorna true se confirmou.
Future<bool> confirmMF(
  BuildContext context, {
  required String title,
  String? message,
  required String confirmLabel,
  String cancelLabel = 'Cancelar',
  IconData icon = FA.trashAlt,
  MFAlertTone tone = MFAlertTone.danger,
}) async {
  final ok = await showMFAlert<bool>(
    context,
    builder: (c) => MFAlert(
      tone: tone,
      icon: icon,
      title: title,
      message: message,
      primaryLabel: confirmLabel,
      onPrimary: () => Navigator.pop(c, true),
      secondaryLabel: cancelLabel,
      onSecondary: () => Navigator.pop(c, false),
    ),
  );
  return ok ?? false;
}

class MFAlert extends StatelessWidget {
  final MFAlertTone tone;
  final IconData icon;
  final String title;
  final String? message;
  final String primaryLabel;
  final VoidCallback? onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  const MFAlert({
    super.key,
    this.tone = MFAlertTone.light,
    required this.icon,
    required this.title,
    this.message,
    required this.primaryLabel,
    this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
  });

  @override
  Widget build(BuildContext context) {
    final dark = tone == MFAlertTone.dark;
    final bg = dark ? MF.mossLight : MF.sand;
    final fg = dark ? MF.sand : MF.ink;
    final soft = dark ? const Color(0xFFC9D8CC) : MF.muted;
    final accent = switch (tone) {
      MFAlertTone.dark => MF.amber,
      MFAlertTone.danger => MF.danger,
      MFAlertTone.light => MF.moss,
    };
    final iconBg = switch (tone) {
      MFAlertTone.dark => MF.moss,
      MFAlertTone.danger => const Color(0xFFF6E1DA),
      MFAlertTone.light => MF.beige,
    };
    final primaryFg = tone == MFAlertTone.dark ? MF.ink : MF.sand;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Material(
          color: bg,
          borderRadius: BorderRadius.circular(28),
          elevation: 0,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
                    child: Icon(icon, color: accent, size: 28),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: fg, fontSize: 21, fontWeight: FontWeight.w700, height: 1.2),
                  ),
                  if (message != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      message!,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: soft, fontSize: 14.5, height: 1.45),
                    ),
                  ],
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: primaryFg,
                        shape: const StadiumBorder(),
                        textStyle: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600),
                      ),
                      onPressed: onPrimary,
                      child: Text(primaryLabel),
                    ),
                  ),
                  if (secondaryLabel != null) ...[
                    const SizedBox(height: 6),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: fg,
                          disabledForegroundColor: soft.withValues(alpha: 0.6),
                          shape: const StadiumBorder(),
                          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                        ),
                        onPressed: onSecondary,
                        child: Text(secondaryLabel!),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
