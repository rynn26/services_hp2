class SparePartModel {
  final String id;
  final String name;
  final String category;
  int stock;
  final double buyPrice;
  final double sellPrice;
  final int minStock;

  SparePartModel({
    required this.id,
    required this.name,
    required this.category,
    required this.stock,
    required this.buyPrice,
    required this.sellPrice,
    this.minStock = 5,
  });

  bool get isLowStock => stock <= minStock;

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'category': category,
    'stock': stock,
    'buy_price': buyPrice,
    'sell_price': sellPrice,
    'min_stock': minStock,
  };

  factory SparePartModel.fromMap(Map<String, dynamic> map) => SparePartModel(
    id:       map['id']?.toString() ?? '',
    name:     map['name'] ?? '',
    category: map['category'] ?? '',
    stock:    (map['stock'] as num?)?.toInt() ?? 0,
    buyPrice:  (map['buy_price'] as num?)?.toDouble() ?? 0,
    sellPrice: (map['sell_price'] as num?)?.toDouble() ?? 0,
    minStock:  (map['min_stock'] as num?)?.toInt() ?? 5,
  );
}
