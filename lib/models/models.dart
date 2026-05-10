// lib/models/models.dart

// ── UserModel ────────────────────────────────────────────────────
class UserModel {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String address;
  final String role; // 'pembeli' | 'penjual'

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.address,
    required this.role,
  });

  bool get isPembeli => role == 'pembeli';
  bool get isPenjual => role == 'penjual';

  /// Buat UserModel dari row tabel `profiles` Supabase
  factory UserModel.fromMap(Map<String, dynamic> map, String email) {
    return UserModel(
      id:      map['id']      as String,
      name:    map['name']    as String,
      email:   email,
      phone:   map['phone']   as String? ?? '',
      address: map['address'] as String? ?? '',
      role:    map['role']    as String? ?? 'pembeli',
    );
  }
}

// ── Product ──────────────────────────────────────────────────────
class Product {
  final String id;
  final String sellerId;
  final String name;
  final String description;
  final double price;
  final String imageUrl;
  final String category;
  final double rating;
  final int    stock;
  final bool   isActive;

  const Product({
    required this.id,
    required this.sellerId,
    required this.name,
    required this.description,
    required this.price,
    required this.imageUrl,
    required this.category,
    required this.rating,
    required this.stock,
    this.isActive = true,
  });

  /// Buat Product dari row tabel `products` Supabase
  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id:          map['id']          as String,
      sellerId:    map['seller_id']   as String,
      name:        map['name']        as String,
      description: map['description'] as String? ?? '',
      price:       (map['price'] as num).toDouble(),
      imageUrl:    map['image_url']   as String? ?? '',
      category:    map['category']    as String,
      rating:      (map['rating'] as num? ?? 0).toDouble(),
      stock:       map['stock']       as int? ?? 0,
      isActive:    map['is_active']   as bool? ?? true,
    );
  }

  /// Konversi ke Map untuk insert/update ke Supabase
  Map<String, dynamic> toMap() => {
    'seller_id':   sellerId,
    'name':        name,
    'description': description,
    'price':       price,
    'image_url':   imageUrl,
    'category':    category,
    'stock':       stock,
  };
}

// ── CartItem ─────────────────────────────────────────────────────
class CartItem {
  final Product product;
  int quantity;

  CartItem({required this.product, this.quantity = 1});

  double get totalPrice => product.price * quantity;
}

// ── Order ────────────────────────────────────────────────────────
class Order {
  final String         id;
  final String         buyerId;
  final List<CartItem> items;
  final double         totalAmount;
  final String         status;
  final DateTime       createdAt;
  final String         paymentMethod;
  final String         shippingAddress;
  final String         shippingMethod;
  final String         note;

  const Order({
    required this.id,
    required this.buyerId,
    required this.items,
    required this.totalAmount,
    required this.status,
    required this.createdAt,
    required this.paymentMethod,
    required this.shippingAddress,
    required this.shippingMethod,
    this.note = '',
  });

  factory Order.fromMap(Map<String, dynamic> map) {
    return Order(
      id:              map['id']               as String,
      buyerId:         map['buyer_id']         as String,
      items:           [],           // diisi terpisah jika perlu
      totalAmount:     (map['total_amount'] as num).toDouble(),
      status:          map['status']           as String,
      createdAt:       DateTime.parse(map['created_at'] as String),
      paymentMethod:   map['payment_method']   as String,
      shippingAddress: map['shipping_address'] as String,
      shippingMethod:  map['shipping_method']  as String,
      note:            map['note']             as String? ?? '',
    );
  }

  String get statusLabel {
    const labels = {
      'pending':    'Menunggu Konfirmasi',
      'confirmed':  'Dikonfirmasi',
      'processing': 'Diproses',
      'shipped':    'Dikirim',
      'delivered':  'Selesai',
      'cancelled':  'Dibatalkan',
    };
    return labels[status] ?? status;
  }
}