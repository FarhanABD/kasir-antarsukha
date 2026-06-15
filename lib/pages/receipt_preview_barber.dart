import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ReceiptPreviewBarber extends StatelessWidget {
  final String shopName;
  final String cashier;
  final String barber;
  final List<Map<String, dynamic>> services;
  final int total;
  final int bayar;
  final Future<void> Function() onPrint;

  const ReceiptPreviewBarber({
    super.key,
    required this.shopName,
    required this.cashier,
    required this.barber,
    required this.services,
    required this.total,
    required this.bayar,
    required this.onPrint,
  });

  String rupiah(int number) {
    return NumberFormat.currency(
      locale: 'id',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(number);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final subText = isDark ? Colors.grey[400] : Colors.grey;

    return Scaffold(
      appBar: AppBar(title: const Text("Preview Struk Barber")),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: Container(
                width: 288,
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 12,
                ),
                color: isDark ? Colors.black : Colors.white,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      shopName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    Text(
                      DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now()),
                      style: TextStyle(fontSize: 10, color: subText),
                    ),

                    const Divider(),

                    _row("Kasir", cashier),
                    _row("Barber", barber),

                    const Divider(),

                    ...services.map((item) {
                      return _row(item['name'], rupiah(item['price']));
                    }),

                    const Divider(),

                    _row("TOTAL", rupiah(total), bold: true),
                    _row("Bayar", rupiah(bayar)),
                    _row("Kembali", rupiah(bayar - total)),

                    const SizedBox(height: 8),
                    const Text(
                      "WIFI : antarsukha1",
                      style: TextStyle(fontSize: 10),
                    ),
                    const Text(
                      "Password : 12341234",
                      style: TextStyle(fontSize: 10),
                    ),

                    const SizedBox(height: 6),
                    const Text("TERIMA KASIH", style: TextStyle(fontSize: 10)),
                  ],
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(12),
            child: ElevatedButton.icon(
              icon: const Icon(Icons.print),
              label: const Text("CETAK STRUK"),
              onPressed: () async {
                await onPrint();

                if (context.mounted) {
                  Navigator.of(context).popUntil((route) => route.isFirst);
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String left, String right, {bool bold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          left,
          style: TextStyle(
            fontWeight: bold ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        Text(
          right,
          style: TextStyle(
            fontWeight: bold ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ],
    );
  }
}
