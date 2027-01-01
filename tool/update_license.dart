import 'dart:convert';
import 'dart:io';

/// Writes the licenses of the Rust crates that end up in the library into
/// `packages/ferrostar/LICENSE`, below the license of the package. Flutter
/// shows the file on its license page, one entry per separator.
///
/// Run `dart tool/update_license.dart` after a change of `rust/Cargo.lock`.
void main() {
  final root = File.fromUri(Platform.script).parent.parent.uri;
  final manifest = root.resolve('packages/ferrostar/rust/Cargo.toml');
  final separator = '\n${'-' * 80}\n';

  final used = <String>{};
  for (final target in [
    'aarch64-apple-ios',
    'aarch64-linux-android',
    'wasm32-unknown-unknown',
    'x86_64-pc-windows-msvc',
    'x86_64-unknown-linux-gnu',
  ]) {
    final tree = _cargo([
      'tree',
      '--manifest-path=${manifest.toFilePath()}',
      '--edges=normal,no-proc-macro',
      '--prefix=none',
      '--target=$target',
      '--format={p}',
    ]);
    for (final line in const LineSplitter().convert(tree)) {
      used.add(line.split(' ').take(2).join(' '));
    }
  }

  final metadata = jsonDecode(
    _cargo([
      'metadata',
      '--manifest-path=${manifest.toFilePath()}',
      '--format-version=1',
      '--locked',
    ]),
  ) as Map<String, Object?>;
  final crates = (metadata['packages']! as List)
      .cast<Map<String, Object?>>()
      .where((p) => p['source'] != null)
      .where((p) => used.contains('${p['name']} v${p['version']}'));

  // Crates with the same text share one entry.
  final namesByText = <String, Set<String>>{};
  for (final crate in crates) {
    final directory = File(crate['manifest_path']! as String).parent;
    final name = crate['name']! as String;
    // Some crates come without the file. `tool/licenses/` has the one of
    // their repository.
    final extra = File.fromUri(root.resolve('tool/licenses/$name.txt'));
    final text = extra.existsSync()
        ? extra.readAsStringSync().trim()
        : _licenseText(directory);
    if (text == null) {
      stderr.writeln('$name has no license file: ${crate['license']}');
      exitCode = 1;
      continue;
    }
    namesByText.putIfAbsent(text, () => {}).add(name);
  }
  final entries = [
    for (final MapEntry(key: text, value: names) in namesByText.entries)
      '${(names.toList()..sort()).join('\n')}\n\n$text\n',
  ]..sort();

  final own = File.fromUri(root.resolve('LICENSE')).readAsStringSync();
  File.fromUri(
    root.resolve('packages/ferrostar/LICENSE'),
  ).writeAsStringSync(['ferrostar (Dart)\n\n$own', ...entries].join(separator));
}

/// The MIT text if the crate offers it, because it is the shortest.
String? _licenseText(Directory directory) {
  final files = directory.listSync().whereType<File>().where((file) {
    final name = file.uri.pathSegments.last.toLowerCase();
    return name.startsWith('license') || name.startsWith('copying');
  }).toList()..sort((a, b) => a.path.compareTo(b.path));
  if (files.isEmpty) return null;
  final file = files.firstWhere(
    (file) => file.path.toLowerCase().contains('mit'),
    orElse: () => files.first,
  );
  return file.readAsStringSync().replaceAll('\r\n', '\n').trim();
}

String _cargo(List<String> arguments) {
  final result = Process.runSync('cargo', arguments, stdoutEncoding: utf8);
  if (result.exitCode != 0) throw Exception(result.stderr);
  return result.stdout as String;
}
