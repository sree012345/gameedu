import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:game_edu/common/theme/app_palette.dart';
import 'package:url_launcher/url_launcher.dart';

import 'lesson_video.dart';

void showClassSnack(ScaffoldMessengerState messenger, String text) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppPalette.authTextPrimaryColor,
      ),
    );
}

/// Opens a file or link in the phone's viewer or browser.
Future<void> viewFile(BuildContext context, String source) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    final url = await LessonVideoSource.resolve(source);
    final opened = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!opened) showClassSnack(messenger, 'Could not open the file');
  } catch (_) {
    showClassSnack(messenger, 'Could not open the file');
  }
}

/// Downloads a file and lets the student choose where to save it.
Future<void> downloadFile(
  BuildContext context, {
  required String source,
  required String title,
  required String type,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 20);

  try {
    showClassSnack(messenger, 'Downloading…');
    final url = await LessonVideoSource.resolve(source);
    final request = await client.getUrl(Uri.parse(url));
    final response = await request.close();
    if (response.statusCode != 200) throw const HttpException('Bad response');
    final bytes = await consolidateHttpClientResponseBytes(response);

    final path = Uri.parse(url).path;
    final last = path.split('/').last;
    final extension = last.contains('.')
        ? last.split('.').last
        : (type == 'pdf' ? 'pdf' : 'bin');
    final name = title.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');

       final saved = await FilePicker.platform.saveFile(
      fileName: '$name.$extension',
      bytes: bytes,
    );
    messenger.hideCurrentSnackBar();
    if (saved != null) showClassSnack(messenger, 'File saved');
  } catch (_) {
    showClassSnack(messenger, 'Download failed. Please try again');
  } finally {
    client.close();
  }
}