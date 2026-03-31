import 'package:flutter/foundation.dart';
import '../db/database.dart';
import '../models/basket.dart';

class BasketProvider extends ChangeNotifier {
  final _db = DatabaseHelper();
  List<Basket> _baskets = [];

  List<Basket> get baskets => _baskets;

  Future<void> load() async {
    _baskets = await _db.getBaskets();
    notifyListeners();
  }

  Future<void> addBasket(String name) async {
    final basket = Basket(name: name, createdAt: DateTime.now());
    final id = await _db.insertBasket(basket);
    _baskets.add(basket.copyWith(id: id));
    _baskets.sort((a, b) => a.name.compareTo(b.name));
    notifyListeners();
  }

  Future<void> deleteBasket(int id) async {
    await _db.deleteBasket(id);
    _baskets.removeWhere((b) => b.id == id);
    notifyListeners();
  }

  Future<void> updateBasketImage(int id, String? imagePath) async {
    final idx = _baskets.indexWhere((b) => b.id == id);
    if (idx == -1) return;
    final updated = _baskets[idx].copyWith(imagePath: imagePath);
    await _db.updateBasket(updated);
    _baskets[idx] = updated;
    notifyListeners();
  }
}
