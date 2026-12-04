import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'hive_models.dart';

/// User-safe exception thrown when saving or reading a backup file fails at the OS/picker boundary.
class BackupFileException implements Exception {
  const BackupFileException(this.message);

  final String message;

  @override
  String toString() => 'BackupFileException: $message';
}

enum BackupSaveStatus { saved, cancelled }

/// Structured outcome of a backup file save request.
class BackupSaveResult {
  const BackupSaveResult._({
    required this.status,
    required this.fileName,
    this.filePath,
  });

  const BackupSaveResult.saved({required String fileName, String? filePath})
    : this._(
        status: BackupSaveStatus.saved,
        fileName: fileName,
        filePath: filePath,
      );

  const BackupSaveResult.cancelled({required String fileName})
    : this._(status: BackupSaveStatus.cancelled, fileName: fileName);

  final BackupSaveStatus status;
  final String fileName;
  final String? filePath;

  bool get isSaved => status == BackupSaveStatus.saved;
  bool get isCancelled => status == BackupSaveStatus.cancelled;
}

enum BackupPickStatus { picked, cancelled }

/// Structured outcome of picking and reading a JSON backup file.
class BackupPickResult {
  const BackupPickResult._({
    required this.status,
    this.fileName,
    this.jsonContent,
  });

  const BackupPickResult.picked({
    required String fileName,
    required String jsonContent,
  }) : this._(
         status: BackupPickStatus.picked,
         fileName: fileName,
         jsonContent: jsonContent,
       );

  const BackupPickResult.cancelled()
    : this._(status: BackupPickStatus.cancelled);

  final BackupPickStatus status;
  final String? fileName;
  final String? jsonContent;

  bool get isPicked => status == BackupPickStatus.picked;
  bool get isCancelled => status == BackupPickStatus.cancelled;
}

/// Platform abstraction for saving and picking local JSON backup files.
abstract class BackupFileService {
  Future<BackupSaveResult> saveBackupJson({
    required String jsonContent,
    required String suggestedFileName,
  });

  Future<BackupPickResult> pickBackupJson();
}

/// `file_picker` implementation of [BackupFileService].
class FilePickerBackupFileService implements BackupFileService {
  const FilePickerBackupFileService();

  @override
  Future<BackupSaveResult> saveBackupJson({
    required String jsonContent,
    required String suggestedFileName,
  }) async {
    try {
      final bytes = utf8.encode(jsonContent);
      final isMobile = !kIsWeb && (Platform.isAndroid || Platform.isIOS);
      final savedPath = await FilePicker.platform.saveFile(
        dialogTitle: 'Save Mustard Seed Backup',
        fileName: suggestedFileName,
        type: isMobile ? FileType.any : FileType.custom,
        allowedExtensions: isMobile ? null : const ['json'],
        bytes: bytes,
      );

      if (kIsWeb) {
        // On web, saveFile initiates a browser download and always returns null.
        return BackupSaveResult.saved(fileName: suggestedFileName);
      }

      if (savedPath == null || savedPath.trim().isEmpty) {
        return BackupSaveResult.cancelled(fileName: suggestedFileName);
      }

      if (Platform.isMacOS || Platform.isWindows || Platform.isLinux) {
        await File(savedPath).writeAsBytes(bytes, flush: true);
      }

      return BackupSaveResult.saved(
        fileName: _extractFileName(savedPath, fallback: suggestedFileName),
        filePath: savedPath,
      );
    } on BackupFileException {
      rethrow;
    } catch (error, stackTrace) {
      _logError('Failed to save backup file', error, stackTrace);
      throw const BackupFileException(
        'Could not save the backup file. Please check storage permissions and try again.',
      );
    }
  }

  @override
  Future<BackupPickResult> pickBackupJson() async {
    try {
      FilePickerResult? result;
      try {
        result = await FilePicker.platform.pickFiles(
          dialogTitle: 'Select Mustard Seed Backup',
          type: FileType.custom,
          allowedExtensions: const ['json'],
          allowMultiple: false,
          withData: kIsWeb,
        );
      } on PlatformException {
        result = await FilePicker.platform.pickFiles(
          dialogTitle: 'Select Mustard Seed Backup',
          type: FileType.any,
          allowMultiple: false,
          withData: kIsWeb,
        );
      }

      if (result == null || result.files.isEmpty) {
        return const BackupPickResult.cancelled();
      }

      final file = result.files.first;
      if (file.size > BackupPayload.maxBackupSizeBytes) {
        throw const BackupValidationException(
          'Backup file exceeds the 10 MB size limit.',
        );
      }

      final pickedBytes = file.bytes;
      final pickedPath = file.path;
      final Uint8List bytes;
      if (pickedBytes != null) {
        bytes = pickedBytes;
      } else if (!kIsWeb && pickedPath != null && pickedPath.isNotEmpty) {
        final ioFile = File(pickedPath);
        if (!await ioFile.exists()) {
          throw const BackupFileException(
            'Selected backup file could not be accessed.',
          );
        }
        final length = await ioFile.length();
        if (length > BackupPayload.maxBackupSizeBytes) {
          throw const BackupValidationException(
            'Backup file exceeds the 10 MB size limit.',
          );
        }
        bytes = await ioFile.readAsBytes();
      } else {
        throw const BackupFileException(
          'Could not read the selected backup file.',
        );
      }

      if (bytes.length > BackupPayload.maxBackupSizeBytes) {
        throw const BackupValidationException(
          'Backup file exceeds the 10 MB size limit.',
        );
      }

      final String jsonContent;
      try {
        jsonContent = utf8.decode(bytes);
      } on FormatException {
        throw const BackupValidationException(
          'Selected file is not valid UTF-8 text.',
        );
      }

      return BackupPickResult.picked(
        fileName: file.name,
        jsonContent: jsonContent,
      );
    } on BackupValidationException {
      rethrow;
    } on BackupFileException {
      rethrow;
    } catch (error, stackTrace) {
      _logError('Failed to pick backup file', error, stackTrace);
      throw const BackupFileException(
        'Could not open the selected backup file. Please try again.',
      );
    } finally {
      if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
        try {
          await FilePicker.platform.clearTemporaryFiles();
        } catch (error, stackTrace) {
          _logError(
            'Failed to clear temporary backup picker files',
            error,
            stackTrace,
          );
        }
      }
    }
  }

  static String _extractFileName(String path, {required String fallback}) {
    if (path.startsWith('content://')) {
      return fallback;
    }
    final normalized = path.replaceAll('\\', '/');
    final lastSlash = normalized.lastIndexOf('/');
    if (lastSlash == -1 || lastSlash == normalized.length - 1) {
      return fallback;
    }
    var candidate = normalized.substring(lastSlash + 1).trim();
    if (candidate.contains(':')) {
      final afterColon = candidate.substring(candidate.lastIndexOf(':') + 1).trim();
      if (afterColon.toLowerCase().endsWith('.json')) {
        candidate = afterColon;
      } else {
        return fallback;
      }
    }
    return candidate.isEmpty ? fallback : candidate;
  }

  static void _logError(
    String message,
    Object error,
    StackTrace stackTrace,
  ) {
    developer.log(
      jsonEncode({
        'timestamp': DateTime.now().toUtc().toIso8601String(),
        'level': 'error',
        'message': message,
        'errorType': error.runtimeType.toString(),
        'errorMessage': error.toString(),
      }),
      name: 'BackupFileService',
      error: error,
      stackTrace: stackTrace,
    );
  }
}
