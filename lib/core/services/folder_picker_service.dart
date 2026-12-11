import 'dart:io';

import 'app_log_service.dart';
import 'app_storage_service.dart';

class FolderPickerService {
  const FolderPickerService({
    this.logService,
    this.storage = const AppStorageService(),
    this.zenityRunner,
  });

  final AppLogService? logService;
  final AppStorageService storage;
  final Future<ProcessResult> Function(List<String> arguments)? zenityRunner;

  AppLogService get _log => logService ?? AppLogService.instance;

  Future<String?> pickRepositoryFolder({String? initialDirectory}) async {
    return pickFolder(initialDirectory: initialDirectory, title: '打开 Git 仓库');
  }

  Future<String?> pickFolder({
    String? initialDirectory,
    String title = '选择文件夹',
  }) async {
    if (Platform.isLinux) {
      _log.detailEvent(
        'dialog',
        'dialog.folderPicker.opened',
        details: {'initialDirectory': initialDirectory ?? ''},
      );
      final arguments = <String>[
        '--file-selection',
        '--directory',
        '--title=$title',
      ];
      if (initialDirectory != null && initialDirectory.trim().isNotEmpty) {
        final directory = Directory(initialDirectory).absolute;
        if (await directory.exists()) {
          final directoryPath = directory.path.endsWith(Platform.pathSeparator)
              ? directory.path
              : '${directory.path}${Platform.pathSeparator}';
          arguments.add('--filename=$directoryPath');
        }
      }
      try {
        final result =
            await (zenityRunner ??
                (arguments) => Process.run(
                  'zenity',
                  arguments,
                  runInShell: false,
                ))(arguments);
        if (result.exitCode == 1) {
          _log.detailEvent('dialog', 'dialog.folderPicker.cancelled');
          return null;
        }
        if (result.exitCode != 0) {
          final message = (result.stderr as String).trim();
          throw Exception(message.isEmpty ? '无法打开 Linux 文件夹选择器。' : message);
        }
        final selectedPath = _removeTrailingLineBreak(result.stdout as String);
        if (selectedPath.isEmpty) {
          _log.detailEvent('dialog', 'dialog.folderPicker.cancelled');
          return null;
        }
        final directory = Directory(selectedPath).absolute;
        if (!await directory.exists()) {
          throw FileSystemException('所选路径不是可用文件夹', directory.path);
        }
        _log.detailEvent(
          'dialog',
          'dialog.folderPicker.completed',
          details: {'path': directory.path},
        );
        return directory.path;
      } on ProcessException catch (error) {
        throw Exception('无法启动 zenity 文件夹选择器：${error.message}');
      }
    }
    if (!Platform.isWindows) {
      throw UnsupportedError('当前版本仅支持 Windows 文件夹选择。');
    }
    _log.detailEvent(
      'dialog',
      'dialog.folderPicker.opened',
      details: {'initialDirectory': initialDirectory ?? ''},
    );

    final dataDirectory = await storage.ensureDataDirectory();
    final resultFile = File(
      '${dataDirectory.path}${Platform.pathSeparator}'
      'picker-${DateTime.now().microsecondsSinceEpoch}.txt',
    );
    final selectedPath = _escapePowerShell(initialDirectory ?? '');
    final outputPath = _escapePowerShell(resultFile.path);
    final escapedTitle = _escapePowerShell(title);
    final script =
        '''
Add-Type -AssemblyName System.Windows.Forms
\$dialog = New-Object System.Windows.Forms.OpenFileDialog
\$dialog.Title = '$escapedTitle'
\$dialog.Filter = '文件夹|*.*'
\$dialog.CheckFileExists = \$false
\$dialog.CheckPathExists = \$true
\$dialog.ValidateNames = \$false
\$dialog.Multiselect = \$false
\$dialog.RestoreDirectory = \$true
\$dialog.FileName = '选择当前文件夹'
if ('$selectedPath'.Length -gt 0 -and (Test-Path -LiteralPath '$selectedPath')) {
  \$dialog.InitialDirectory = '$selectedPath'
}
if (\$dialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
  \$selected = [System.IO.Path]::GetDirectoryName(\$dialog.FileName)
  if ([string]::IsNullOrWhiteSpace(\$selected)) { \$selected = \$dialog.InitialDirectory }
  [System.IO.File]::WriteAllText('$outputPath', \$selected, (New-Object System.Text.UTF8Encoding(\$false)))
}
''';

    try {
      final process = await Process.run('powershell.exe', [
        '-NoProfile',
        '-STA',
        '-NonInteractive',
        '-Command',
        script,
      ], runInShell: false);
      if (process.exitCode != 0) {
        throw Exception(
          (process.stderr as String).trim().isEmpty
              ? '无法打开文件夹选择器。'
              : (process.stderr as String).trim(),
        );
      }
      if (!await resultFile.exists()) {
        _log.detailEvent('dialog', 'dialog.folderPicker.cancelled');
        return null;
      }
      final path = (await resultFile.readAsString()).trim();
      _log.detailEvent(
        'dialog',
        'dialog.folderPicker.completed',
        details: {'path': path},
      );
      return path.isEmpty ? null : path;
    } finally {
      if (await resultFile.exists()) {
        await resultFile.delete();
      }
    }
  }

  String _removeTrailingLineBreak(String value) {
    if (value.endsWith('\r\n')) {
      return value.substring(0, value.length - 2);
    }
    if (value.endsWith('\n') || value.endsWith('\r')) {
      return value.substring(0, value.length - 1);
    }
    return value;
  }

  Future<void> openDirectory(String path) async {
    final directory = Directory(path).absolute.path;
    if (!await Directory(directory).exists()) {
      throw FileSystemException('项目目录不存在', directory);
    }
    _log.infoEvent(
      'system',
      'system.projectDirectory.open',
      details: {'path': directory},
    );
    if (Platform.isWindows) {
      await Process.start(
        'explorer.exe',
        [directory],
        mode: ProcessStartMode.detached,
        runInShell: false,
      );
      return;
    }
    if (Platform.isMacOS) {
      await Process.start(
        'open',
        [directory],
        mode: ProcessStartMode.detached,
        runInShell: false,
      );
      return;
    }
    if (Platform.isLinux) {
      await Process.start(
        'xdg-open',
        [directory],
        mode: ProcessStartMode.detached,
        runInShell: false,
      );
      return;
    }
    throw UnsupportedError('当前平台不支持打开项目目录。');
  }

  Future<void> revealFileInExplorer(String filePath) async {
    final file = File(filePath).absolute.path;
    if (!await File(file).exists()) {
      throw FileSystemException('文件不存在', file);
    }
    _log.detailEvent('system', 'system.file.reveal', details: {'path': file});
    if (Platform.isWindows) {
      await Process.start(
        'explorer.exe',
        ['/select,$file'],
        mode: ProcessStartMode.detached,
        runInShell: false,
      );
      return;
    }
    final parent = File(file).parent.path;
    if (Platform.isMacOS) {
      await Process.start(
        'open',
        ['-R', file],
        mode: ProcessStartMode.detached,
        runInShell: false,
      );
      return;
    }
    if (Platform.isLinux) {
      await Process.start(
        'xdg-open',
        [parent],
        mode: ProcessStartMode.detached,
        runInShell: false,
      );
      return;
    }
    throw UnsupportedError('当前平台不支持在文件资源管理器中定位文件。');
  }

  Future<void> openFileWithDefaultApp(String filePath) async {
    final file = File(filePath).absolute.path;
    if (!await File(file).exists()) {
      throw FileSystemException('文件不存在', file);
    }
    _log.infoEvent(
      'system',
      'system.file.openDefault',
      details: {'path': file},
    );
    if (Platform.isWindows) {
      final result = await Process.run(
        'powershell.exe',
        [
          '-NoProfile',
          '-NonInteractive',
          '-Command',
          r'Start-Process -FilePath $env:GIT_GUI_OPEN_FILE',
        ],
        environment: {'GIT_GUI_OPEN_FILE': file},
        includeParentEnvironment: true,
        runInShell: false,
      );
      if (result.exitCode != 0) {
        throw FileSystemException(
          (result.stderr as String).trim().isEmpty
              ? '无法使用默认打开方式打开文件'
              : (result.stderr as String).trim(),
          file,
        );
      }
      return;
    }
    if (Platform.isMacOS) {
      await Process.start(
        'open',
        [file],
        mode: ProcessStartMode.detached,
        runInShell: false,
      );
      return;
    }
    if (Platform.isLinux) {
      await Process.start(
        'xdg-open',
        [file],
        mode: ProcessStartMode.detached,
        runInShell: false,
      );
      return;
    }
    throw UnsupportedError('当前平台不支持使用默认打开方式打开文件。');
  }

  String _escapePowerShell(String value) => value.replaceAll("'", "''");
}
