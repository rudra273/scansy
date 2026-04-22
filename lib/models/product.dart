import 'dart:convert';

class Product {
  final int? id;
  final String name;
  final double mrp;
  final int quantity;
  final DateTime createdAt;

  Product({
    this.id,
    required this.name,
    required this.mrp,
    required this.quantity,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'mrp': mrp,
      'quantity': quantity,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'] as int?,
      name: map['name'] as String,
      mrp: (map['mrp'] as num).toDouble(),
      quantity: map['quantity'] as int,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Product copyWith({
    int? id,
    String? name,
    double? mrp,
    int? quantity,
    DateTime? createdAt,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      mrp: mrp ?? this.mrp,
      quantity: quantity ?? this.quantity,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Encodes product info as JSON for QR code
  String toQrData() {
    return jsonEncode({'name': name, 'mrp': mrp, 'qty': quantity});
  }
}
