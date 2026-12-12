import 'dart:convert';

import 'package:xml/xml.dart' as xml;
import 'dart:io';
import 'dart:math';
import 'dart:isolate';
import 'dart:ui' as ui;
import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:cryptography/cryptography.dart';
import 'package:cryptography_flutter/cryptography_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_file_dialog/flutter_file_dialog.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../extension/extension_helper.dart';
import 'custom_widget.dart';

Future<ui.Image> getImageFromProvider(ImageProvider imageProvider) async {
  final ImageStream stream = imageProvider.resolve(
    ImageConfiguration(devicePixelRatio: 1.0),
  );
  final Completer<ui.Image> imageCompleter = Completer<ui.Image>();
  late ImageStreamListener listener;
  listener = ImageStreamListener((ImageInfo info, bool synchronousCall) {
    stream.removeListener(listener);
    imageCompleter.complete(info.image);
  });
  stream.addListener(listener);
  final image = await imageCompleter.future;
  return image;
}

String formateDate(int timeStamp) {
  return DateFormat.yMMMd().format(
    DateTime.fromMillisecondsSinceEpoch(timeStamp),
  );
}

OverlayEntry createOverlayEntry(
  BuildContext context, {
  double leftOffset = 0,
  double topOffset = -60,
}) {
  RenderBox renderBox = context.findRenderObject() as RenderBox;
  var offset = renderBox.localToGlobal(Offset.zero);
  return OverlayEntry(
    builder: (constext) => Positioned(
      left: offset.dx + leftOffset,
      top: offset.dy + topOffset,
      child: SizedBox(
        width: 70,
        height: 100,
        //color: Colors.grey[200],
        child: HeartOpen(width: 50, height: 80),
      ),
    ),
  );
}

Widget buttonOnMenu(
  BuildContext context, {
  Widget? child,
  VoidCallback? onTap,
  bool rounded = true,
}) => Material(
  color: Colors.transparent,
  child: InkWell(
    borderRadius: rounded ? context.radiusLarge : null,
    onTap: onTap,
    child: SizedBox(
      height: 28,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 2.0),
        child: child,
      ),
    ),
  ),
);

/// Launders [Isolate.run] so it doesn't capture unnecessary variables.
/// Also ensures [BackgroundIsolateBinaryMessenger] is initialized.
class Isolater<R, I> {
  Future<R> Function(I input) computation;
  final rootIsolateToken = ServicesBinding.rootIsolateToken!;
  Isolater(this.computation);
  Future<R> run(I input) =>
      Isolate.run(() => runner(rootIsolateToken, computation, input));
  @pragma('vm:entry-point')
  static Future<R> runner<R, I>(
    RootIsolateToken token,
    Future<R> Function(I input) computation,
    I input,
  ) {
    BackgroundIsolateBinaryMessenger.ensureInitialized(token);
    return computation(input);
  }
}

String resultToString(ConnectivityResult result) => switch (result) {
  .bluetooth => "bluetooth",
  .wifi => "wifi",
  .ethernet => "ethernet",
  .mobile => "mobile",
  .none => "none",
  .vpn => "vpn",
  .satellite => "satellite",
  .other => "other",
};

ConnectivityResult stringToResult(String string) => switch (string) {
  "bluetooth" => .bluetooth,
  "wifi" => .wifi,
  "ethernet" => .ethernet,
  "mobile" => .mobile,
  "none" => .none,
  "vpn" => .vpn,
  "satellite" => .satellite,
  "other" => .other,
  _ => .other,
};

TimeOfDay minutesToTimeOfDay(int minutes) =>
    TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);

Future<void> saveExternalFile(File file) async {
  final params = SaveFileDialogParams(sourceFilePath: file.path);
  await FlutterFileDialog.saveFile(params: params);
}

Future<void> shareFile(File file) async {
  await SharePlus.instance.share(ShareParams(files: [XFile(file.path)]));
}

Future<bool> showConfirmationDialog(
  BuildContext context, {
  required String description,
  Color? color,
}) async =>
    (await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (_, animaiton, secondaryAnimation) =>
          ConfirmationDialog(description: description, color: color),
    )) ==
    true;

const _backupEncV2Header = [0x54, 0x53, 0x45, 0x32]; // "TSE2"

Future<SecretKey> _deriveBackupKeyV2(String password, List<int> salt) {
  final pbkdf2 = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: 100000,
    bits: 256,
  );
  return pbkdf2.deriveKey(
    secretKey: SecretKey(utf8.encode(password)),
    nonce: salt,
  );
}

Future<Uint8List> encryptWithPassword(List<int> data, String password) async {
  final aes = FlutterAesGcm.with256bits();
  final random = Random.secure();
  final salt = List<int>.generate(16, (_) => random.nextInt(256));
  final key = await _deriveBackupKeyV2(password, salt);
  final eBox = await aes.encrypt(data, secretKey: key);
  return Uint8List.fromList([
    ..._backupEncV2Header,
    ...salt,
    ...eBox.concatenation(),
  ]);
}

Future<List<int>> decryptWithPassword(
  Uint8List encrypted,
  String password,
) async {
  final aes = FlutterAesGcm.with256bits();
  final isV2 = encrypted.length > 20 &&
      encrypted[0] == _backupEncV2Header[0] &&
      encrypted[1] == _backupEncV2Header[1] &&
      encrypted[2] == _backupEncV2Header[2] &&
      encrypted[3] == _backupEncV2Header[3];
  if (isV2) {
    final salt = encrypted.sublist(4, 20);
    final payload = encrypted.sublist(20);
    final box = SecretBox.fromConcatenation(
      payload,
      nonceLength: aes.nonceLength,
      macLength: aes.macAlgorithm.macLength,
    );
    final key = await _deriveBackupKeyV2(password, salt);
    return aes.decrypt(box, secretKey: key);
  }
  // Legacy fallback for backups created before TSE2.
  final box = SecretBox.fromConcatenation(
    encrypted,
    nonceLength: aes.nonceLength,
    macLength: aes.macAlgorithm.macLength,
  );
  final passwordHash = await Sha256().hash(password.codeUnits);
  final key = SecretKey(passwordHash.bytes);
  return aes.decrypt(box, secretKey: key);
}

Future<File> datedSaveFile(String type, String extension) async {
  var tempdir = await getTemporaryDirectory();
  var datePlus = DateTime.now().toIntString();
  var file = File(
    path.join(tempdir.path, 'tsacdop_${type}_$datePlus.$extension'),
  );
  return file;
}


const Map<String, int> _rssMonths = {
  'jan': 1,
  'feb': 2,
  'mar': 3,
  'apr': 4,
  'may': 5,
  'jun': 6,
  'jul': 7,
  'aug': 8,
  'sep': 9,
  'oct': 10,
  'nov': 11,
  'dec': 12,
};

const Map<String, int> _rssTzOffsetsMinutes = {
  'UTC': 0,
  'GMT': 0,
  'UT': 0,
  'Z': 0,
  'EST': -5 * 60,
  'EDT': -4 * 60,
  'CST': -6 * 60,
  'CDT': -5 * 60,
  'MST': -7 * 60,
  'MDT': -6 * 60,
  'PST': -8 * 60,
  'PDT': -7 * 60,
  'AKST': -9 * 60,
  'AKDT': -8 * 60,
  'HST': -10 * 60,
};

final RegExp _rfc2822PubDateRegex = RegExp(
  r'^(?:[A-Za-z]{3}\s*,\s*)?'
  r'(\d{1,2})\s+([A-Za-z]{3})\s+(\d{2,4})'
  r'(?:\s+(\d{1,2}):(\d{2})(?::(\d{2}))?)?'
  r'(?:\s+([+-]\d{4}|[A-Za-z]{1,5}))?$',
);

/// Parses RSS `<pubDate>` strings (RFC 2822 or ISO-8601) into UTC [DateTime],
/// preserving explicit timezone offsets that `webfeed` drops.
DateTime? parseRssPubDate(String? raw) {
  if (raw == null) return null;
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;

  final match = _rfc2822PubDateRegex.firstMatch(trimmed);
  if (match != null) {
    final day = int.tryParse(match.group(1)!);
    final month = _rssMonths[match.group(2)!.toLowerCase()];
    var year = int.tryParse(match.group(3)!);
    if (day == null || month == null || year == null) return null;
    if (year < 100) year += year >= 70 ? 1900 : 2000;

    final hour = int.tryParse(match.group(4) ?? '0') ?? 0;
    final minute = int.tryParse(match.group(5) ?? '0') ?? 0;
    final second = int.tryParse(match.group(6) ?? '0') ?? 0;

    var offsetMinutes = 0;
    final tz = match.group(7);
    if (tz != null && tz.isNotEmpty) {
      if ((tz.startsWith('+') || tz.startsWith('-')) && tz.length == 5) {
        final sign = tz.startsWith('-') ? -1 : 1;
        final tzHours = int.tryParse(tz.substring(1, 3)) ?? 0;
        final tzMins = int.tryParse(tz.substring(3, 5)) ?? 0;
        offsetMinutes = sign * (tzHours * 60 + tzMins);
      } else {
        offsetMinutes = _rssTzOffsetsMinutes[tz.toUpperCase()] ?? 0;
      }
    }
    return DateTime.utc(
      year,
      month,
      day,
      hour,
      minute,
      second,
    ).subtract(Duration(minutes: offsetMinutes));
  }

  return DateTime.tryParse(trimmed)?.toUtc();
}

/// Extracts UTC `<pubDate>` values for each `<item>` in an RSS feed XML string.
List<DateTime?> extractRssItemPubDates(String xmlContent) {
  try {
    final doc = xml.XmlDocument.parse(xmlContent);
    return [
      for (final item in doc.findAllElements('item'))
        parseRssPubDate(item.getElement('pubDate')?.innerText),
    ];
  } catch (_) {
    return const [];
  }
}
