// lib/screens/buyer/buyer_orders_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../providers/auth_provider.dart';
import '../../providers/providers.dart';
import '../../utils/app_theme.dart';

class BuyerOrdersScreen extends StatefulWidget {
  const BuyerOrdersScreen({super.key});

  @override
  State<BuyerOrdersScreen> createState() => _BuyerOrdersScreenState();
}

class _BuyerOrdersScreenState extends State<BuyerOrdersScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      context.read<OrderProvider>().fetchMyOrders(auth.currentUser!.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<OrderProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Pesanan Saya')),
      body: orders.isLoading
          ? const Center(child: CircularProgressIndicator())
          : orders.errorMessage != null
              ? _buildError(orders.errorMessage!)
              : orders.orders.isEmpty
                  ? _buildEmpty()
                  : RefreshIndicator(
                      onRefresh: () {
                        final auth = context.read<AuthProvider>();
                        return context.read<OrderProvider>().fetchMyOrders(auth.currentUser!.id);
                      },
                      child: ListView.builder(
                        padding:     const EdgeInsets.all(16),
                        itemCount:   orders.orders.length,
                        itemBuilder: (context, i) => _OrderCard(order: orders.orders[i]),
                      ),
                    ),
    );
  }

  Widget _buildEmpty() => Center(
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(Icons.receipt_long_outlined, size: 100, color: Colors.grey.shade300),
      const SizedBox(height: 20),
      const Text('Belum Ada Pesanan', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Text('Yuk, mulai belanja sekarang!', style: TextStyle(color: Colors.grey.shade500)),
      const SizedBox(height: 24),
      ElevatedButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Mulai Belanja'),
      ),
    ]),
  );

  Widget _buildError(String message) => Center(
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Icon(Icons.error_outline, color: Colors.red, size: 56),
      const SizedBox(height: 12),
      Text(message, style: const TextStyle(color: Colors.red), textAlign: TextAlign.center),
    ]),
  );
}

// ── Kartu satu pesanan ────────────────────────────────────────────
class _OrderCard extends StatelessWidget {
  final Order order;
  const _OrderCard({required this.order});

  // Warna per status
  static const _statusColors = {
    'pending':    Color(0xFFF59E0B),
    'confirmed':  Color(0xFFE94560),
    'processing': Color(0xFF6366F1),
    'shipped':    Color(0xFF0EA5E9),
    'delivered':  Color(0xFF10B981),
    'cancelled':  Colors.red,
  };

  // Icon per status
  static const _statusIcons = {
    'pending':    Icons.hourglass_empty_rounded,
    'confirmed':  Icons.check_circle_outline,
    'processing': Icons.inventory_2_outlined,
    'shipped':    Icons.local_shipping_outlined,
    'delivered':  Icons.done_all_rounded,
    'cancelled':  Icons.cancel_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final color = _statusColors[order.status] ?? Colors.grey;
    final icon  = _statusIcons[order.status]  ?? Icons.help_outline;

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => OrderDetailScreen(order: order)),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color:        Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow:    [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
        ),
        child: Column(children: [
          // Header — status + tanggal
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color:        color.withOpacity(0.08),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 8),
              Text(order.statusLabel,
                  style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13)),
              const Spacer(),
              Text(_formatDate(order.createdAt),
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 11)),
            ]),
          ),

          // Body — info pesanan
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // No. pesanan
              Row(children: [
                const Icon(Icons.tag, size: 14, color: AppTheme.textMuted),
                const SizedBox(width: 4),
                Text('Order #${order.id.substring(0, 8).toUpperCase()}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12,
                        color: AppTheme.textMuted)),
              ]),
              const SizedBox(height: 8),

              // Total & metode bayar
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(AppConstants.formatPrice(order.totalAmount),
                    style: const TextStyle(color: AppTheme.accent,
                        fontWeight: FontWeight.bold, fontSize: 16)),
                _paymentBadge(order.paymentMethod),
              ]),
              const SizedBox(height: 8),

              // Kurir & alamat
              Row(children: [
                const Icon(Icons.local_shipping_outlined, size: 14, color: AppTheme.textMuted),
                const SizedBox(width: 4),
                Text(order.shippingMethod,
                    style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
              ]),
              const SizedBox(height: 4),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.location_on_outlined, size: 14, color: AppTheme.textMuted),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(order.shippingAddress,
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                ),
              ]),
              const SizedBox(height: 10),

              // Lihat detail
              Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                Text('Lihat Detail',
                    style: TextStyle(color: AppTheme.accent, fontSize: 12,
                        fontWeight: FontWeight.w600)),
                const SizedBox(width: 4),
                const Icon(Icons.arrow_forward_ios, size: 12, color: AppTheme.accent),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _paymentBadge(String method) {
    final names = {
      'bca': 'BCA VA', 'mandiri': 'Mandiri VA', 'bni': 'BNI VA', 'bri': 'BRI VA',
      'gopay': 'GoPay', 'ovo': 'OVO', 'dana': 'DANA', 'shopeepay': 'ShopeePay',
      'cod': 'COD', 'credit': 'Kartu Kredit',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.primary.withOpacity(0.08),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(names[method] ?? method,
          style: const TextStyle(fontSize: 11, color: AppTheme.primary, fontWeight: FontWeight.w600)),
    );
  }

  String _formatDate(DateTime dt) {
    const months = ['Jan','Feb','Mar','Apr','Mei','Jun','Jul','Agu','Sep','Okt','Nov','Des'];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }
}

// ══════════════════════════════════════════════════════════════════
// HALAMAN DETAIL PESANAN + TRACKING STATUS
// ══════════════════════════════════════════════════════════════════
class OrderDetailScreen extends StatelessWidget {
  final Order order;
  const OrderDetailScreen({super.key, required this.order});

  static const _statusColors = {
    'pending':    Color(0xFFF59E0B),
    'confirmed':  Color(0xFFE94560),
    'processing': Color(0xFF6366F1),
    'shipped':    Color(0xFF0EA5E9),
    'delivered':  Color(0xFF10B981),
    'cancelled':  Colors.red,
  };

  // Urutan status untuk progress tracker
  static const _statusFlow = [
    'pending', 'confirmed', 'processing', 'shipped', 'delivered'
  ];

  static const _statusInfo = {
    'pending':    ('Menunggu Konfirmasi', 'Pesanan berhasil dibuat, menunggu konfirmasi penjual'),
    'confirmed':  ('Dikonfirmasi',        'Penjual sudah mengkonfirmasi pesananmu'),
    'processing': ('Diproses',            'Penjual sedang menyiapkan barangmu'),
    'shipped':    ('Dalam Pengiriman',    'Paketmu sedang dalam perjalanan'),
    'delivered':  ('Selesai',             'Paket sudah tiba di tujuan 🎉'),
    'cancelled':  ('Dibatalkan',          'Pesanan ini telah dibatalkan'),
  };

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColors[order.status] ?? Colors.grey;
    final isCancelled = order.status == 'cancelled';

    // Index status saat ini di flow (untuk progress bar)
    final currentIdx = _statusFlow.indexOf(order.status);

    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(title: const Text('Detail Pesanan')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

          // ── Status utama ────────────────────────────────────
          Container(
            width:   double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color:        statusColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
              border:       Border.all(color: statusColor.withOpacity(0.3)),
            ),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color:  statusColor.withOpacity(0.15),
                  shape:  BoxShape.circle,
                ),
                child: Icon(_getStatusIcon(order.status), color: statusColor, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_statusInfo[order.status]?.$1 ?? order.status,
                    style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 4),
                Text(_statusInfo[order.status]?.$2 ?? '',
                    style: TextStyle(color: statusColor.withOpacity(0.8), fontSize: 12)),
              ])),
            ]),
          ),
          const SizedBox(height: 16),

          // ── Progress tracker (timeline) ─────────────────────
          if (!isCancelled)
            _buildTimeline(currentIdx),

          if (!isCancelled) const SizedBox(height: 16),

          // ── Info pesanan ────────────────────────────────────
          _sectionCard(
            title: 'Informasi Pesanan',
            icon:  Icons.receipt_outlined,
            child: Column(children: [
              _infoRow('No. Pesanan',  '#${order.id.substring(0, 8).toUpperCase()}'),
              _infoRow('Tanggal',      _formatDateFull(order.createdAt)),
              _infoRow('Status',       order.statusLabel, valueColor: statusColor),
              _infoRow('Metode Bayar', _getPaymentName(order.paymentMethod)),
            ]),
          ),
          const SizedBox(height: 12),

          // ── Info pengiriman ─────────────────────────────────
          _sectionCard(
            title: 'Pengiriman',
            icon:  Icons.local_shipping_outlined,
            child: Column(children: [
              _infoRow('Kurir',   order.shippingMethod),
              _infoRow('Alamat',  order.shippingAddress, multiLine: true),
              if (order.note.isNotEmpty)
                _infoRow('Catatan', order.note, multiLine: true),
            ]),
          ),
          const SizedBox(height: 12),

          // ── Ringkasan pembayaran ────────────────────────────
          _sectionCard(
            title: 'Ringkasan Pembayaran',
            icon:  Icons.payments_outlined,
            child: Column(children: [
              _infoRow('Total Pesanan', AppConstants.formatPrice(order.totalAmount),
                  valueColor: AppTheme.accent, valueBold: true),
            ]),
          ),
          const SizedBox(height: 24),

          // ── Estimasi tiba ───────────────────────────────────
          if (order.status == 'shipped')
            Container(
              width:   double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color:        const Color(0xFF0EA5E9).withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
                border:       Border.all(color: const Color(0xFF0EA5E9).withOpacity(0.3)),
              ),
              child: Row(children: [
                const Icon(Icons.access_time_outlined, color: Color(0xFF0EA5E9), size: 20),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text('Estimasi tiba dalam 1-5 hari kerja',
                      style: TextStyle(color: Color(0xFF0EA5E9), fontWeight: FontWeight.w600)),
                ),
              ]),
            ),

          if (order.status == 'delivered')
            Container(
              width:   double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color:        AppTheme.success.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
                border:       Border.all(color: AppTheme.success.withOpacity(0.3)),
              ),
              child: const Row(children: [
                Icon(Icons.verified_outlined, color: AppTheme.success, size: 20),
                SizedBox(width: 10),
                Expanded(
                  child: Text('Pesanan telah sampai. Terima kasih sudah belanja di ShopNow! 🎉',
                      style: TextStyle(color: AppTheme.success, fontWeight: FontWeight.w600)),
                ),
              ]),
            ),

          const SizedBox(height: 24),
        ]),
      ),
    );
  }

  // ── Timeline progress tracker ─────────────────────────────────
  Widget _buildTimeline(int currentIdx) {
    return Container(
      padding:    const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow:    [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Icon(Icons.timeline, color: AppTheme.accent, size: 18),
          SizedBox(width: 8),
          Text('Progress Pesanan', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        ]),
        const SizedBox(height: 16),
        ..._statusFlow.asMap().entries.map((entry) {
          final idx    = entry.key;
          final status = entry.value;
          final isDone = idx <= currentIdx;
          final isNow  = idx == currentIdx;
          final isLast = idx == _statusFlow.length - 1;

          final color = isDone ? (_statusColors[status] ?? AppTheme.success) : Colors.grey.shade300;
          final info  = _statusInfo[status];

          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Titik & garis
            Column(children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: 28, height: 28,
                decoration: BoxDecoration(
                  color:  isDone ? color : Colors.grey.shade200,
                  shape:  BoxShape.circle,
                  border: isNow ? Border.all(color: color, width: 3) : null,
                  boxShadow: isNow ? [BoxShadow(color: color.withOpacity(0.4), blurRadius: 8)] : [],
                ),
                child: Icon(
                  isDone ? Icons.check_rounded : Icons.circle,
                  color: isDone ? Colors.white : Colors.grey.shade400,
                  size:  isDone ? 16 : 8,
                ),
              ),
              if (!isLast)
                Container(
                  width: 2, height: 36,
                  color: idx < currentIdx ? color : Colors.grey.shade200,
                ),
            ]),
            const SizedBox(width: 14),

            // Label & deskripsi
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: isLast ? 0 : 20, top: 4),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(info?.$1 ?? status,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize:   13,
                        color:      isDone ? AppTheme.textDark : Colors.grey.shade400,
                      )),
                  if (isNow) ...[
                    const SizedBox(height: 3),
                    Text(info?.$2 ?? '',
                        style: TextStyle(fontSize: 11, color: color)),
                  ],
                ]),
              ),
            ),
          ]);
        }),
      ]),
    );
  }

  // ── Helper widgets ────────────────────────────────────────────
  Widget _sectionCard({required String title, required IconData icon, required Widget child}) {
    return Container(
      padding:    const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow:    [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, color: AppTheme.accent, size: 18),
          const SizedBox(width: 8),
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        ]),
        const Divider(height: 20),
        child,
      ]),
    );
  }

  Widget _infoRow(String label, String value, {
    Color? valueColor, bool valueBold = false, bool multiLine = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: multiLine ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: const TextStyle(color: AppTheme.textMuted, fontSize: 13)),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize:   13,
                fontWeight: valueBold ? FontWeight.bold : FontWeight.w500,
                color:      valueColor ?? AppTheme.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  IconData _getStatusIcon(String status) {
    const icons = {
      'pending':    Icons.hourglass_empty_rounded,
      'confirmed':  Icons.check_circle_outline,
      'processing': Icons.inventory_2_outlined,
      'shipped':    Icons.local_shipping_outlined,
      'delivered':  Icons.done_all_rounded,
      'cancelled':  Icons.cancel_outlined,
    };
    return icons[status] ?? Icons.help_outline;
  }

  String _getPaymentName(String id) {
    const names = {
      'bca': 'BCA Virtual Account', 'mandiri': 'Mandiri Virtual Account',
      'bni': 'BNI Virtual Account', 'bri': 'BRI Virtual Account',
      'gopay': 'GoPay', 'ovo': 'OVO', 'dana': 'DANA', 'shopeepay': 'ShopeePay',
      'cod': 'Cash on Delivery', 'credit': 'Kartu Kredit/Debit',
    };
    return names[id] ?? id;
  }

  String _formatDateFull(DateTime dt) {
    const months = ['Januari','Februari','Maret','April','Mei','Juni',
        'Juli','Agustus','September','Oktober','November','Desember'];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}, '
        '${dt.hour.toString().padLeft(2,'0')}:${dt.minute.toString().padLeft(2,'0')}';
  }
}