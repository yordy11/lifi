import 'package:equatable/equatable.dart';

class DeviceModel extends Equatable {
  final String deviceId;
  final String productName;
  final String manufacturerName;
  final int    vendorId;
  final int    productId;

  const DeviceModel({
    required this.deviceId,
    required this.productName,
    required this.manufacturerName,
    required this.vendorId,
    required this.productId,
  });

  String get displayName {
    if (productName.isNotEmpty) return productName;
    return 'USB Device (${vendorId.toRadixString(16).toUpperCase()}:'
        '${productId.toRadixString(16).toUpperCase()})';
  }

  @override
  List<Object?> get props => [deviceId, vendorId, productId];
}
