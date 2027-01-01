import 'dart:convert';
import 'dart:io';

/// Points the build hook to the libraries of a GitHub release.
///
/// Run `dart tool/update_prebuilt.dart native-v0.1.0-dev.1` after the workflow
/// `native.yml` published the release.
Future<void> main(List<String> args) async {
  if (args.length != 1) {
    stderr.writeln('Usage: dart tool/update_prebuilt.dart <tag>');
    exit(64);
  }
  final url =
      'https://github.com/josxha/flutter-ferrostar/releases/download/${args[0]}';
  final client = HttpClient()..findProxy = HttpClient.findProxyFromEnvironment;
  final request = await client.getUrl(Uri.parse('$url/SHA256SUMS'));
  final response = await request.close();
  if (response.statusCode != HttpStatus.ok) {
    throw HttpException('Status ${response.statusCode}', uri: request.uri);
  }
  final sums = await response.transform(utf8.decoder).join();
  client.close();

  final buffer = StringBuffer()
    ..writeln('// Written by tool/update_prebuilt.dart. Do not edit by hand.')
    ..writeln()
    ..writeln('/// Where the prebuilt libraries are.')
    ..writeln('const releaseUrl =')
    ..writeln("    '$url';")
    ..writeln()
    ..writeln('/// The SHA-256 of each library.')
    ..writeln('const checksums = <String, String>{');
  for (final line in const LineSplitter().convert(sums)) {
    final [sum, name] = line.split(RegExp(r'\s+\*?'));
    buffer
      ..writeln("  '$name':")
      ..writeln("      '$sum',");
  }
  buffer.writeln('};');
  final root = File.fromUri(Platform.script).parent.parent.uri;
  await File.fromUri(
    root.resolve('packages/ferrostar/hook/prebuilt.dart'),
  ).writeAsString('$buffer');
}
