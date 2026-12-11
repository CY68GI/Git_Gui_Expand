import 'dart:io';

import '../utils/portable_path_guard.dart';

class PortableStorageInspection {
  const PortableStorageInspection({
    required this.softwareDirectory,
    required this.dataDirectory,
    required this.gitRuntimeDirectory,
    required this.dataWriteError,
    required this.runtimeWriteError,
  });

  final String softwareDirectory;
  final String dataDirectory;
  final String gitRuntimeDirectory;
  final String? dataWriteError;
  final String? runtimeWriteError;

  bool get isWritable => dataWriteError == null && runtimeWriteError == null;
}

class AppStorageService {
  const AppStorageService({
    this.softwareDirectoryOverride,
    this.dataRootOverride,
    this.launcherRootOverride,
    this.executablePathOverride,
    this.launchedByLauncherOverride,
  });

  final String? softwareDirectoryOverride;
  final String? dataRootOverride;
  final String? launcherRootOverride;
  final String? executablePathOverride;
  final bool? launchedByLauncherOverride;

  String get softwareDirectory {
    final override = softwareDirectoryOverride;
    if (override != null && override.isNotEmpty) {
      return PortablePathGuard.canonicalizeLexical(override);
    }
    final launcherRoot =
        launcherRootOverride ?? Platform.environment['GIT_GUI_EXPAND_ROOT'];
    if (launcherRoot != null && launcherRoot.trim().isNotEmpty) {
      return PortablePathGuard.canonicalizeLexical(launcherRoot);
    }
    final executableDirectory = File(
      executablePathOverride ?? Platform.resolvedExecutable,
    ).parent;
    final versionDirectoryName = _lastPathSegment(executableDirectory.uri);
    final versionsDirectory = executableDirectory.parent;
    if (versionDirectoryName != null &&
        _lastPathSegment(versionsDirectory.uri) == 'versions') {
      return PortablePathGuard.canonicalizeLexical(
        versionsDirectory.parent.path,
      );
    }
    return PortablePathGuard.canonicalizeLexical(executableDirectory.path);
  }

  String get dataRootDirectory {
    final override =
        dataRootOverride ?? Platform.environment['GIT_GUI_EXPAND_DATA_ROOT'];
    if (override != null && override.trim().isNotEmpty) {
      return PortablePathGuard.canonicalizeLexical(override);
    }
    return softwareDirectory;
  }

  Directory get dataDirectory =>
      Directory('$dataRootDirectory${Platform.pathSeparator}userdata');

  Directory get logsDirectory =>
      Directory('${dataDirectory.path}${Platform.pathSeparator}logs');

  File get settingsFile =>
      File('${dataDirectory.path}${Platform.pathSeparator}settings.json');

  bool get isLaunchedByLauncher =>
      launchedByLauncherOverride ??
      Platform.environment['GIT_GUI_EXPAND_LAUNCHED'] == '1';

  Directory get versionsDirectory =>
      Directory('$softwareDirectory${Platform.pathSeparator}versions');

  Directory get runtimeDirectory =>
      Directory('$dataRootDirectory${Platform.pathSeparator}runtime');

  Directory get gitRuntimeRoot =>
      Directory('${runtimeDirectory.path}${Platform.pathSeparator}git');

  Directory get gitRuntimeVersionsDirectory =>
      Directory('${gitRuntimeRoot.path}${Platform.pathSeparator}versions');

  Directory get gitRuntimeCurrentDirectory =>
      Directory('${gitRuntimeRoot.path}${Platform.pathSeparator}current');

  File get gitRuntimeCurrentPointerFile =>
      File('${gitRuntimeRoot.path}${Platform.pathSeparator}current.json');

  File get gitRuntimeExecutableFile => File(
    '${gitRuntimeCurrentDirectory.path}${Platform.pathSeparator}cmd'
    '${Platform.pathSeparator}git.exe',
  );

  Directory get gitRuntimeStableCommandDirectory => Directory(
    '${gitRuntimeCurrentDirectory.path}${Platform.pathSeparator}cmd',
  );

  Directory get gitPathBackupDirectory => Directory(
    '${dataDirectory.path}${Platform.pathSeparator}git-path-backups',
  );

  Directory gitRuntimeStageDirectory(String version) {
    _validateVersionSegment(version);
    return Directory(
      '${dataDirectory.path}${Platform.pathSeparator}updates'
      '${Platform.pathSeparator}git-stage-$version',
    );
  }

  Directory gitRuntimeVersionDirectory(String version) {
    _validateVersionSegment(version);
    return Directory(
      '${gitRuntimeVersionsDirectory.path}${Platform.pathSeparator}$version',
    );
  }

  File gitRuntimeManifestFile(String version) => File(
    '${gitRuntimeVersionDirectory(version).path}${Platform.pathSeparator}'
    'git-runtime.json',
  );

  File get currentVersionFile =>
      File('$softwareDirectory${Platform.pathSeparator}current-version.txt');

  File get pendingVersionFile =>
      File('$softwareDirectory${Platform.pathSeparator}pending-version.txt');

  File get rollbackVersionFile =>
      File('$softwareDirectory${Platform.pathSeparator}rollback-version.txt');

  File get launcherFile => File(
    '$softwareDirectory${Platform.pathSeparator}GitGuiExpandLauncher.exe',
  );

  Future<Directory> ensureDataDirectory() async {
    await PortablePathGuard.requireWithin(
      path: dataDirectory.path,
      root: dataRootDirectory,
    );
    if (!await dataDirectory.exists()) {
      await dataDirectory.create(recursive: true);
    }
    return dataDirectory;
  }

  Future<Directory> ensureLogsDirectory() async {
    await PortablePathGuard.requireWithin(
      path: logsDirectory.path,
      root: dataDirectory.path,
    );
    if (!await logsDirectory.exists()) {
      await logsDirectory.create(recursive: true);
    }
    return logsDirectory;
  }

  Future<PortableStorageInspection> inspectLocations({
    String? openedRepositoryPath,
  }) async {
    final dataError = await _probeWritable(
      dataDirectory,
      repositoryPath: openedRepositoryPath,
    );
    final runtimeError = await _probeWritable(
      gitRuntimeRoot,
      repositoryPath: openedRepositoryPath,
    );
    return PortableStorageInspection(
      softwareDirectory: softwareDirectory,
      dataDirectory: dataDirectory.path,
      gitRuntimeDirectory: gitRuntimeRoot.path,
      dataWriteError: dataError,
      runtimeWriteError: runtimeError,
    );
  }

  Future<String?> _probeWritable(
    Directory directory, {
    String? repositoryPath,
  }) async {
    File? probe;
    try {
      var probeDirectory = Directory(
        await PortablePathGuard.canonicalizeResolved(directory.path),
      );
      var type = await FileSystemEntity.type(
        probeDirectory.path,
        followLinks: false,
      );
      while (type != FileSystemEntityType.directory) {
        if (type == FileSystemEntityType.file ||
            type == FileSystemEntityType.link) {
          throw FileSystemException(
            'Portable storage ancestor is not a directory',
            probeDirectory.path,
          );
        }
        final parent = probeDirectory.parent;
        if (parent.path == probeDirectory.path) {
          throw FileSystemException(
            'Portable storage has no writable ancestor',
            directory.path,
          );
        }
        probeDirectory = parent;
        type = await FileSystemEntity.type(
          probeDirectory.path,
          followLinks: false,
        );
      }
      await PortablePathGuard.rejectRepositoryOverlap(
        path: probeDirectory.path,
        repositoryPath: repositoryPath,
      );
      probe = File(
        '${probeDirectory.path}${Platform.pathSeparator}.write-probe-'
        '${DateTime.now().microsecondsSinceEpoch}',
      );
      await probe.writeAsString('portable-storage-probe', flush: true);
      await probe.delete();
      return null;
    } catch (error) {
      try {
        if (probe != null && await probe.exists()) await probe.delete();
      } catch (_) {}
      return '$error';
    }
  }

  void _validateVersionSegment(String version) {
    if (!RegExp(r'^[A-Za-z0-9._-]+$').hasMatch(version)) {
      throw const FormatException(
        'Git runtime version contains unsafe characters.',
      );
    }
  }

  String? _lastPathSegment(Uri uri) {
    final segments = uri.pathSegments
        .where((segment) => segment.isNotEmpty)
        .toList(growable: false);
    return segments.isEmpty ? null : segments.last;
  }
}
