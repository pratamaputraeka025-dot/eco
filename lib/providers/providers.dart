// lib/providers/providers.dart

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/models.dart';
import '../utils/supabase_config.dart';

// ══════════════════════════════════════════════════════════════
// CART PROVIDER  (state lokal, tidak disimpan ke DB)
// ══════════════════════════════════════════════════════════════
class CartProvider extends ChangeNotifier {
  final List<CartItem> _items = [];

  List<CartItem> get items      => _items;
  int  get itemCount            => _items.fold(0, (s, i) => s + i.quantity);
  double get totalAmount        => _items.fold(0, (s, i) => s + i.totalPrice);

  double get shippingCost {
    if (totalAmount == 0)        return 0;
    if (totalAmount >= 500000)   return 0; // gratis ongkir
    return 20000;
  }

  double get grandTotal => totalAmount + shippingCost;

  void addToCart(Product product) {
    final i = _items.indexWhere((x) => x.product.id == product.id);
    if (i >= 0) {
      _items[i].quantity++;
    } else {
      _items.add(CartItem(product: product));
    }
    notifyListeners();
  }

  void removeFromCart(String productId) {
    _items.removeWhere((x) => x.product.id == productId);
    notifyListeners();
  }

  void decreaseQuantity(String productId) {
    final i = _items.indexWhere((x) => x.product.id == productId);
    if (i >= 0) {
      if (_items[i].quantity > 1) {
        _items[i].quantity--;
      } else {
        _items.removeAt(i);
      }
      notifyListeners();
    }
  }

  void increaseQuantity(String productId) {
    final i = _items.indexWhere((x) => x.product.id == productId);
    if (i >= 0) {
      _items[i].quantity++;
      notifyListeners();
    }
  }

  void clearCart() {
    _items.clear();
    notifyListeners();
  }

  bool isInCart(String productId) =>
      _items.any((x) => x.product.id == productId);
}

// ══════════════════════════════════════════════════════════════
// PRODUCT PROVIDER  (fetch dari Supabase + filter lokal)
// ══════════════════════════════════════════════════════════════
class ProductProvider extends ChangeNotifier {
  List<Product> _products     = [];
  bool          _isLoading    = false;
  String?       _errorMessage;
  String        _selectedCategory = 'Semua';
  String        _searchQuery      = '';

  List<Product> get products         => _products;
  bool          get isLoading        => _isLoading;
  String?       get errorMessage     => _errorMessage;
  String        get selectedCategory => _selectedCategory;
  String        get searchQuery      => _searchQuery;

  final List<String> categories = [
    'Semua', 'Elektronik', 'Pakaian', 'Sepatu', 'Tas', 'Aksesoris',
  ];

  List<Product> get filteredProducts {
    return _products.where((p) {
      final matchCat    = _selectedCategory == 'Semua' || p.category == _selectedCategory;
      final matchSearch = _searchQuery.isEmpty ||
          p.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          p.category.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchCat && matchSearch;
    }).toList();
  }

  List<Product> get featuredProducts =>
      _products.where((p) => p.rating >= 4.7).toList();

  Product? getProductById(String id) {
    try { return _products.firstWhere((p) => p.id == id); }
    catch (_) { return null; }
  }

  void setCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  // ─────────────────────────────────────────
  // FETCH SEMUA PRODUK (untuk pembeli / home)
  // ─────────────────────────────────────────
  Future<void> fetchProducts() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // Supabase query: SELECT * FROM products WHERE is_active = true ORDER BY created_at DESC
      final data = await supabase
          .from('products')
          .select()
          .eq('is_active', true)
          .order('created_at', ascending: false);

      _products = (data as List).map((row) => Product.fromMap(row)).toList();
    } on PostgrestException catch (e) {
      _errorMessage = 'Gagal memuat produk: ${e.message}';
    } catch (e) {
      _errorMessage = 'Terjadi kesalahan: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ─────────────────────────────────────────
  // FETCH PRODUK MILIK PENJUAL (untuk seller)
  // ─────────────────────────────────────────
  Future<void> fetchMyProducts(String sellerId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final data = await supabase
          .from('products')
          .select()
          .eq('seller_id', sellerId)
          .order('created_at', ascending: false);

      _products = (data as List).map((row) => Product.fromMap(row)).toList();
    } on PostgrestException catch (e) {
      _errorMessage = 'Gagal memuat produk: ${e.message}';
    } catch (e) {
      _errorMessage = 'Terjadi kesalahan: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ─────────────────────────────────────────
  // TAMBAH PRODUK (penjual)
  // ─────────────────────────────────────────
  Future<String?> addProduct(Product product) async {
    try {
      await supabase.from('products').insert(product.toMap());
      // Refresh list setelah insert
      await fetchMyProducts(product.sellerId);
      return null;
    } on PostgrestException catch (e) {
      return 'Gagal menambah produk: ${e.message}';
    } catch (e) {
      return 'Terjadi kesalahan: $e';
    }
  }

  // ─────────────────────────────────────────
  // UPDATE PRODUK (penjual)
  // ─────────────────────────────────────────
  Future<String?> updateProduct(String id, Map<String, dynamic> updates) async {
    try {
      updates['updated_at'] = DateTime.now().toIso8601String();
      await supabase.from('products').update(updates).eq('id', id);
      final idx = _products.indexWhere((p) => p.id == id);
      if (idx >= 0) {
        // Reload produk yang diupdate
        final data = await supabase.from('products').select().eq('id', id).single();
        _products[idx] = Product.fromMap(data);
        notifyListeners();
      }
      return null;
    } on PostgrestException catch (e) {
      return 'Gagal update produk: ${e.message}';
    } catch (e) {
      return 'Terjadi kesalahan: $e';
    }
  }

  // ─────────────────────────────────────────
  // HAPUS PRODUK (penjual, soft-delete)
  // ─────────────────────────────────────────
  Future<String?> deleteProduct(String id) async {
    try {
      // Soft delete: set is_active = false
      await supabase.from('products').update({'is_active': false}).eq('id', id);
      _products.removeWhere((p) => p.id == id);
      notifyListeners();
      return null;
    } on PostgrestException catch (e) {
      return 'Gagal hapus produk: ${e.message}';
    } catch (e) {
      return 'Terjadi kesalahan: $e';
    }
  }
}

// ══════════════════════════════════════════════════════════════
// ORDER PROVIDER  (buat & kelola pesanan)
// ══════════════════════════════════════════════════════════════
class OrderProvider extends ChangeNotifier {
  List<Order> _orders     = [];
  bool        _isLoading  = false;
  String?     _errorMessage;

  List<Order> get orders       => _orders;
  bool        get isLoading    => _isLoading;
  String?     get errorMessage => _errorMessage;

  // Ambil order milik pembeli
  Future<void> fetchMyOrders(String buyerId) async {
    _isLoading = true;
    notifyListeners();

    try {
      final data = await supabase
          .from('orders')
          .select()
          .eq('buyer_id', buyerId)
          .order('created_at', ascending: false);

      _orders = (data as List).map((row) => Order.fromMap(row)).toList();
    } catch (e) {
      _errorMessage = 'Gagal memuat pesanan: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Ambil order yang mengandung produk penjual
  Future<void> fetchSellerOrders(String sellerId) async {
    _isLoading = true;
    notifyListeners();

    try {
      // Join orders → order_items → products
      final data = await supabase
          .from('orders')
          .select('*, order_items!inner(*, products!inner(seller_id))')
          .eq('order_items.products.seller_id', sellerId)
          .order('created_at', ascending: false);

      _orders = (data as List).map((row) => Order.fromMap(row)).toList();
    } catch (e) {
      _errorMessage = 'Gagal memuat pesanan: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Buat order baru (dipanggil saat checkout selesai)
  Future<String?> createOrder({
    required String         buyerId,
    required List<CartItem> items,
    required double         totalAmount,
    required String         shippingAddress,
    required String         shippingMethod,
    required String         paymentMethod,
    String                  note = '',
  }) async {
    try {
      // 1. Insert ke tabel orders — Supabase mengembalikan baris yang baru dibuat
      final orderData = await supabase.from('orders').insert({
        'buyer_id':         buyerId,
        'total_amount':     totalAmount,
        'shipping_address': shippingAddress,
        'shipping_method':  shippingMethod,
        'payment_method':   paymentMethod,
        'note':             note,
        'status':           'pending',
      }).select().single(); // .select().single() → kembalikan baris hasil insert

      final orderId = orderData['id'] as String;

      // 2. Insert semua item ke tabel order_items
      final orderItems = items.map((item) => {
        'order_id':   orderId,
        'product_id': item.product.id,
        'quantity':   item.quantity,
        'price':      item.product.price,
      }).toList();

      await supabase.from('order_items').insert(orderItems);

      return orderId; // kembalikan ID order untuk halaman sukses
    } on PostgrestException catch (e) {
      return 'Error: ${e.message}';
    } catch (e) {
      return 'Terjadi kesalahan: $e';
    }
  }

  // Update status order (oleh penjual)
  Future<String?> updateOrderStatus(String orderId, String newStatus) async {
    try {
      await supabase
          .from('orders')
          .update({'status': newStatus, 'updated_at': DateTime.now().toIso8601String()})
          .eq('id', orderId);

      final idx = _orders.indexWhere((o) => o.id == orderId);
      if (idx >= 0) {
        // Reload dari DB
        final data = await supabase.from('orders').select().eq('id', orderId).single();
        _orders[idx] = Order.fromMap(data);
        notifyListeners();
      }
      return null;
    } catch (e) {
      return 'Gagal update status: $e';
    }
  }
}