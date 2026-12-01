import 'dart:io';

enum PortablePathViolation {
  emptyPath,
  relativePath,
  ambiguousSegments,
  outsideBoundary,
  repositoryOverlap,
}

class PortablePathGuardException implements Exception {
  const PortablePathGuardException({
    required this.violation,
    required this.path,
    this.boundary,
  });

  final PortablePathViolation violation;
  final String path;
  final String? boundary;

  @override
  String toString() {
    final scope = boundary == null ? '' : ' (boundary: $boundary)';
    return 'Portable path ${violation.name}: $path$scope';
  }
}

class PortablePathGuard {
  const PortablePathGuard._();

  static String canonicalizeLexical(String path) {
    final trimmed = path.trim();
    if (trimmed.isEmpty) {
      throw const PortablePathGuardException(
        violation: PortablePathViolation.emptyPath,
        path: '',
      );
    }
    final absolute = File(trimmed).absolute;
    final normalized = absolute.uri.normalizePath().toFilePath(
      windows: Platform.isWindows,
    );
    return _withoutTrailingSeparator(normalized);
  }

  static Future<String> canonicalizeResolved(String path) async {
    _ensureSafeAbsoluteInput(path);
    final lexical = canonicalizeLexical(path);
    var probe = lexical;
    final missingSegments = <String>[];
    while (await FileSystemEntity.type(probe, followLinks: false) ==
        FileSystemEntityType.notFound) {
      final parent = File(probe).parent.path;
      if (_samePath(parent, probe)) {
        return lexical;
      }
      missingSegments.insert(0, _lastSegment(probe));
      probe = parent;
    }
    var resolved = await File(probe).resolveSymbolicLinks();
    for (final segment in missingSegments) {
      resolved = '$resolved${Platform.pathSeparator}$segment';
    }
    return canonicalizeLexical(resolved);
  }

  static bool isSameOrWithin(String candidate, String root) {
    final normalizedCandidate = _normalizeForComparison(candidate);
    final normalizedRoot = _normalizeForComparison(root);
    if (normalizedCandidate == normalizedRoot) return true;
    final prefix = normalizedRoot.endsWith(Platform.pathSeparator)
        ? normalizedRoot
        : '$normalizedRoot${Platform.pathSeparator}';
    return normalizedCandidate.startsWith(prefix);
  }

  static Future<String> requireWithin({
    required String path,
    required String root,
    bool allowRoot = false,
  }) async {
    _ensureSafeAbsoluteInput(path);
    final resolvedPath = await canonicalizeResolved(path);
    final resolvedRoot = await canonicalizeResolved(root);
    if (!isSameOrWithin(resolvedPath, resolvedRoot) ||
        (!allowRoot && _samePath(resolvedPath, resolvedRoot))) {
      throw PortablePathGuardException(
        violation: PortablePathViolation.outsideBoundary,
        path: resolvedPath,
        boundary: resolvedRoot,
      );
    }
    return resolvedPath;
  }

  static Future<String> requireWithinAny({
    required String path,
    required Iterable<String> roots,
    bool allowRoot = false,
  }) async {
    _ensureSafeAbsoluteInput(path);
    final resolvedPath = await canonicalizeResolved(path);
    PortablePathGuardException? lastFailure;
    for (final root in roots) {
      final resolvedRoot = await canonicalizeResolved(root);
      if (isSameOrWithin(resolvedPath, resolvedRoot) &&
          (allowRoot || !_samePath(resolvedPath, resolvedRoot))) {
        return resolvedPath;
      }
      lastFailure = PortablePathGuardException(
        violation: PortablePathViolation.outsideBoundary,
        path: resolvedPath,
        boundary: resolvedRoot,
      );
    }
    throw lastFailure ??
        PortablePathGuardException(
          violation: PortablePathViolation.outsideBoundary,
          path: resolvedPath,
        );
  }

  static Future<void> rejectRepositoryOverlap({
    required String path,
    String? repositoryPath,
  }) async {
    if (repositoryPath == null || repositoryPath.trim().isEmpty) return;
    final resolvedPath = await canonicalizeResolved(path);
    final resolvedRepository = await canonicalizeResolved(repositoryPath);
    if (isSameOrWithin(resolvedPath, resolvedRepository) ||
        isSameOrWithin(resolvedRepository, resolvedPath)) {
      throw PortablePathGuardException(
        violation: PortablePathViolation.repositoryOverlap,
        path: resolvedPath,
        boundary: resolvedRepository,
      );
    }
  }

  static void _ensureSafeAbsoluteInput(String path) {
    final trimmed = path.trim();
    if (trimmed.isEmpty) {
      throw const PortablePathGuardException(
        violation: PortablePathViolation.emptyPath,
        path: '',
      );
    }
    if (!_isAbsolute(trimmed)) {
      throw PortablePathGuardException(
        violation: PortablePathViolation.relativePath,
        path: trimmed,
      );
    }
    final normalizedSeparators = trimmed.replaceAll('\\', '/');
    final segments = normalizedSeparators.split('/');
    if (segments.any((segment) => segment == '.' || segment == '..')) {
      throw PortablePathGuardException(
        violation: PortablePathViolation.ambiguousSegments,
        path: trimmed,
      );
    }
  }

  static bool _isAbsolute(String path) {
    if (Platform.isWindows) {
      return RegExp(r'^(?:[A-Za-z]:[\\/]|\\\\)').hasMatch(path);
    }
    return path.startsWith('/');
  }

  static bool _samePath(String left, String right) {
    return _normalizeForComparison(left) == _normalizeForComparison(right);
  }

  static String _normalizeForComparison(String path) {
    final normalized = _withoutTrailingSeparator(path);
    return Platform.isWindows ? normalized.toLowerCase() : normalized;
  }

  static String _withoutTrailingSeparator(String path) {
    var result = path;
    final rootLength = Platform.isWindows ? 3 : 1;
    while (result.length > rootLength &&
        (result.endsWith(Platform.pathSeparator) || result.endsWith('/'))) {
      result = result.substring(0, result.length - 1);
    }
    return result;
  }

  static String _lastSegment(String path) {
    final normalized = path.replaceAll('\\', '/');
    return normalized.split('/').where((segment) => segment.isNotEmpty).last;
  }
}
