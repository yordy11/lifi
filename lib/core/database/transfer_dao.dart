import 'package:lifi/core/constants/app_constants.dart';
import 'package:lifi/core/database/db_helper.dart';
import 'package:lifi/core/models/transfer_model.dart';

class TransferDao {
  TransferDao._();
  static final TransferDao instance = TransferDao._();

  Future<TransferModel> insert(TransferModel t) async {
    final db = await DbHelper.instance.database;
    final id = await db.insert(kTableTransfers, t.toMap());
    return t.copyWith(id: id);
  }

  Future<List<TransferModel>> getAll() async {
    final db   = await DbHelper.instance.database;
    final rows = await db.query(kTableTransfers, orderBy: 'timestamp DESC');
    return rows.map(TransferModel.fromMap).toList();
  }

  Future<List<TransferModel>> getByType(TransferType type) async {
    final db   = await DbHelper.instance.database;
    final rows = await db.query(
      kTableTransfers,
      where: 'type = ?',
      whereArgs: [type.name],
      orderBy: 'timestamp DESC',
    );
    return rows.map(TransferModel.fromMap).toList();
  }

  Future<void> updateStatus(int id, TransferStatus status, {int? transferredBytes}) async {
    final db  = await DbHelper.instance.database;
    final map = {'status': status.name};
    if (transferredBytes != null) map['transferred_bytes'] = transferredBytes.toString();
    await db.update(kTableTransfers, map, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> delete(int id) async {
    final db = await DbHelper.instance.database;
    await db.delete(kTableTransfers, where: 'id = ?', whereArgs: [id]);
  }
}
