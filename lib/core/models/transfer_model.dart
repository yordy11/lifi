import 'package:equatable/equatable.dart';

enum TransferType      { audio, image }
enum TransferDirection { tx, rx }
enum TransferStatus    { pending, inProgress, completed, failed }

class TransferModel extends Equatable {
  final int?   id;
  final TransferType      type;
  final TransferDirection direction;
  final TransferStatus    status;
  final String?  filePath;
  final DateTime timestamp;
  final int      sizeBytes;
  final int      transferredBytes;
  final String?  errorMessage;

  const TransferModel({
    this.id,
    required this.type,
    required this.direction,
    required this.status,
    this.filePath,
    required this.timestamp,
    this.sizeBytes = 0,
    this.transferredBytes = 0,
    this.errorMessage,
  });

  double get progress =>
      sizeBytes > 0 ? (transferredBytes / sizeBytes).clamp(0.0, 1.0) : 0.0;

  TransferModel copyWith({
    int? id,
    TransferType? type,
    TransferDirection? direction,
    TransferStatus? status,
    String? filePath,
    DateTime? timestamp,
    int? sizeBytes,
    int? transferredBytes,
    String? errorMessage,
  }) => TransferModel(
    id:               id               ?? this.id,
    type:             type             ?? this.type,
    direction:        direction        ?? this.direction,
    status:           status           ?? this.status,
    filePath:         filePath         ?? this.filePath,
    timestamp:        timestamp        ?? this.timestamp,
    sizeBytes:        sizeBytes        ?? this.sizeBytes,
    transferredBytes: transferredBytes ?? this.transferredBytes,
    errorMessage:     errorMessage     ?? this.errorMessage,
  );

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id!,
    'type':              type.name,
    'direction':         direction.name,
    'status':            status.name,
    'file_path':         filePath,
    'timestamp':         timestamp.millisecondsSinceEpoch,
    'size_bytes':        sizeBytes,
    'transferred_bytes': transferredBytes,
    'error_message':     errorMessage,
  };

  factory TransferModel.fromMap(Map<String, dynamic> m) => TransferModel(
    id:               m['id'] as int?,
    type:             TransferType.values.byName(m['type']),
    direction:        TransferDirection.values.byName(m['direction']),
    status:           TransferStatus.values.byName(m['status']),
    filePath:         m['file_path'] as String?,
    timestamp:        DateTime.fromMillisecondsSinceEpoch(m['timestamp'] as int),
    sizeBytes:        m['size_bytes'] as int? ?? 0,
    transferredBytes: m['transferred_bytes'] as int? ?? 0,
    errorMessage:     m['error_message'] as String?,
  );

  @override
  List<Object?> get props => [id, type, direction, status, filePath, timestamp];
}
