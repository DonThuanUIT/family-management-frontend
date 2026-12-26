import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/heritage_shell_scope.dart';

import '../../../../core/l10n/app_translator.dart';

/// The mobile shell already shows the route title. Keep report actions in the body.
class ReportScaffold extends StatelessWidget {
  const ReportScaffold({
    super.key,
    required this.title,
    required this.body,
    this.actions = const [],
    this.hub = false,
  });

  final Widget title;
  final Widget body;
  final List<Widget> actions;
  final bool hub;

  @override
  Widget build(BuildContext context) {
    final compact =
        HeritageShellScope.isInside(context) &&
        MediaQuery.sizeOf(context).width < 900;
    if (!compact) {
      return Scaffold(
        backgroundColor: HeritageShellScope.scaffoldBackgroundColor(context),
        appBar: AppBar(title: title, actions: actions),
        body: body,
      );
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              if (!hub)
                TextButton.icon(
                  onPressed: () => context.go('/reports'),
                  icon: const Icon(Icons.arrow_back),
                  label: Text(appTr('Báo cáo')),
                ),
              const Spacer(),
              ...actions,
            ],
          ),
        ),
        Expanded(child: body),
      ],
    );
  }
}
