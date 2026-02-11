import 'package:flutter/material.dart';

import 'models/note.dart';
import 'services/notes_file_manager.dart';

void main() {
  runApp(const NotesApp());
}

class NotesApp extends StatelessWidget {
  const NotesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Менеджер нотаток',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.teal,
          brightness: Brightness.light,
          surface: Colors.grey.shade50,
        ),
        useMaterial3: true,
        cardTheme: CardThemeData(
          elevation: 1,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: EdgeInsets.zero,
        ),
        listTileTheme: ListTileThemeData(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          dense: false,
        ),
      ),
      home: const NotesHomePage(),
    );
  }
}

class NotesHomePage extends StatefulWidget {
  const NotesHomePage({super.key});

  @override
  State<NotesHomePage> createState() => _NotesHomePageState();
}

class _NotesHomePageState extends State<NotesHomePage> {
  final NotesFileManager _fileManager = NotesFileManager();
  List<Note> _notes = [];
  Note? _selectedNote;
  bool _isLoading = true;
  String _searchQuery = '';
  String _searchType = 'name'; // name, content
  DateTime? _filterDateFrom;
  DateTime? _filterDateTo;
  final _contentController = TextEditingController();
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadNotes();
  }

  @override
  void dispose() {
    _contentController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadNotes() async {
    setState(() => _isLoading = true);
    List<Note> notes;
    if (_searchQuery.isNotEmpty) {
      if (_searchType == 'name') {
        notes = await _fileManager.searchByName(_searchQuery);
      } else {
        notes = await _fileManager.searchByContent(_searchQuery);
      }
    } else if (_filterDateFrom != null && _filterDateTo != null) {
      notes = await _fileManager.filterByDate(_filterDateFrom!, _filterDateTo!);
    } else {
      notes = await _fileManager.getAllNotes();
    }
    setState(() {
      _notes = notes;
      _isLoading = false;
    });
  }

  void _selectNote(Note note) {
    setState(() {
      _selectedNote = note;
      _contentController.text = note.content;
    });
  }

  Future<void> _saveNote() async {
    if (_selectedNote == null) return;
    try {
      await _fileManager.updateNote(_selectedNote!.fileName, _contentController.text);
      _loadNotes();
      _selectNote(Note(
        fileName: _selectedNote!.fileName,
        title: _selectedNote!.title,
        content: _contentController.text,
        lastModified: DateTime.now(),
        size: _contentController.text.length,
      ));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Нотатку збережено')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Помилка: $e')),
        );
      }
    }
  }

  Future<void> _createNote() async {
    final name = await showDialog<String>(
      context: context,
      builder: (context) {
        final controller = TextEditingController();
        return AlertDialog(
          title: const Text('Нова нотатка'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              hintText: 'Назва файлу',
              border: OutlineInputBorder(),
            ),
            autofocus: true,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Скасувати'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, controller.text),
              child: const Text('Створити'),
            ),
          ],
        );
      },
    );
    if (name != null && name.isNotEmpty) {
      try {
        await _fileManager.createNote(name, '');
        _loadNotes();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Нотатку створено')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Помилка: $e')),
          );
        }
      }
    }
  }

  Future<void> _deleteNote() async {
    if (_selectedNote == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Видалити нотатку?'),
        content: Text(
          'Ви впевнені, що хочете видалити "${_selectedNote!.fileName}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Скасувати'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Видалити'),
          ),
        ],
      ),
    );
    if (ok == true) {
      try {
        await _fileManager.deleteNote(_selectedNote!.fileName);
        setState(() => _selectedNote = null);
        _contentController.clear();
        _loadNotes();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Нотатку видалено')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Помилка: $e')),
          );
        }
      }
    }
  }

  Future<void> _renameNote() async {
    if (_selectedNote == null) return;
    final newName = await showDialog<String>(
      context: context,
      builder: (context) {
        final controller = TextEditingController(text: _selectedNote!.fileName);
        return AlertDialog(
          title: const Text('Перейменувати'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              hintText: 'Нова назва',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Скасувати'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, controller.text),
              child: const Text('Зберегти'),
            ),
          ],
        );
      },
    );
    if (newName != null && newName.isNotEmpty) {
      try {
        await _fileManager.renameNote(_selectedNote!.fileName, newName);
        _loadNotes();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Нотатку перейменовано')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Помилка: $e')),
          );
        }
      }
    }
  }

  Future<void> _exportNote() async {
    if (_selectedNote == null) return;
    try {
      final path = await _fileManager.exportToJson(_selectedNote!.fileName);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Експортовано: $path')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Помилка: $e')),
        );
      }
    }
  }

  Future<void> _showDateFilter() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(
        start: _filterDateFrom ?? DateTime.now().subtract(const Duration(days: 7)),
        end: _filterDateTo ?? DateTime.now(),
      ),
    );
    if (range != null) {
      setState(() {
        _filterDateFrom = range.start;
        _filterDateTo = range.end;
      });
      _loadNotes();
    }
  }

  void _clearDateFilter() {
    setState(() {
      _filterDateFrom = null;
      _filterDateTo = null;
    });
    _loadNotes();
  }

  void _onSearch(String value) {
    setState(() {
      _searchQuery = value;
      _filterDateFrom = null;
      _filterDateTo = null;
    });
    _loadNotes();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Менеджер нотаток'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _createNote,
            tooltip: 'Створити нотатку',
          ),
        ],
      ),
      body: Column(
        children: [
          // Верх: управління та список нотаток
          Expanded(
            flex: 1,
            child: Row(
              children: [
                // Список нотаток
                Expanded(
                  flex: 1,
                  child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Пошук
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Column(
                    children: [
                      TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          hintText: _searchType == 'name'
                              ? 'Пошук за назвою...'
                              : 'Пошук за вмістом...',
                          prefixIcon: const Icon(Icons.search, size: 20),
                          filled: true,
                          fillColor: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest
                              .withOpacity(0.5),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          isDense: true,
                        ),
                        onChanged: _onSearch,
                      ),
                      const SizedBox(height: 8),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ChoiceChip(
                              label: const Text('Назва'),
                              selected: _searchType == 'name',
                              onSelected: (v) {
                                setState(() {
                                  _searchType = 'name';
                                  _onSearch(_searchController.text);
                                });
                              },
                            ),
                            const SizedBox(width: 8),
                            ChoiceChip(
                              label: const Text('Вміст'),
                              selected: _searchType == 'content',
                              onSelected: (v) {
                                setState(() {
                                  _searchType = 'content';
                                  _onSearch(_searchController.text);
                                });
                              },
                            ),
                            const SizedBox(width: 8),
                            FilledButton.tonalIcon(
                              icon: const Icon(Icons.date_range, size: 18),
                              label: Text(
                                _filterDateFrom != null
                                    ? '${_filterDateFrom!.day}.${_filterDateFrom!.month}'
                                    : 'Дата',
                              ),
                              onPressed: _showDateFilter,
                            ),
                            if (_filterDateFrom != null)
                              IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: _clearDateFilter,
                                tooltip: 'Скинути фільтр',
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                if (_isLoading)
                  const Expanded(
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_notes.isEmpty)
                  Expanded(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.folder_open,
                            size: 48,
                            color: Theme.of(context).colorScheme.outline,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Нотаток немає',
                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                  color: Theme.of(context).colorScheme.outline,
                                ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      itemCount: _notes.length,
                      itemBuilder: (context, i) {
                        final note = _notes[i];
                        final isSelected =
                            _selectedNote?.fileName == note.fileName;
                        final preview = note.content
                            .split('\n')
                            .firstWhere((l) => l.trim().isNotEmpty,
                                orElse: () => '')
                            .trim();
                        return Card(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          color: isSelected
                              ? Theme.of(context)
                                  .colorScheme
                                  .primaryContainer
                                  .withOpacity(0.5)
                              : null,
                          child: ListTile(
                            selected: isSelected,
                            leading: CircleAvatar(
                              backgroundColor: isSelected
                                  ? Theme.of(context).colorScheme.primary
                                  : Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHighest,
                              child: Icon(
                                Icons.note_outlined,
                                color: isSelected
                                    ? Theme.of(context).colorScheme.onPrimary
                                    : Theme.of(context).colorScheme.onSurfaceVariant,
                                size: 20,
                              ),
                            ),
                            title: Text(
                              note.title,
                              style: TextStyle(
                                fontWeight:
                                    isSelected ? FontWeight.w600 : FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (preview.isNotEmpty)
                                  Text(
                                    preview,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurfaceVariant,
                                        ),
                                  ),
                                const SizedBox(height: 2),
                                Text(
                                  '${note.formattedSize} • '
                                  '${note.lastModified.day}.${note.lastModified.month}.${note.lastModified.year}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .outline,
                                      ),
                                ),
                              ],
                            ),
                            onTap: () => _selectNote(note),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
          const VerticalDivider(width: 1),
          // Панель управління вибраною нотаткою
          Expanded(
            flex: 1,
            child: _selectedNote == null
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.note_add_outlined,
                          size: 72,
                          color: Theme.of(context)
                              .colorScheme
                              .outline
                              .withOpacity(0.6),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Оберіть нотатку або створіть нову',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Натисніть + у шапці',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Theme.of(context).colorScheme.outline,
                              ),
                        ),
                      ],
                    ),
                  )
                : Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest
                            .withOpacity(0.4),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.description_outlined,
                              size: 20,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _selectedNote!.fileName,
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(width: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${_selectedNote!.formattedSize} • '
                                '${_selectedNote!.lastModified.day}.${_selectedNote!.lastModified.month}.${_selectedNote!.lastModified.year} '
                                '${_selectedNote!.lastModified.hour}:${_selectedNote!.lastModified.minute.toString().padLeft(2, '0')}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                            const SizedBox(width: 12),
                            IconButton.filledTonal(
                              icon: const Icon(Icons.save, size: 20),
                              onPressed: _saveNote,
                              tooltip: 'Зберегти',
                            ),
                            IconButton(
                              icon: const Icon(Icons.drive_file_rename_outline, size: 20),
                              onPressed: _renameNote,
                              tooltip: 'Перейменувати',
                            ),
                            IconButton(
                              icon: const Icon(Icons.upload_file, size: 20),
                              onPressed: _exportNote,
                              tooltip: 'Експорт у JSON',
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, size: 20),
                              onPressed: _deleteNote,
                              tooltip: 'Видалити',
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
            ),
              ],
            ),
          ),
          const Divider(height: 1),
          // Низ: редактор тексту
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _contentController,
                maxLines: null,
                expands: true,
                readOnly: _selectedNote == null,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      height: 1.5,
                    ),
                decoration: InputDecoration(
                  hintText: _selectedNote == null
                      ? 'Оберіть нотатку або створіть нову для редагування'
                      : 'Введіть текст нотатки...',
                  hintStyle: TextStyle(
                    color: Theme.of(context).colorScheme.outline,
                  ),
                  filled: true,
                  fillColor: Theme.of(context)
                      .colorScheme
                      .surface
                      .withOpacity(0.8),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignLabelWithHint: true,
                  contentPadding: const EdgeInsets.all(16),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
