// lib/screens/seller/seller_home_screen.dart
//
// Dashboard utama penjual:
//  - Daftar produk miliknya
//  - Tombol tambah produk
//  - Kelola pesanan masuk

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/providers.dart';
import '../../utils/app_theme.dart';
import 'add_product_screen.dart';
import 'seller_orders_screen.dart';

class SellerHomeScreen extends StatefulWidget {
  const SellerHomeScreen({super.key});

  @override
  State<SellerHomeScreen> createState() => _SellerHomeScreenState();
}

class _SellerHomeScreenState extends State<SellerHomeScreen> {
  @override
  void initState() {
    super.initState();
    // Muat produk milik penjual saat pertama kali buka
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      context.read<ProductProvider>().fetchMyProducts(auth.currentUser!.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth     = context.watch<AuthProvider>();
    final products = context.watch<ProductProvider>();

    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        title: Text('Toko ${auth.currentUser?.name ?? ''}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.receipt_long_outlined),
            tooltip: 'Pesanan Masuk',
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const SellerOrdersScreen())),
          ),
          IconButton(
            icon:     const Icon(Icons.logout),
            tooltip:  'Keluar',
            onPressed: () => _confirmLogout(context),
          ),
        ],
      ),
      body: products.isLoading
          ? const Center(child: CircularProgressIndicator())
          : products.errorMessage != null
              ? Center(child: Text(products.errorMessage!, style: const TextStyle(color: Colors.red)))
              : products.products.isEmpty
                  ? _buildEmpty()
                  : _buildProductList(products),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddProductScreen()),
        ).then((_) {
          // Refresh setelah kembali dari halaman tambah produk
          context.read<ProductProvider>().fetchMyProducts(auth.currentUser!.id);
        }),
        backgroundColor: AppTheme.accent,
        icon:  const Icon(Icons.add, color: Colors.white),
        label: const Text('Tambah Produk', style: TextStyle(color: Colors.white)),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.store_mall_directory_outlined, size: 100, color: Colors.grey.shade300),
        const SizedBox(height: 20),
        const Text('Belum Ada Produk', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text('Mulai tambahkan produk untuk dijual!',
            style: TextStyle(color: Colors.grey.shade500)),
      ]),
    );
  }

  Widget _buildProductList(ProductProvider products) {
    return ListView.builder(
      padding:     const EdgeInsets.all(16),
      itemCount:   products.products.length,
      itemBuilder: (context, index) {
        final product = products.products[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color:        Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow:    [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
          ),
          child: Row(children: [
            // Gambar produk
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                product.imageUrl,
                width: 72, height: 72, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  width: 72, height: 72, color: Colors.grey.shade100,
                  child: const Icon(Icons.image),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(product.name,
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 4),
                Text(AppConstants.formatPrice(product.price),
                    style: const TextStyle(color: AppTheme.accent, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Row(children: [
                  _badge('Stok: ${product.stock}', product.stock > 5 ? AppTheme.success : AppTheme.warning),
                  const SizedBox(width: 8),
                  _badge(product.category, AppTheme.primary.withOpacity(0.7)),
                ]),
              ]),
            ),
            // Tombol hapus (soft delete)
            IconButton(
              icon:  const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: () => _confirmDelete(context, product.id, product.name),
            ),
          ]),
        );
      },
    );
  }

  Widget _badge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(20)),
      child: Text(text, style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.w600)),
    );
  }

  void _confirmDelete(BuildContext context, String id, String name) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Hapus Produk'),
        content: Text('Hapus "$name"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            style:     ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(ctx);
              final err = await context.read<ProductProvider>().deleteProduct(id);
              if (err != null && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(err), backgroundColor: Colors.red));
              }
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape:   RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title:   const Text('Keluar'),
        content: const Text('Yakin ingin keluar?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () { Navigator.pop(ctx); context.read<AuthProvider>().logout(); },
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
  }
}