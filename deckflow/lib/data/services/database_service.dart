import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/deck_button.dart';
import 'package:flutter/material.dart';

/// Handles all SQLite operations for DeckFlow.
///
/// WHY SQLITE:
/// Buttons need to persist across app restarts. SharedPreferences
/// is only for simple key-value pairs (strings, bools). SQLite
/// gives us a real relational table where each button is a row
/// with columns for label, icon, action, color etc.
class DatabaseService {
  static Database? _database;

  /// Singleton pattern — only one database connection ever exists.
  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'deckflow.db');

    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE buttons (
            id TEXT PRIMARY KEY,
            label TEXT NOT NULL,
            icon_code INTEGER NOT NULL,
            action_type TEXT NOT NULL,
            action_payload TEXT NOT NULL,
            color_value INTEGER NOT NULL,
            position INTEGER NOT NULL
          )
        ''');

        // Insert default buttons on first launch.
        await _insertDefaults(db);
      },
    );
  }

  Future<void> _insertDefaults(Database db) async {
    for (int i = 0; i < defaultButtons.length; i++) {
      final button = defaultButtons[i];
      await db.insert('buttons', {
        'id': button.id,
        'label': button.label,
        'icon_code': button.icon.codePoint,
        'action_type': button.action.type,
        'action_payload': button.action.payload.entries
            .map((e) => '${e.key}=${e.value}')
            .join(','),
        'color_value': button.color.toARGB32(),
        'position': i,
      });
    }
  }

  Future<List<DeckButton>> loadButtons() async {
    final db = await database;
    final rows = await db.query('buttons', orderBy: 'position ASC');
    return rows.map((row) => _rowToButton(row)).toList();
  }

  Future<void> saveButton(DeckButton button, int position) async {
    final db = await database;
    await db.insert('buttons', {
      'id': button.id,
      'label': button.label,
      'icon_code': button.icon.codePoint,
      'action_type': button.action.type,
      'action_payload': button.action.payload.entries
          .map((e) => '${e.key}=${e.value}')
          .join(','),
      'color_value': button.color.toARGB32(),
      'position': position,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteButton(String id) async {
    final db = await database;
    await db.delete('buttons', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> updatePositions(List<DeckButton> buttons) async {
    final db = await database;
    final batch = db.batch();
    for (int i = 0; i < buttons.length; i++) {
      batch.update(
        'buttons',
        {'position': i},
        where: 'id = ?',
        whereArgs: [buttons[i].id],
      );
    }
    await batch.commit();
  }

  DeckButton _rowToButton(Map<String, dynamic> row) {
    // Parse payload string back to map.
    final payloadStr = row['action_payload'] as String;
    final payload = <String, dynamic>{};
    if (payloadStr.isNotEmpty) {
      for (final pair in payloadStr.split(',')) {
        final parts = pair.split('=');
        if (parts.length == 2) payload[parts[0]] = parts[1];
      }
    }

    final iconCode = row['icon_code'] as int;
    final colorValue = row['color_value'] as int;

    return DeckButton(
      id: row['id'] as String,
      label: row['label'] as String,
      icon: IconData(
        iconCode,
        fontFamily: 'MaterialIcons',
        matchTextDirection: false,
      ),
      action: DeckAction(type: row['action_type'] as String, payload: payload),
      color: Color(colorValue),
    );
  }
}
