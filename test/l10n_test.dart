import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend_template/app_config.dart';
import 'package:frontend_template/core/l10n.dart';
import 'package:frontend_template/modules.dart';

void main() {
  test('ekrandaki her metnin ingilizcesi var', () {
    final used = <String>{
      for (final p in AppConfig.onboarding) ...[p.title, p.body],
      for (final m in modules) ...[m.title, m.singular, for (final f in m.fields) ...[f.label, ...f.options.values]],
    };
    for (final file in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      used.addAll(RegExp(r"\bt\('([^']+)'\)").allMatches(file.readAsStringSync()).map((m) => m[1]!));
    }
    expect(used.where((k) => !english.containsKey(k)), isEmpty);
  });
}
