import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'package:intl/intl.dart';
import '../services/printer_service.dart';

class LaporanAngkringanPage extends StatefulWidget {
  const LaporanAngkringanPage({super.key});

  @override
  State<LaporanAngkringanPage> createState() => _LaporanAngkringanPageState();
}

class _LaporanAngkringanPageState extends State<LaporanAngkringanPage> {
  Widget _filterChip(String label, VoidCallback onRemove) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.blue.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.blue),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: const TextStyle(color: Colors.blue)),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: onRemove,
            child: const Icon(Icons.close, size: 16, color: Colors.blue),
          ),
        ],
      ),
    );
  }

  void showDetailPesanan(Map<String, dynamic> trx) {
    print(trx);
    final items = trx['items'] ?? [];

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text("Detail ${trx['kode_transaksi'] ?? '-'}"),
        content: SizedBox(
          width: 350,
          child: SingleChildScrollView(
            child: items.isEmpty
                ? const Text("Tidak ada detail pesanan")
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        "Kasir: ${trx['nama_kasir'] ?? '-'}",
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        "Metode Pembayaran: ${trx['metode_pembayaran'] ?? '-'}",
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),

                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: items.length,
                        itemBuilder: (context, index) {
                          final item = items[index];

                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(item['menu']?['nama'] ?? '-'),
                            subtitle: Text(
                              "${item['qty']} x ${rupiah(item['harga'])}",
                            ),
                            trailing: Text(
                              rupiah(item['subtotal']),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.green,
                              ),
                            ),
                          );
                        },
                      ),

                      const Divider(),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "TOTAL",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            rupiah(trx['total']),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Tutup"),
          ),

          ElevatedButton.icon(
            icon: const Icon(Icons.print),
            label: const Text("Print Resi"),
            onPressed: () async {
              try {
                final items = (trx['items'] as List).map((e) {
                  return {
                    "name": e['menu']?['nama'] ?? '-',
                    "qty": toInt(e['qty']),
                    "price": toInt(e['harga']),
                    "subtotal": toInt(e['subtotal']),
                  };
                }).toList();

                await PrinterService.printAngkringan(
                  storeName: "ANGKRINGAN ANTARSUKHA",
                  cashier: trx['nama_kasir'] ?? '-',
                  payment: trx['metode_pembayaran'] ?? '-',
                  items: items,
                  total: toInt(trx['total']),
                  bayar: toInt(trx['jumlah_bayar']),
                  kembali: toInt(trx['kembalian']),
                );
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Berhasil print resi")),
                );
              } catch (e) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text("Gagal print: $e")));
              }
            },
          ),
        ],
      ),
    );
  }

  int toInt(dynamic value) {
    return (double.tryParse(value.toString()) ?? 0).toInt();
  }

  List data = [];
  String? kasir;
  DateTime? tanggal;

  final List<String> kasirList = ["Caca", "Randi", "Hiba", "Balqis"];

  String rupiah(dynamic number) {
    final value = double.tryParse(number.toString()) ?? 0;
    return NumberFormat.currency(
      locale: 'id',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(value);
  }

  Widget _summaryItem(String title, String value) {
    return Column(
      children: [
        Text(title, style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ],
    );
  }

  int totalPendapatan = 0;
  int totalTransaksi = 0;

  Future loadData() async {
    final res = await ApiService.fetchAngkringanTransactions(
      kasir: kasir,
      tanggal: tanggal != null
          ? DateFormat('yyyy-MM-dd').format(tanggal!)
          : null,
    );

    setState(() {
      data = res;
      totalTransaksi = res.length;
      totalPendapatan = res.fold(0, (sum, item) {
        final value = double.tryParse(item['total'].toString()) ?? 0;
        return sum + value.toInt();
      });
    });
  }

  @override
  void initState() {
    super.initState();
    loadData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Laporan Angkringan")),

      body: Column(
        children: [
          /// FILTER
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                /// 🔥 ROW FILTER (AMAN)
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField(
                        hint: const Text("Pilih Kasir"),
                        value: kasir,
                        items: kasirList.map((e) {
                          return DropdownMenuItem(value: e, child: Text(e));
                        }).toList(),
                        onChanged: (v) {
                          setState(() {
                            kasir = v;
                            tanggal = null;
                          });
                          loadData();
                        },
                      ),
                    ),

                    IconButton(
                      icon: const Icon(Icons.date_range),
                      onPressed: () async {
                        DateTime? picked = await showDatePicker(
                          context: context,
                          initialDate: DateTime.now(),
                          firstDate: DateTime(2023),
                          lastDate: DateTime(2030),
                        );

                        if (picked != null) {
                          setState(() => tanggal = picked);
                          loadData();
                        }
                      },
                    ),

                    IconButton(
                      icon: const Icon(Icons.refresh),
                      onPressed: () {
                        setState(() {
                          kasir = null;
                          tanggal = null;
                        });
                        loadData();
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                /// 🔥 FILTER INDICATOR (PINDAH KE SINI)
                if (kasir != null || tanggal != null)
                  Wrap(
                    children: [
                      if (kasir != null)
                        _filterChip("Kasir: $kasir", () {
                          setState(() => kasir = null);
                          loadData();
                        }),

                      if (tanggal != null)
                        _filterChip(
                          DateFormat('dd MMM yyyy').format(tanggal!),
                          () {
                            setState(() => tanggal = null);
                            loadData();
                          },
                        ),
                    ],
                  ),
              ],
            ),
          ),
          Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: const LinearGradient(
                colors: [Colors.blue, Colors.indigo],
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _summaryItem("Transaksi", "$totalTransaksi"),
                _summaryItem("Pendapatan", rupiah(totalPendapatan)),
                _summaryItem(
                  "Rata-rata",
                  totalTransaksi == 0
                      ? "Rp 0"
                      : rupiah(totalPendapatan ~/ totalTransaksi),
                ),
              ],
            ),
          ),

          /// LIST DATA
          Expanded(
            child: ListView.builder(
              itemCount: data.length,
              itemBuilder: (context, index) {
                if (index >= data.length) return const SizedBox();

                final trx = data[index];

                return Container(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      /// CARD UTAMA
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(12, 20, 12, 12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          color: Colors.grey[900],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              trx['kode_transaksi'] ?? "-",
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              "Kasir: ${trx['nama_kasir'] ?? '-'}",
                              style: const TextStyle(color: Colors.white70),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              rupiah(trx['total']),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: Colors.green,
                              ),
                            ),
                          ],
                        ),
                      ),

                      /// 🔥 FLOATING PRINT (PASTI MUNCUL)
                      Positioned(
                        top: 6,
                        right: 6,
                        child: GestureDetector(
                          onTap: () async {
                            try {
                              final items = (trx['items'] as List? ?? []).map((
                                e,
                              ) {
                                return {
                                  "name": e['menu']?['nama'] ?? '-',
                                  "qty": toInt(e['qty']),
                                  "price": toInt(e['harga']),
                                  "subtotal": toInt(e['subtotal']),
                                };
                              }).toList();

                              print("""
========== DATA PRINT ==========
Store   : ANGKRINGAN ANTARSUKHA
Kasir   : ${trx['nama_kasir']}
Payment : ${trx['metode_pembayaran']}
Total   : ${toInt(trx['total'])}
Bayar   : ${toInt(trx['jumlah_bayar'])}
===============================
""");

                              for (final item in items) {
                                print(
                                  "${item['name']} | qty=${item['qty']} | price=${item['price']} | subtotal=${item['subtotal']}",
                                );
                              }

                              await PrinterService.printAngkringan(
                                storeName: "ANGKRINGAN ANTARSUKHA",
                                cashier: trx['nama_kasir'] ?? '-',
                                payment: trx['metode_pembayaran'] ?? '-',
                                items: items,
                                total: toInt(trx['total']),
                                bayar: toInt(trx['jumlah_bayar']),
                                kembali: toInt(trx['kembalian']),
                              );

                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text("Berhasil print resi"),
                                  ),
                                );
                              }
                            } catch (e) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text("Gagal print: $e")),
                                );
                              }
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: const BoxDecoration(
                              color: Colors.green,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.print,
                              size: 16,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),

                      /// DETAIL BUTTON
                      Positioned(
                        bottom: 10,
                        right: 10,
                        child: GestureDetector(
                          onTap: () => showDetailPesanan(trx),
                          child: const Icon(
                            Icons.arrow_forward_ios,
                            size: 14,
                            color: Colors.white70,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
