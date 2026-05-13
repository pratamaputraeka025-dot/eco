// lib/screens/seller/seller_orders_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../providers/auth_provider.dart';
import '../../providers/providers.dart';
import '../../utils/app_theme.dart';

class SellerOrdersScreen extends StatefulWidget {
  const SellerOrdersScreen({super.key});

  @override
  State<SellerOrdersScreen> createState() => _SellerOrdersScreenState();
}

class _SellerOrdersScreenState extends State<SellerOrdersScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      context.read<OrderProvider>().fetchSellerOrders(auth.currentUser!.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<OrderProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Pesanan Masuk')),
      body: orders.isLoading
          ? const Center(child: CircularProgressIndicator())
          : orders.orders.isEmpty
              ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.inbox_outlined, size: 80, color: Colors.grey.shade300),
                  const SizedBox(height: 16),
                  const Text('Belum ada pesanan', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ]))
              : ListView.builder(
                  padding:     const EdgeInsets.all(16),
                  itemCount:   orders.orders.length,
                  itemBuilder: (context, i) => _OrderCard(order: orders.orders[i]),
                ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final Order order;
  const _OrderCard({required this.order});

  static const _statusColors = {
    'pending':    AppTheme.warning,
    'confirmed':  AppTheme.accent,
    'processing': Color(0xFF6366F1),
    'shipped':    Color(0xFF0EA5E9),
    'delivered':  AppTheme.success,
    'cancelled':  Colors.red,
  };

  // Penjual hanya bisa update sampai 'shipped'
  // Status 'delivered' hanya bisa diupdate oleh PEMBELI (konfirmasi terima barang)
  static const _nextStatus = {
    'pending':    'confirmed',
    'confirmed':  'processing',
    'processing': 'shipped',
  };

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColors[order.status] ?? Colors.grey;
    final next        = _nextStatus[order.status];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow:    [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Header
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('Order #${order.id.substring(0, 8).toUpperCase()}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          Container(
            padding:    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: statusColor.withOpacity(0.12), borderRadius: BorderRadius.circular(20)),
            child:      Text(order.statusLabel, style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 12)),
          ),
        ]),
        const SizedBox(height: 8),
        Text(AppConstants.formatPrice(order.totalAmount),
            style: const TextStyle(color: AppTheme.accent, fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 4),
        Text('Kirim ke: ${order.shippingAddress}',
            maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
        Text('Via ${order.shippingMethod}  •  ${order.paymentMethod}',
            style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
        const SizedBox(height: 4),
        Text(_formatDate(order.createdAt), style: TextStyle(color: Colors.grey.shade400, fontSize: 11)),

        // Tombol update status (penjual)
        if (next != null) ...[
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _statusColors[next] ?? AppTheme.accent,
                padding: const EdgeInsets.symmetric(vertical: 10),
              ),
              onPressed: () async {
                final err = await context.read<OrderProvider>().updateOrderStatus(order.id, next);
                if (err != null && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(err), backgroundColor: Colors.red));
                }
              },
              child: Text('Tandai: ${Order(
                id: '', buyerId: '', items: [], totalAmount: 0,
                status: next, createdAt: DateTime.now(),
                paymentMethod: '', shippingAddress: '', shippingMethod: '',
              ).statusLabel}'),
            ),
          ),
        ],

        // Info: status shipped → menunggu konfirmasi penerima dari pembeli
        if (order.status == 'shipped') ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF0EA5E9).withOpacity(0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFF0EA5E9).withOpacity(0.3)),
            ),
            child: const Row(children: [
              Icon(Icons.info_outline, color: Color(0xFF0EA5E9), size: 16),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Menunggu pembeli mengkonfirmasi penerimaan barang',
                  style: TextStyle(color: Color(0xFF0EA5E9), fontSize: 11),
                ),
              ),
            ]),
          ),
        ],
      ]),
    );
  }

  String _formatDate(DateTime dt) {
    return '${dt.day}/${dt.month}/${dt.year}  ${dt.hour.toString().padLeft(2,'0')}:${dt.minute.toString().padLeft(2,'0')}';
  }
}