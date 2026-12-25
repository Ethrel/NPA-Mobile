// Writes the newest entry in CHANGELOG.md as the files a release needs.
// Usage: dart tool/release_notes.dart <play language> <output folder>
import 'dart:io';

/// Google Play's limit for each language.
const playLimit = 500;

/// The version and notes of the newest entry in [changelog].
({String version, String notes}) latestRelease(String changelog) {
  final entry = RegExp(r'^## (\S+)\n(.*?)(?=^## |$(?![\s\S]))', multiLine: true, dotAll: true)
      .firstMatch(changelog.replaceAll('\r\n', '\n'));
  final notes = entry?[2]!.trim() ?? '';
  if (notes.isEmpty) throw const FormatException('CHANGELOG.md has no notes for its newest entry.');
  return (version: entry![1]!, notes: notes);
}

/// [notes] as Google Play shows them: plain text, so with real bullets.
String playNotes(String notes) => notes.replaceAll(RegExp('^- ', multiLine: true), '• ');

/// The version name in [pubspec], without any build number.
String appVersion(String pubspec) => RegExp(r'^version: *([^\s+]+)', multiLine: true).firstMatch(pubspec)![1]!;

void main(List<String> arguments) {
  final [language, folder] = arguments;
  final (:version, :notes) = latestRelease(File('CHANGELOG.md').readAsStringSync());
  Directory('$folder/play').createSync(recursive: true);
  // Google Play's upload action needs this exact name, in a folder of its own.
  File('$folder/play/whatsnew-$language').writeAsStringSync(playNotes(notes));
  File('$folder/github.md').writeAsStringSync('$notes\n');
  File('$folder/version').writeAsStringSync(version);
}
