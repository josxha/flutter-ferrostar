import 'dart:io';

import 'package:code_assets/code_assets.dart';
import 'package:crypto/crypto.dart';
import 'package:hooks/hooks.dart';
import 'package:native_toolchain_rust/native_toolchain_rust.dart';

import 'prebuilt.dart';

/// The library that holds the `@Native` functions.
const _assetName = 'src/bindings_native.dart';

/// Bundles the Rust library with the app.
///
/// This downloads the library of a GitHub release and checks its SHA-256. The
/// user define `local_build: true` builds it from `rust/` instead.
void main(List<String> args) => build(args, (input, output) async {
  if (!input.config.buildCodeAssets) return;

  if (input.userDefines['local_build'] == true) {
    await const RustBuilder(assetName: _assetName)
        .run(input: input, output: output);
    return;
  }

  final name = _fileName(input.config.code);
  final checksum = checksums[name];
  if (checksum == null) {
    throw UnsupportedError(
      'ferrostar has no prebuilt library $name. To build it from source, '
      'install rustup and add this to the pubspec.yaml of your app or '
      'workspace:\n'
      'hooks:\n'
      '  user_defines:\n'
      '    ferrostar:\n'
      '      local_build: true',
    );
  }
  output.assets.code.add(
    CodeAsset(
      package: input.packageName,
      name: _assetName,
      linkMode: DynamicLoadingBundled(),
      file: await _download(name, checksum, input.outputDirectoryShared),
    ),
  );
});

/// The name of the library in the release, which
/// `.github/workflows/native.yml` has too.
String _fileName(CodeConfig config) {
  final os = config.targetOS;
  final suffix = os == OS.iOS && config.iOS.targetSdk == IOSSdk.iPhoneSimulator
      ? '-simulator'
      : '';
  return os.dylibFileName(
    'ferrostar_dart-$os-${config.targetArchitecture}$suffix',
  );
}

/// Returns the library from [directory], where it is kept between builds.
Future<Uri> _download(String name, String checksum, Uri directory) async {
  final file = File.fromUri(directory.resolve('$checksum/$name'));
  if (file.existsSync() && _sha256(file.readAsBytesSync()) == checksum) {
    return file.uri;
  }
  final url = Uri.parse('$releaseUrl/$name');
  final client = HttpClient()..findProxy = HttpClient.findProxyFromEnvironment;
  try {
    final response = await (await client.getUrl(url)).close();
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException('Status ${response.statusCode}', uri: url);
    }
    final bytes = [await for (final chunk in response) ...chunk];
    final actual = _sha256(bytes);
    if (actual != checksum) {
      throw StateError('$url has SHA-256 $actual instead of $checksum.');
    }
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes, flush: true);
    return file.uri;
  } finally {
    client.close();
  }
}

String _sha256(List<int> bytes) => '${sha256.convert(bytes)}';
