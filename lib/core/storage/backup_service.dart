import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:share_plus/share_plus.dart';

import '../errors/failure.dart';
import '../errors/result.dart';
import '../utils/clock.dart';
import '../utils/local_date.dart';
import '../../features/journal/data/journal_repository.dart';
import '../../features/journal/domain/journal_entry.dart';
import '../../features/journal/domain/restorable_entry.dart';
import 'attachment_store.dart';
import 'markdown_codec.dart';

/// One parsed file waiting for the user's confirmation (FR-028 preflight).
class PlannedImportEntry {
  PlannedImportEntry({
    required this.entry,
    this.imageFiles = const [],
  });

  final RestorableEntry entry;

  /// Image sources referenced by the Markdown, resolved next to the file.
  final List<({String src, File file})> imageFiles;
}

class ImportPlan {
  const ImportPlan({
    required this.entries,
    required this.conflictCount,
    required this.skippedFiles,
  });

  final List<PlannedImportEntry> entries;
  final int conflictCount;
  final List<String> skippedFiles;

  int get entryCount => entries.length;
  int get imageCount =>
      entries.fold(0, (sum, planned) => sum + planned.imageFiles.length);
}

/// Versioned, checksummed backup + open-format export/import (FR-021/022/023).
///
/// A backup is the exact round-trippable archive; Markdown export keeps the
/// formatting and image references but is never a restore source.
class BackupService {
  BackupService({
    required JournalRepository repository,
    required AttachmentStore attachments,
    required Clock clock,
  }) : _repository = repository,
       _attachments = attachments,
       _clock = clock;

  static const int formatVersion = 1;
  static const int schemaVersion = 3;

  final JournalRepository _repository;
  final AttachmentStore _attachments;
  final Clock _clock;

  Future<Directory> _outputDir() async {
    final root = await _attachments.root();
    final dir = Directory('${root.path}${Platform.pathSeparator}backups');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  String _stamp(DateTime time) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${time.year}${two(time.month)}${two(time.day)}-'
        '${two(time.hour)}${two(time.minute)}';
  }

  /// Builds the archive: manifest + entries.json + attachment files.
  Future<Result<File>> createBackup() async {
    try {
      final entries = await _repository.entriesForExport();
      final attachments = await _repository.allAttachments();
      final tags = await _repository.tagsForBackup();
      final entryTags = await _repository.entryTagsForBackup();
      final relations = await _repository.entryRelationsForBackup();
      final properties = await _repository.entryPropertiesForBackup();
      final templates = await _repository.entryTemplatesForBackup();

      final attachmentPayload = <Map<String, Object?>>[];
      final archive = Archive();
      for (final attachment in attachments) {
        final file = await _attachments.resolve(attachment.relativePath);
        if (!await file.exists()) {
          continue;
        }
        final bytes = await file.readAsBytes();
        attachmentPayload.add(<String, Object?>{
          'id': attachment.id,
          'entryId': attachment.entryId,
          'relativePath': attachment.relativePath,
          'mimeType': attachment.mimeType,
          'fileSize': attachment.fileSize,
          'sha256': sha256.convert(bytes).toString(),
        });
        archive.addFile(
          ArchiveFile(
            'attachments/${attachment.id}${_extensionOf(attachment.relativePath)}',
            bytes.length,
            bytes,
          ),
        );
      }

      final payload = <String, Object?>{
        'formatVersion': formatVersion,
        'schemaVersion': schemaVersion,
        'appVersion': '1.0.0',
        'exportedAtUtc': _clock.now().toUtc().toIso8601String(),
        'entries': [
          for (final entry in entries)
            <String, Object?>{
              'id': entry.id,
              'title': entry.title,
              'localDate': entry.localDate.toIso(),
              'createdAt': entry.createdAt.toIso8601String(),
              'updatedAt': entry.updatedAt.toIso8601String(),
              'contentDelta': entry.contentDelta,
              'plainText': entry.plainText,
              'isFavorite': entry.isFavorite,
            },
        ],
        'attachments': attachmentPayload,
        'tags': [
          for (final tag in tags)
            <String, Object?>{
              'id': tag.id,
              'name': tag.name,
              'createdAt': tag.createdAt,
            },
        ],
        'entryTags': [
          for (final link in entryTags)
            <String, Object?>{
              'entryId': link.entryId,
              'tagId': link.tagId,
            },
        ],
        'relations': [
          for (final relation in relations)
            <String, Object?>{
              'sourceId': relation.sourceId,
              'targetId': relation.targetId,
              'createdAt': relation.createdAt,
            },
        ],
        'properties': [
          for (final property in properties)
            <String, Object?>{
              'entryId': property.entryId,
              'key': property.key,
              'value': property.value,
            },
        ],
        'templates': [
          for (final template in templates)
            <String, Object?>{
              'id': template.id,
              'name': template.name,
              'contentDelta': template.contentDelta,
              'createdAt': template.createdAt,
            },
        ],
      };

      final payloadBytes = utf8.encode(jsonEncode(payload));
      final checksum = sha256.convert(payloadBytes).toString();
      final manifest = <String, Object?>{
        'format': 'pagelog-backup',
        'formatVersion': formatVersion,
        'schemaVersion': schemaVersion,
        'createdAtUtc': _clock.now().toUtc().toIso8601String(),
        'entryCount': entries.length,
        'attachmentCount': attachmentPayload.length,
        'payloadSha256': checksum,
      };
      final manifestBytes = utf8.encode(jsonEncode(manifest));

      archive.addFile(
        ArchiveFile('manifest.json', manifestBytes.length, manifestBytes),
      );
      archive.addFile(
        ArchiveFile('entries.json', payloadBytes.length, payloadBytes),
      );

      final zip = ZipEncoder().encode(archive);
      final dir = await _outputDir();
      final file = File(
        '${dir.path}${Platform.pathSeparator}pagelog-backup-'
        '${_stamp(_clock.now())}.zip',
      );
      await file.writeAsBytes(zip, flush: true);
      return Ok(file);
    } catch (error, stack) {
      return Err(BackupFailure(cause: error, stackTrace: stack));
    }
  }

  /// Verifies the archive first; only then replaces the database in one
  /// transaction (FR-022: a failed restore must not damage the current data).
  Future<Result<int>> restore(File backupFile) async {
    try {
      final bytes = await backupFile.readAsBytes();
      final archive = ZipDecoder().decodeBytes(bytes);
      final manifestFile = archive.findFile('manifest.json');
      if (manifestFile == null) {
        return const Err(BackupFailure(code: 'backup.missing_manifest'));
      }
      final manifest = jsonDecode(
        utf8.decode(manifestFile.content as List<int>),
      ) as Map<String, Object?>;
      if (manifest['format'] != 'pagelog-backup') {
        return const Err(BackupFailure(code: 'backup.wrong_format'));
      }
      final version = manifest['schemaVersion'] as int? ?? 0;
      if (version > schemaVersion) {
        return const Err(BackupFailure(code: 'backup.newer_schema'));
      }
      final payloadFile = archive.findFile('entries.json');
      if (payloadFile == null) {
        return const Err(BackupFailure(code: 'backup.missing_payload'));
      }
      final payloadBytes = payloadFile.content as List<int>;
      final checksum = sha256.convert(payloadBytes).toString();
      if (checksum != manifest['payloadSha256']) {
        return const Err(BackupFailure(code: 'backup.checksum_mismatch'));
      }
      final payload =
          jsonDecode(utf8.decode(payloadBytes)) as Map<String, Object?>;
      final entries = (payload['entries'] as List<Object?>? ?? const [])
          .whereType<Map<String, Object?>>()
          .map(_entryFromJson)
          .toList();

      // Write attachment bytes first, then commit rows, then clean up leftovers.
      final written = <String>[];
      for (final raw in payload['attachments'] as List<Object?>? ?? const []) {
        if (raw is! Map<String, Object?>) {
          continue;
        }
        final id = raw['id'] as String?;
        final relativePath = raw['relativePath'] as String?;
        if (id == null || relativePath == null) {
          continue;
        }
        final file = archive.findFile(
          'attachments/$id${_extensionOf(relativePath)}',
        );
        if (file == null) {
          continue;
        }
        await _attachments.writeRelative(
          relativePath,
          Uint8List.fromList(file.content as List<int>),
        );
        written.add(relativePath);
      }

      final restoredAttachments = <RestorableAttachment>[];
      for (final raw in payload['attachments'] as List<Object?>? ?? const []) {
        if (raw is! Map<String, Object?>) {
          continue;
        }
        final id = raw['id'] as String?;
        final entryId = raw['entryId'] as String?;
        final relativePath = raw['relativePath'] as String?;
        if (id == null || entryId == null || relativePath == null) {
          continue;
        }
        restoredAttachments.add(
          RestorableAttachment(
            id: id,
            entryId: entryId,
            relativePath: relativePath,
            mimeType: raw['mimeType'] as String? ?? 'image/jpeg',
            fileSize: (raw['fileSize'] as num?)?.toInt() ?? 0,
            sha256: raw['sha256'] as String? ?? '',
          ),
        );
      }
      final tags = <RestorableTag>[
        for (final raw in payload['tags'] as List<Object?>? ?? const [])
          if (raw is Map<String, Object?> &&
              raw['id'] is String &&
              raw['name'] is String)
            RestorableTag(
              id: raw['id'] as String,
              name: raw['name'] as String,
              createdAt: (raw['createdAt'] as num?)?.toInt() ?? 0,
            ),
      ];
      final entryTags = <RestorableEntryTag>[
        for (final raw in payload['entryTags'] as List<Object?>? ?? const [])
          if (raw is Map<String, Object?> &&
              raw['entryId'] is String &&
              raw['tagId'] is String)
            RestorableEntryTag(
              entryId: raw['entryId'] as String,
              tagId: raw['tagId'] as String,
            ),
      ];
      final relations = <RestorableEntryRelation>[
        for (final raw in payload['relations'] as List<Object?>? ?? const [])
          if (raw is Map<String, Object?> &&
              raw['sourceId'] is String &&
              raw['targetId'] is String)
            RestorableEntryRelation(
              sourceId: raw['sourceId'] as String,
              targetId: raw['targetId'] as String,
              createdAt: (raw['createdAt'] as num?)?.toInt() ?? 0,
            ),
      ];
      final properties = <RestorableEntryProperty>[
        for (final raw in payload['properties'] as List<Object?>? ?? const [])
          if (raw is Map<String, Object?> &&
              raw['entryId'] is String &&
              raw['key'] is String)
            RestorableEntryProperty(
              entryId: raw['entryId'] as String,
              key: raw['key'] as String,
              value: raw['value'] as String? ?? '',
            ),
      ];
      final templates = <RestorableEntryTemplate>[
        for (final raw in payload['templates'] as List<Object?>? ?? const [])
          if (raw is Map<String, Object?> &&
              raw['id'] is String &&
              raw['name'] is String &&
              raw['contentDelta'] is String)
            RestorableEntryTemplate(
              id: raw['id'] as String,
              name: raw['name'] as String,
              contentDelta: raw['contentDelta'] as String,
              createdAt: (raw['createdAt'] as num?)?.toInt() ?? 0,
            ),
      ];
      final result = await _repository.restoreAll(
        entries: entries,
        attachments: restoredAttachments,
        tags: tags,
        entryTags: entryTags,
        relations: relations,
        properties: properties,
        templates: templates,
      );
      if (!result.isOk) {
        for (final path in written) {
          await _attachments.deleteRelativePath(path);
        }
        return Err(result.failureOrNull ?? const BackupFailure());
      }
      return Ok(entries.length);
    } catch (error, stack) {
      return Err(BackupFailure(cause: error, stackTrace: stack));
    }
  }

  /// Human-readable JSON export (still restorable through import).
  Future<Result<File>> exportJson() async {
    final backup = await createBackup();
    return switch (backup) {
      Ok(:final value) => Ok(value),
      Err(:final failure) => Err(failure),
    };
  }

  /// Markdown report: one file per entry plus the referenced images, zipped.
  /// Formatting survives (FR-023); never a restore source.
  Future<Result<File>> exportMarkdown() async {
    try {
      final entries = await _repository.entriesForExport();
      final attachments = await _repository.allAttachments();
      final paths = <String, String>{
        for (final attachment in attachments)
          attachment.id:
              'attachments/${attachment.id}${_extensionOf(attachment.relativePath)}',
      };
      final archive = Archive();
      for (final entry in entries) {
        archive.addFile(
          _markdownArchiveFile(entry, paths),
        );
      }
      for (final attachment in attachments) {
        final file = await _attachments.resolve(attachment.relativePath);
        if (!await file.exists()) {
          continue;
        }
        final bytes = await file.readAsBytes();
        archive.addFile(
          ArchiveFile(paths[attachment.id]!, bytes.length, bytes),
        );
      }
      final zip = ZipEncoder().encode(archive);
      final dir = await _outputDir();
      final file = File(
        '${dir.path}${Platform.pathSeparator}pagelog-markdown-'
        '${_stamp(_clock.now())}.zip',
      );
      await file.writeAsBytes(zip, flush: true);
      return Ok(file);
    } catch (error, stack) {
      return Err(BackupFailure(cause: error, stackTrace: stack));
    }
  }

  /// One entry as a shareable .md file (reader / editor menu).
  Future<Result<File>> exportEntryMarkdown(JournalEntry entry) async {
    try {
      final attachments = await _repository.attachmentsFor(entry.id);
      final paths = <String, String>{
        for (final attachment in attachments)
          attachment.id:
              'attachments/${attachment.id}${_extensionOf(attachment.relativePath)}',
      };
      final archiveFile = _markdownArchiveFile(entry, paths);
      final dir = await _outputDir();
      final file = File(
        '${dir.path}${Platform.pathSeparator}${archiveFile.name}',
      );
      await file.writeAsBytes(archiveFile.content as List<int>, flush: true);
      return Ok(file);
    } catch (error, stack) {
      return Err(BackupFailure(cause: error, stackTrace: stack));
    }
  }

  ArchiveFile _markdownArchiveFile(
    JournalEntry entry,
    Map<String, String> paths,
  ) {
    final buffer = StringBuffer();
    if (entry.hasTitle) {
      buffer.writeln('# ${entry.title}');
      buffer.writeln();
    }
    buffer.writeln('_${entry.localDate.toIso()}_');
    buffer.writeln();
    buffer.write(
      deltaToMarkdown(
        entry.contentDelta,
        imageResolver: (id) => paths[id] ?? id,
      ),
    );
    final safeName = (entry.hasTitle ? entry.title! : 'entry')
        .replaceAll(RegExp(r'[\\/:*?"<>|\s]+'), '-')
        .trim();
    final bytes = utf8.encode(buffer.toString());
    return ArchiveFile(
      '${entry.localDate.toIso()}-${safeName.isEmpty ? entry.id : safeName}.md',
      bytes.length,
      bytes,
    );
  }

  /// FR-028 preflight: parse everything first so the user sees counts and
  /// conflicts before a single row is written.
  Future<Result<ImportPlan>> preflightImport(List<File> files) async {
    try {
      final planned = <PlannedImportEntry>[];
      final skipped = <String>[];
      var conflicts = 0;
      for (final file in files) {
        final name = file.uri.pathSegments.last.toLowerCase();
        if (name.endsWith('.md') || name.endsWith('.markdown')) {
          final content = await file.readAsString();
          final stat = await file.stat();
          final parsed = _parseMarkdownFile(content, name, stat.modified);
          if (await _repository.findById(parsed.entry.id) != null) {
            conflicts++;
          }
          final images = <({String src, File file})>[];
          for (final src in parsed.imageSrcs) {
            final imageFile = File(
              '${file.parent.path}${Platform.pathSeparator}$src',
            );
            if (await imageFile.exists()) {
              images.add((src: src, file: imageFile));
            }
          }
          planned.add(
            PlannedImportEntry(entry: parsed.entry, imageFiles: images),
          );
        } else if (name.endsWith('.json')) {
          final decoded = jsonDecode(await file.readAsString());
          if (decoded is! Map<String, Object?> ||
              decoded['entries'] is! List) {
            skipped.add(file.uri.pathSegments.last);
            continue;
          }
          for (final raw in decoded['entries'] as List<Object?>) {
            if (raw is! Map<String, Object?>) {
              continue;
            }
            final entry = _entryFromJson(raw);
            if (await _repository.findById(entry.id) != null) {
              conflicts++;
            }
            planned.add(PlannedImportEntry(entry: entry));
          }
        } else {
          skipped.add(file.uri.pathSegments.last);
        }
      }
      return Ok(
        ImportPlan(
          entries: planned,
          conflictCount: conflicts,
          skippedFiles: skipped,
        ),
      );
    } catch (error, stack) {
      return Err(ImportFailure(cause: error, stackTrace: stack));
    }
  }

  /// Commits a confirmed plan in one transaction; attachment bytes written
  /// before the commit are removed again if the transaction fails.
  Future<Result<int>> commitImport(ImportPlan plan) async {
    final written = <String>[];
    try {
      final entries = <RestorableEntry>[];
      final attachments = <RestorableAttachment>[];
      for (final planned in plan.entries) {
        var entry = planned.entry;
        if (planned.imageFiles.isNotEmpty) {
          final idBySrc = <String, String>{};
          for (final image in planned.imageFiles) {
            final bytes = await image.file.readAsBytes();
            final stored = await _attachments.store(
              entryId: entry.id,
              bytes: bytes,
              extension: _extensionOf(image.file.path).replaceFirst('.', ''),
              mimeType: _mimeForPath(image.file.path),
            );
            if (stored case Ok(:final value)) {
              idBySrc[image.src] = value.id;
              written.add(value.relativePath);
              attachments.add(
                RestorableAttachment(
                  id: value.id,
                  entryId: entry.id,
                  relativePath: value.relativePath,
                  mimeType: value.mimeType,
                  fileSize: value.fileSize,
                  sha256: value.sha256,
                ),
              );
            }
          }
          entry = _resolveImageEmbeds(entry, idBySrc);
        }
        entries.add(entry);
      }
      final result = await _repository.importEntries(
        entries: entries,
        attachments: attachments,
      );
      if (!result.isOk) {
        for (final path in written) {
          await _attachments.deleteRelativePath(path);
        }
        return Err(result.failureOrNull ?? const ImportFailure());
      }
      return result;
    } catch (error, stack) {
      for (final path in written) {
        await _attachments.deleteRelativePath(path);
      }
      return Err(ImportFailure(cause: error, stackTrace: stack));
    }
  }

  /// Convenience path used by tests and callers without a confirmation UI.
  Future<Result<int>> importFiles(List<File> files) async {
    final plan = await preflightImport(files);
    return switch (plan) {
      Ok(:final value) => await commitImport(value),
      Err(:final failure) => Err(failure),
    };
  }

  ({RestorableEntry entry, List<String> imageSrcs}) _parseMarkdownFile(
    String content,
    String fileName,
    DateTime modified,
  ) {
    var body = content.replaceAll('\r\n', '\n');
    // Front matter, if present, is metadata — not prose.
    final frontMatter = RegExp(r'^---\n([\s\S]*?)\n---\n').firstMatch(body);
    String? frontMatterDate;
    if (frontMatter != null) {
      frontMatterDate = RegExp(
        r'date:\s*(\d{4}-\d{2}-\d{2})',
      ).firstMatch(frontMatter.group(1)!)?.group(1);
      body = body.substring(frontMatter.end);
    }
    final lines = body.split('\n');
    String? title;
    var bodyStart = 0;
    if (lines.isNotEmpty && lines.first.startsWith('# ')) {
      title = lines.first.substring(2).trim();
      bodyStart = 1;
    }
    var rest = lines.skip(bodyStart).join('\n');
    // Our own export stamps the owning day on a line of its own.
    final stamp = RegExp(r'^_(\d{4}-\d{2}-\d{2})_\s*$', multiLine: true)
        .firstMatch(rest);
    final date =
        DateTime.tryParse(frontMatterDate ?? '') ??
        (stamp != null ? DateTime.tryParse(stamp.group(1)!) : null) ??
        DateTime.tryParse(
          RegExp(r'(\d{4}-\d{2}-\d{2})').firstMatch(fileName)?.group(1) ?? '',
        ) ??
        modified;
    if (stamp != null) {
      rest = rest.replaceFirst(stamp.group(0)!, '');
    }
    final parsed = markdownToDelta(rest.trim());
    final now = _clock.now().toUtc();
    return (
      entry: RestorableEntry(
        id: 'md-${sha256.convert(utf8.encode('$fileName\n$body'))}',
        title: title,
        localDate: LocalDate.fromDateTime(date),
        createdAt: now,
        updatedAt: now,
        contentDelta: parsed.contentDelta,
        plainText: parsed.plainText,
      ),
      imageSrcs: parsed.imageSrcs,
    );
  }

  RestorableEntry _resolveImageEmbeds(
    RestorableEntry entry,
    Map<String, String> idBySrc,
  ) {
    final ops = jsonDecode(entry.contentDelta) as List<Object?>;
    final resolved = <Object?>[];
    for (final raw in ops) {
      if (raw is Map<String, Object?> &&
          raw['insert'] is Map<String, Object?>) {
        final insert = raw['insert'] as Map<String, Object?>;
        if (insert[imageEmbedType] case final String src) {
          final id = idBySrc[src];
          resolved.add(
            id == null
                ? <String, Object?>{'insert': '[image: $src]'}
                : <String, Object?>{
                    'insert': <String, Object?>{imageEmbedType: id},
                  },
          );
          continue;
        }
      }
      resolved.add(raw);
    }
    final plainBuffer = StringBuffer();
    for (final op in resolved) {
      if (op is Map<String, Object?>) {
        final insert = op['insert'];
        plainBuffer.write(insert is String ? insert : '￼');
      }
    }
    return RestorableEntry(
      id: entry.id,
      title: entry.title,
      localDate: entry.localDate,
      createdAt: entry.createdAt,
      updatedAt: entry.updatedAt,
      contentDelta: jsonEncode(resolved),
      plainText: plainBuffer.toString(),
      favoriteAt: entry.favoriteAt,
    );
  }

  RestorableEntry _entryFromJson(Map<String, Object?> raw) {
    return RestorableEntry(
      id: raw['id'] as String? ?? '',
      title: raw['title'] as String?,
      localDate: LocalDate.parseOrEpoch(raw['localDate'] as String? ?? ''),
      createdAt:
          DateTime.tryParse(raw['createdAt'] as String? ?? '')?.toUtc() ??
          _clock.now().toUtc(),
      updatedAt:
          DateTime.tryParse(raw['updatedAt'] as String? ?? '')?.toUtc() ??
          _clock.now().toUtc(),
      contentDelta:
          raw['contentDelta'] as String? ?? JournalRepository.emptyDelta,
      plainText: raw['plainText'] as String? ?? '',
      favoriteAt: raw['isFavorite'] == true
          ? _clock.now().toUtc().millisecondsSinceEpoch
          : null,
    );
  }

  String _extensionOf(String path) {
    final index = path.lastIndexOf('.');
    return index < 0 ? '.jpg' : path.substring(index);
  }

  String _mimeForPath(String path) {
    switch (_extensionOf(path).toLowerCase()) {
      case '.png':
        return 'image/png';
      case '.webp':
        return 'image/webp';
      case '.gif':
        return 'image/gif';
      default:
        return 'image/jpeg';
    }
  }

  /// Shares a produced file through the platform share sheet.
  Future<void> share(File file) async {
    await SharePlus.instance.share(
      ShareParams(files: <XFile>[XFile(file.path)]),
    );
  }
}