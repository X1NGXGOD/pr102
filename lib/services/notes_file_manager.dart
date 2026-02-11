import 'dart:io';
import 'dart:convert';
import 'package:path_provider/path_provider.dart';

import '../models/note.dart';

class NotesFileManager {
  Future<String> get _localPath async {
    final directory = await getApplicationDocumentsDirectory();
    return directory.path;
  }

  Future<File> _getFile(String fileName) async {
    final path = await _localPath;
    return File('$path/notes/${fileName.replaceAll('.txt', '')}.txt');
  }

  // CREATE - writeAsString
  Future<void> createNote(String fileName, String content) async {
    try {
      final file = await _getFile(fileName);
      await file.parent.create(recursive: true);
      await file.writeAsString(content);
    } catch (e) {
      rethrow;
    }
  }

  // READ - readAsString
  Future<String?> readNote(String fileName) async {
    try {
      final file = await _getFile(fileName);
      if (await file.exists()) {
        return await file.readAsString();
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // UPDATE (через createNote)
  Future<void> updateNote(String fileName, String content) async {
    await createNote(fileName, content);
  }

  // DELETE
  Future<void> deleteNote(String fileName) async {
    try {
      final file = await _getFile(fileName);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      rethrow;
    }
  }

  // RENAME
  Future<void> renameNote(String oldName, String newName) async {
    try {
      final oldFile = await _getFile(oldName);
      final newFile = await _getFile(newName);
      if (await oldFile.exists()) {
        await oldFile.rename(newFile.path);
      }
    } catch (e) {
      rethrow;
    }
  }

  // ListSync - список всіх нотаток
  Future<List<Note>> getAllNotes() async {
    try {
      final path = await _localPath;
      final notesDir = Directory('$path/notes');
      if (!await notesDir.exists()) {
        return [];
      }
      final files = notesDir.listSync();
      final notes = <Note>[];
      for (var file in files) {
        if (file is File && file.path.endsWith('.txt')) {
          final fileName =
              file.path.split('/').last.replaceAll('.txt', '');
          final content = await file.readAsString();
          final stat = await file.stat();
          notes.add(Note(
            fileName: fileName,
            title: fileName,
            content: content,
            lastModified: stat.modified,
            size: stat.size,
          ));
        }
      }
      notes.sort((a, b) =>
          b.lastModified.compareTo(a.lastModified));
      return notes;
    } catch (e) {
      return [];
    }
  }

  // Пошук за назвою файлу
  Future<List<Note>> searchByName(String query) async {
    final allNotes = await getAllNotes();
    if (query.isEmpty) return allNotes;
    return allNotes
        .where((note) =>
            note.fileName.toLowerCase().contains(query.toLowerCase()))
        .toList();
  }

  // Пошук за вмістом
  Future<List<Note>> searchByContent(String query) async {
    final allNotes = await getAllNotes();
    if (query.isEmpty) return allNotes;
    return allNotes
        .where((note) =>
            note.content.toLowerCase().contains(query.toLowerCase()))
        .toList();
  }

  // Фільтр за датою
  Future<List<Note>> filterByDate(DateTime from, DateTime to) async {
    final allNotes = await getAllNotes();
    return allNotes
        .where((note) =>
            note.lastModified.isAfter(from.subtract(const Duration(days: 1))) &&
            note.lastModified.isBefore(to.add(const Duration(days: 1))))
        .toList();
  }

  // Експорт нотатки у JSON
  Future<String> exportToJson(String fileName) async {
    try {
      final content = await readNote(fileName);
      if (content == null) throw Exception('Note not found');
      final data = {
        'fileName': fileName,
        'content': content,
        'exportedAt': DateTime.now().toIso8601String(),
      };
      final jsonString = json.encode(data);
      final path = await _localPath;
      final exportFile = File('$path/exports/$fileName.json');
      await exportFile.parent.create(recursive: true);
      await exportFile.writeAsString(jsonString);
      return exportFile.path;
    } catch (e) {
      rethrow;
    }
  }
}
