import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app_config.dart';
import '../core/l10n.dart';
import '../core/preferences.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pages = PageController();
  int _index = 0;
  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final last = _index == AppConfig.onboarding.length - 1;
    final done = context.read<Preferences>().finishOnboarding;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Align(alignment: Alignment.centerRight, child: Padding(padding: const EdgeInsets.all(8), child: TextButton(onPressed: done, child: Text(t('Atla'))))),
          Expanded(
            child: PageView(controller: _pages, onPageChanged: (i) => setState(() => _index = i), children: [
              for (final p in AppConfig.onboarding)
                Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Container(padding: const EdgeInsets.all(44), decoration: BoxDecoration(color: theme.colorScheme.primaryContainer, shape: BoxShape.circle), child: Icon(p.icon, size: 72, color: theme.colorScheme.onPrimaryContainer)),
                    const SizedBox(height: 40),
                    Text(t(p.title), textAlign: TextAlign.center, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 12),
                    Text(t(p.body), textAlign: TextAlign.center, style: theme.textTheme.bodyLarge),
                  ]),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: SizedBox(width: double.infinity, child: FilledButton(
              onPressed: last ? done : () => _pages.nextPage(duration: const Duration(milliseconds: 250), curve: Curves.easeOut),
              child: Text(last ? t('Başla') : t('Devam')),
            )),
          ),
        ]),
      ),
    );
  }
}
