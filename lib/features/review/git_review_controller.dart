import 'package:flutter/foundation.dart';

import '../../core/models/git_review.dart';

typedef GitReviewFileLoader = Future<List<GitReviewFile>> Function(
  GitReviewScope scope,
);
typedef GitDiffLoader = Future<GitDiffDocument> Function(
  GitReviewFile file,
  GitReviewScope scope,
);

class GitReviewController extends ChangeNotifier {
  GitReviewController({
    required this.loadFiles,
    required this.loadDiff,
    GitReviewScope initialScope = GitReviewScope.unstaged,
  }) : _scope = initialScope;

  final GitReviewFileLoader loadFiles;
  final GitDiffLoader loadDiff;

  GitReviewScope _scope;
  List<GitReviewFile> _files = const [];
  String? _selectedPath;
  GitDiffDocument? _document;
  bool _isLoadingFiles = false;
  bool _isLoadingDiff = false;
  Object? _filesError;
  Object? _diffError;
  int _generation = 0;
  bool _disposed = false;

  GitReviewScope get scope => _scope;
  List<GitReviewFile> get files => _files;
  String? get selectedPath => _selectedPath;
  GitDiffDocument? get document => _document;
  bool get isLoadingFiles => _isLoadingFiles;
  bool get isLoadingDiff => _isLoadingDiff;
  bool get isLoading => _isLoadingFiles || _isLoadingDiff;
  Object? get filesError => _filesError;
  Object? get diffError => _diffError;
  GitReviewFile? get selectedFile {
    final path = _selectedPath;
    if (path == null) return null;
    for (final file in _files) {
      if (file.path == path) return file;
    }
    return null;
  }

  Future<void> refresh() {
    return _loadFilesAndSelection(
      previousSelection: _selectedPath,
      preserveSelection: true,
    );
  }

  Future<void> setScope(GitReviewScope scope) {
    if (_scope == scope && (_isLoadingFiles || _files.isNotEmpty)) {
      return Future.value();
    }
    _scope = scope;
    return _loadFilesAndSelection(preserveSelection: false);
  }

  Future<void> selectFile(String path) async {
    if (_selectedPath == path && _document != null && !_isLoadingDiff) {
      return;
    }
    final file = _firstOrNull(_files.where((item) => item.path == path));
    if (file == null) {
      throw StateError('The selected review file is not in the current scope.');
    }
    final generation = ++_generation;
    _selectedPath = path;
    _document = null;
    _diffError = null;
    _isLoadingDiff = true;
    _notify();
    await _loadSelectedDiff(file, generation);
  }

  Future<void> _loadFilesAndSelection({
    String? previousSelection,
    required bool preserveSelection,
  }) {
    final generation = ++_generation;
    _files = const [];
    _selectedPath = null;
    _document = null;
    _filesError = null;
    _diffError = null;
    _isLoadingFiles = true;
    _isLoadingDiff = false;
    _notify();
    return _loadFilesInGeneration(
      generation,
      previousSelection: previousSelection,
      preserveSelection: preserveSelection,
    );
  }

  Future<void> _loadFilesInGeneration(
    int generation, {
    required String? previousSelection,
    required bool preserveSelection,
  }) async {
    try {
      final files = await loadFiles(_scope);
      if (_disposed || generation != _generation) return;
      _files = List.unmodifiable(files);
      final selected =
          preserveSelection &&
              previousSelection != null &&
              files.any((file) => file.path == previousSelection)
          ? previousSelection
          : _firstOrNull(files)?.path;
      _selectedPath = selected;
      _isLoadingFiles = false;
      _notify();
      final file = selectedFile;
      if (file != null) {
        _isLoadingDiff = true;
        _notify();
        await _loadSelectedDiff(file, generation);
      }
    } catch (error) {
      if (_disposed || generation != _generation) return;
      _filesError = error;
      _isLoadingFiles = false;
      _isLoadingDiff = false;
      _notify();
    }
  }

  Future<void> _loadSelectedDiff(GitReviewFile file, int generation) async {
    try {
      final document = await loadDiff(file, _scope);
      if (_disposed || generation != _generation) return;
      _document = document;
      _diffError = null;
    } catch (error) {
      if (_disposed || generation != _generation) return;
      _document = null;
      _diffError = error;
    } finally {
      if (!_disposed && generation == _generation) {
        _isLoadingDiff = false;
        _notify();
      }
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

T? _firstOrNull<T>(Iterable<T> values) {
  final iterator = values.iterator;
  return iterator.moveNext() ? iterator.current : null;
}
