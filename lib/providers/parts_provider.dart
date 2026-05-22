import 'package:flutter/foundation.dart';
import '../models/spare_part_model.dart';
import '../services/database_service.dart';
import 'package:uuid/uuid.dart';

class PartsProvider extends ChangeNotifier {
  final _db = DatabaseService.instance;
  final _uuid = const Uuid();
  List<SparePartModel> _parts = [];
  bool _isLoading = false;

  List<SparePartModel> get parts => _parts;
  bool get isLoading => _isLoading;
  List<SparePartModel> get lowStockParts => _parts.where((p) => p.isLowStock).toList();
  int get totalStock => _parts.fold(0, (sum, p) => sum + p.stock);

  Future<void> load() async {
    _isLoading = true;
    notifyListeners();
    _parts = await _db.getAllParts();
    _isLoading = false;
    notifyListeners();
  }

  Future<void> addPart(SparePartModel part) async {
    // Generate UUID untuk part baru
    final withId = SparePartModel(
      id: _uuid.v4(),
      name: part.name,
      category: part.category,
      stock: part.stock,
      buyPrice: part.buyPrice,
      sellPrice: part.sellPrice,
      minStock: part.minStock,
    );
    await _db.addPart(withId);
    await load();
  }

  Future<void> addStock(String id, int amount) async {
    await _db.updateStock(id, amount);
    await load();
  }

  Future<void> reduceStock(String id, int amount) async {
    await _db.updateStock(id, -amount);
    await load();
  }

  Future<void> updatePart(SparePartModel part) async {
    await _db.updatePart(part);
    await load();
  }

  Future<void> deletePart(String id) async {
    await _db.deletePart(id);
    await load();
  }

  List<SparePartModel> filterByCategory(String category) {
    if (category == 'Semua') return _parts;
    return _parts.where((p) => p.category == category).toList();
  }
}
