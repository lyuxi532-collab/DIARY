import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../errors/failure.dart';
import '../errors/result.dart';

/// Owns the app-private attachment tree from PRD §9.3:
///
/// ```
/// application_support/journal/
///   attachments/<uuid>.<ext>
///   thumbnails/
///   temp/
/// ```
class AttachmentStore {
  AttachmentStore({required Uuid uuid}) : _uuid = uuid;

  final Uuid _uuid;
  Directory? _root;

  Future<Directory> root() async {
    final cached = _root;
    if (cached != null) {
      return cached;
    }
    final support = await getApplicationSupportDirectory();
    final dir = Directory('${support.path}${Platform.pathSeparator}journal');
    await _ensure(dir);
    await _ensure(Directory('${dir.path}${Platform.pathSeparator}attachments'));
    await _ensure(Directory('${dir.path}${Platform.pathSeparator}thumbnails'));
    await _ensure(Directory('${dir.path}${Platform.pathSeparator}temp'));
    _root = dir;
    return dir;
  }

  Future<void> _ensure(Directory dir) async {
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
  }

  Future<Directory> attachmentsDir() async {
    final base = await root();
    return Directory('${base.path}${Platform.pathSeparator}attachments');
  }

  /// Resolves a stored relative path against the private root.
  Future<File> resolve(String relativePath) async {
    final base = await root();
    return File('${base.path}${Platform.pathSeparator}$relativePath');
  }

  /// Copies the picked bytes into the private tree with a UUID name.
  ///
  /// Write order follows PRD §8.6: temp file → checksum → atomic move → the
  /// caller commits the database row afterwards.
  Future<Result<StoredAttachment>> store({
    required String entryId,
    required Uint8List bytes,
    required String extension,
    required String mimeType,
  }) async {
    final id = _uuid.v4();
    final tempDir = Directory(
      '${(await root()).path}${Platform.pathSeparator}temp',
    );
    final safeExt = extension.isEmpty ? 'jpg' : extension.replaceAll('.', '');
    final tempFile = File(
      '${tempDir.path}${Platform.pathSeparator}$id.$safeExt',
    );
    try {
      await tempFile.writeAsBytes(bytes, flush: true);
      final digest = sha256.convert(bytes).toString();
      final target = File(
        '${(await attachmentsDir()).path}${Platform.pathSeparator}$id.$safeExt',
      );
      await tempFile.rename(target.path);
      final dimensions = await _decodeSize(bytes);
      return Ok(
        StoredAttachment(
          id: id,
          entryId: entryId,
          relativePath: 'attachments/$id.$safeExt',
          mimeType: mimeType,
          fileSize: bytes.length,
          sha256: digest,
          width: dimensions?.width.round(),
          height: dimensions?.height.round(),
        ),
      );
    } on FileSystemException catch (error, stack) {
      if (await tempFile.exists()) {
        await tempFile.delete();
      }
      return Err(AttachmentFailure(cause: error, stackTrace: stack));
    }
  }

  /// Writes bytes at an existing relative path (used by backup restore).
  Future<void> writeRelative(String relativePath, Uint8List bytes) async {
    final file = await resolve(relativePath);
    await file.writeAsBytes(bytes, flush: true);
  }

  Future<void> deleteRelativePath(String relativePath) async {
    final file = await resolve(relativePath);
    if (await file.exists()) {
      await file.delete();
    }
  }

  Future<int> totalOccupiedBytes() async {
    final dir = await attachmentsDir();
    var total = 0;
    await for (final entity in dir.list(recursive: true)) {
      if (entity is File) {
        total += await entity.length();
      }
    }
    return total;
  }

  Future<ui.Size?> _decodeSize(Uint8List bytes) async {
    try {
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      final descriptor = await ui.ImageDescriptor.encoded(buffer);
      final size = ui.Size(
        descriptor.width.toDouble(),
        descriptor.height.toDouble(),
      );
      descriptor.dispose();
      buffer.dispose();
      return size;
    } catch (_) {
      // A broken image still gets stored; the UI shows a repair placeholder.
      return null;
    }
  }
}

class StoredAttachment {
  const StoredAttachment({
    required this.id,
    required this.entryId,
    required this.relativePath,
    required this.mimeType,
    required this.fileSize,
    required this.sha256,
    this.width,
    this.height,
  });

  final String id;
  final String entryId;
  final String relativePath;
  final String mimeType;
  final int fileSize;
  final String sha256;
  final int? width;
  final int? height;
}
