import 'package:lifi/core/constants/app_constants.dart';
import 'package:lifi/core/database/db_helper.dart';
import 'package:lifi/core/models/message_model.dart';

class MessageDao {
  MessageDao._();
  static final MessageDao instance = MessageDao._();

  Future<MessageModel> insert(MessageModel msg) async {
    final db = await DbHelper.instance.database;
    final id = await db.insert(kTableMessages, msg.toMap());
    return msg.copyWith(id: id);
  }

  Future<List<MessageModel>> getAll() async {
    final db   = await DbHelper.instance.database;
    final rows = await db.query(kTableMessages, orderBy: 'timestamp ASC');
    return rows.map(MessageModel.fromMap).toList();
  }

  Future<void> updateStatus(int id, MessageStatus status) async {
    final db = await DbHelper.instance.database;
    await db.update(
      kTableMessages,
      {'status': status.name},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteAll() async {
    final db = await DbHelper.instance.database;
    await db.delete(kTableMessages);
  }
}
