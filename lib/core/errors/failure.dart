/// Typed failures carry a stable code and typed params, never a localized
/// string: the UI resolves the code into copy through ARB.
sealed class Failure {
  const Failure({required this.code, this.cause, this.stackTrace});

  /// Stable machine code, e.g. `persist.write_failed`.
  final String code;
  final Object? cause;
  final StackTrace? stackTrace;

  @override
  String toString() => '$runtimeType($code)';
}

class PersistFailure extends Failure {
  const PersistFailure({String? code, super.cause, super.stackTrace})
    : super(code: code ?? 'persist.write_failed');
}

class InvalidInputFailure extends Failure {
  const InvalidInputFailure([String? detail])
    : super(code: 'input.invalid', cause: detail);
}

class NotFoundFailure extends Failure {
  const NotFoundFailure({super.cause, super.stackTrace})
    : super(code: 'persist.not_found');
}

class AttachmentFailure extends Failure {
  const AttachmentFailure({String? code, super.cause, super.stackTrace})
    : super(code: code ?? 'attachment.io_failed');
}

class BackupFailure extends Failure {
  const BackupFailure({String? code, super.cause, super.stackTrace})
    : super(code: code ?? 'backup.invalid');
}

class ImportFailure extends Failure {
  const ImportFailure({String? code, super.cause, super.stackTrace})
    : super(code: code ?? 'import.failed');
}
