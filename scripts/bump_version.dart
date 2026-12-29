#!/usr/bin/env dart

// ignore_for_file: avoid_print

import 'dart:io';

import 'package:args/args.dart';
import 'package:saber/data/saber_version.dart';
import 'package:saber/data/version.dart' as old_version_file;

final oldVersion = SaberVersion.fromName(old_version_file.buildName);
late final SaberVersion newVersion;
late final String editor;
late final bool failOnChanges;
late final bool quiet;

enum ErrorCodes(final int code) {
  noError(0),
  noVersionSpecified(1),
  noEditorFound(5),
  changesNeeded(10),
}

Future<void> main(List<String> args) async {
  parseArgs(args);
  await findEditor();
  await updateAllFiles();
}

void parseArgs(List<String> args) {
  final parser = ArgParser()
    ..addFlag('major', abbr: 'M', negatable: false, help: 'Bump major version')
    ..addFlag('minor', abbr: 'm', negatable: false, help: 'Bump minor version')
    ..addFlag('patch', abbr: 'p', negatable: false, help: 'Bump patch version')
    ..addFlag(
      'same',
      abbr: 's',
      negatable: false,
      help:
          'Use the existing buildNumber (currently ${old_version_file.buildNumber})',
    )
    ..addOption(
      'custom',
      abbr: 'c',
      help:
          'Use a custom buildName (e.g. ${old_version_file.buildName}) or buildNumber (e.g. ${old_version_file.buildNumber})',
    )
    ..addFlag(
      'fail-on-changes',
      abbr: 'f',
      negatable: false,
      help: 'Fail if any changes need to be made',
    )
    ..addFlag('quiet', abbr: 'q', negatable: false, help: 'Don\'t open editor')
    ..addFlag('help', abbr: 'h', negatable: false, help: 'Show help');

  final results = parser.parse(args);

  failOnChanges = results.flag('fail-on-changes');
  quiet = results.flag('quiet');

  if (results.flag('help')) {
    print(parser.usage);
    exit(ErrorCodes.noError.code);
  } else if (results.flag('major')) {
    newVersion = oldVersion.bumpMajor();
  } else if (results.flag('minor')) {
    newVersion = oldVersion.bumpMinor();
  } else if (results.flag('patch')) {
    newVersion = oldVersion.bumpPatch();
  } else if (results.flag('same')) {
    newVersion = oldVersion;
  } else if (results.option('custom') != null) {
    final custom = results['custom']!;
    late final buildNumber = int.tryParse(custom);
    if (custom.contains('.')) {
      newVersion = .fromName(custom);
    } else if (buildNumber != null) {
      newVersion = .fromNumber(buildNumber);
    } else {
      print('Invalid custom version: $custom');
      print(parser.usage);
      exit(ErrorCodes.noVersionSpecified.code);
    }
  } else {
    print('No version specified');
    print(parser.usage);
    exit(ErrorCodes.noVersionSpecified.code);
  }

  print(
    'Bumping version from ${oldVersion.buildName} to ${newVersion.buildName}',
  );
}

Future<String> findEditor() async {
  if (quiet) {
    print('Will not open editor');
    return editor = 'echo';
  }

  final termProgram = Platform.environment['TERM_PROGRAM'];
  if (termProgram == 'zed') {
    print('Using Zed as editor');
    return editor = 'zed';
  } else if (termProgram == 'vscode') {
    print('Using Visual Studio Code as editor');
    return editor = 'code';
  }

  final whichCode = await Process.run('which', ['code']);
  if (whichCode.exitCode == 0) {
    print('Using Visual Studio Code as editor');
    return editor = 'code';
  }

  final env = Platform.environment['EDITOR'];
  if (env != null) {
    print('Using $editor as editor');
    return editor = env;
  }

  print('No editor found. Please set the EDITOR environment variable');
  exit(ErrorCodes.noEditorFound.code);
}

Future<void> updateAllFiles() async {
  // update version file
  await File('lib/data/version.dart').replace({
    // e.g. const int buildNumber = 5050;
    RegExp(r'buildNumber = .+;'): 'buildNumber = ${newVersion.buildNumber};',
    // e.g. const String buildName = '0.5.5';
    RegExp(r'buildName = .+;'): "buildName = '${newVersion.buildName}';",
    // e.g. const int buildYear = 2023;
    RegExp(r'buildYear = .+;'): 'buildYear = ${DateTime.now().year};',
  });

  // update pubspec
  await File('pubspec.yaml').replace({
    // e.g. version: 5.5.0+5050
    RegExp(r'version: .+'):
        'version: ${newVersion.buildName}+${newVersion.buildNumber}',
  });

  // update download link in READMEs
  final readmes = Directory('.').listSync().whereType<File>().where(
    (file) =>
        RegExp(r'README.*\.md')
            .hasMatch(file.path.split(RegExp(r'[\\/]')).last),
  );
  for (final readme in readmes) {
    await readme.replace({
      // e.g. [download_windows]: https://github.com/saber-notes/saber/releases/download/v0.11.0/SaberInstaller_v0.11.0.exe
      RegExp(
        r'\[download_windows\]: .+',
      ): '[download_windows]: https://github.com/saber-notes/saber/releases/download/v${newVersion.buildName}/SaberInstaller_v${newVersion.buildName}.exe',
      // e.g. [download_appimage]: https://github.com/saber-notes/saber/releases/download/v0.11.0/Saber-0.11.0-x86_64.AppImage
      RegExp(
        r'\[download_appimage\]: .+',
      ): '[download_appimage]: https://github.com/saber-notes/saber/releases/download/v${newVersion.buildName}/Saber-${newVersion.buildName}-x86_64.AppImage',
    });
  }

  print('');
  print(
    'Updated version files to '
    '${newVersion.buildName}+${newVersion.buildNumber}',
  );
  print('Next steps:');
  print(
    '  - Add the new release to the App Store: https://appstoreconnect.apple.com/apps/1671523739/appstore',
  );
}

extension on File {
  Future<void> replace(Map<RegExp, String> replacements) async {
    var matches = 0;
    final lines = await readAsLines();
    for (var i = 0; i < lines.length; i++) {
      for (final pattern in replacements.keys) {
        if (pattern.hasMatch(lines[i])) {
          matches++;
          final oldLine = lines[i];
          lines[i] = lines[i].replaceFirst(pattern, replacements[pattern]!);
          if (failOnChanges && lines[i] != oldLine) {
            print('Failed: Changes needed in $path');
            exit(ErrorCodes.changesNeeded.code);
          }
        }
      }
    }
    if (lines.last.isNotEmpty) lines.add('');
    await writeAsString(lines.join('\n'));

    if (matches >= replacements.length) {
      print('Updated $path with all $matches replacements');
    } else {
      print(
        'Updated $path with $matches out of ${replacements.length} '
        'replacements (${replacements.length - matches} missed)',
      );
    }
  }
}
