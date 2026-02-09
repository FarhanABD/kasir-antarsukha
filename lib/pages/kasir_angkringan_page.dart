import 'package:flutter/material.dart';
import '../models/menu_model.dart';
import '../services/api_service.dart';
import 'receipt_preview_page.dart';
import '../services/thermal_printer_service.dart';

class KasirAngkringanPage extends StatefulWidget {
  const KasirAngkringanPage({super.key});

  @override
  State<KasirAngkringanPage> createState() => _KasirAngkringanPageState();
}

class _KasirAngkringanPageState extends State<KasirAngkringanPage> {
  String? selectedKasir;
  String? paymentMethod;
  String? selectedPrinter;
  int selisihBayar = 0;

  final TextEditingController bayarController = TextEditingController();
  final TextEditingController searchMenuController = TextEditingController();

  List<Map<String, dynamic>> cart = [];
  int total = 0;

  List<MenuModel> menus = [];
  bool loadingMenu = true;

  List<Map<String, dynamic>> holdTransactions = [];

  Future<void> simpanTransaksi() async {
    if (cart.isEmpty || selectedKasir == null || paymentMethod == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Lengkapi transaksi terlebih dahulu")),
      );
      return;
    }

    final bayarInput = int.tryParse(bayarController.text) ?? 0;
    final bayarFix = paymentMethod == 'Cash' ? bayarInput : total;

    if (paymentMethod == 'Cash' && bayarFix < total) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Uang bayar kurang")));
      return;
    }

    /// ================= PAYLOAD API =================
    final payload = {
      "payment": paymentMethod!.toLowerCase(),
      "bayar": bayarFix,
      "kasir": selectedKasir,
      "items": cart.map((e) {
        return {"menu_id": e['menu_id'], "qty": e['qty']};
      }).toList(),
    };

    final success = await ApiService.saveAngkringanTransaction(payload);

    if (!mounted || !success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Gagal menyimpan transaksi")),
      );
      return;
    }

    /// ================= DATA CETAK =================
    final itemsForPrint = cart.map((e) {
      return {
        "name": e['name'],
        "qty": e['qty'],
        "price": e['price'],
        "subtotal": e['qty'] * e['price'],
      };
    }).toList();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReceiptPreviewPage(
          storeName: "ANGKRINGAN ANTARSUKHA",
          cashier: selectedKasir!,
          payment: paymentMethod!,
          items: itemsForPrint, // ✅ FIX
          total: total,
          bayar: bayarFix,
          onPrint: () async {
            await ThermalPrinterService.printStruk(
              storeName: "ANGKRINGAN ANTARSUKHA",
              cashier: selectedKasir!,
              payment: paymentMethod!,
              items: itemsForPrint, // ✅ FIX
              total: total,
              bayar: bayarFix,
            );

            resetForm(); // 🔥 reset SETELAH cetak
          },
        ),
      ),
    );
  }

  void hitungTotal() {
    setState(() {
      total = cart.fold(0, (prev, e) => prev + (e['qty'] * e['price']) as int);
    });
  }

  void hitungKembalian() {
    if (paymentMethod == 'Cash') {
      final bayar = int.tryParse(bayarController.text) ?? 0;
      setState(() {
        selisihBayar = bayar - total;
      });
    } else {
      setState(() => selisihBayar = 0);
    }
  }

  void holdTransaction() {
    if (cart.isEmpty) return;

    setState(() {
      holdTransactions.add({
        'kasir': selectedKasir,
        'payment': paymentMethod,
        'printer': selectedPrinter,
        'cart': List.from(cart),
        'total': total,
        'time': DateTime.now(),
      });
    });

    resetForm();
  }

  void resetForm() {
    setState(() {
      selectedKasir = null;
      paymentMethod = null;
      selectedPrinter = null;
      bayarController.clear();
      cart.clear();
      total = 0;
    });
  }

  void bukaHoldDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Transaksi Ditahan'),
        content: SizedBox(
          width: 300,
          child: holdTransactions.isEmpty
              ? const Text('Tidak ada transaksi ditahan')
              : ListView.builder(
                  itemCount: holdTransactions.length,
                  itemBuilder: (context, index) {
                    final t = holdTransactions[index];
                    return ListTile(
                      title: Text('${t['kasir']} - Rp ${t['total']}'),
                      subtitle: Text(t['time'].toString().substring(11, 16)),
                      onTap: () {
                        setState(() {
                          selectedKasir = t['kasir'];
                          paymentMethod = t['payment'];
                          selectedPrinter = t['printer'];
                          cart = List<Map<String, dynamic>>.from(t['cart']);
                          total = t['total'];
                          holdTransactions.removeAt(index);
                          hitungKembalian();
                        });
                        Navigator.pop(context);
                      },
                    );
                  },
                ),
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    loadMenus();
  }

  Future<void> loadMenus() async {
    try {
      final data = await ApiService.fetchMenus();
      for (var m in data) {
        debugPrint('MENU: ${m.id} | ${m.nama} | ${m.harga}');
      }
      setState(() {
        menus = data;
        loadingMenu = false;
      });
    } catch (e) {
      debugPrint('ERROR MENU: $e'); // 🔥 penting
      loadingMenu = false;
    }
  }

  void pilihMenuDialog() {
    showDialog(
      context: context,
      builder: (_) {
        List<MenuModel> filteredMenus = menus;

        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: const Text('Pilih Menu'),
              content: SizedBox(
                width: 300,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: searchMenuController,
                      decoration: const InputDecoration(
                        hintText: 'Cari menu...',
                        prefixIcon: Icon(Icons.search),
                      ),
                      onChanged: (val) {
                        setStateDialog(() {
                          filteredMenus = menus
                              .where(
                                (m) => m.nama.toLowerCase().contains(
                                  val.toLowerCase(),
                                ),
                              )
                              .toList();
                        });
                      },
                    ),
                    const SizedBox(height: 8),

                    /// 🔥 FIX DI SINI
                    SizedBox(
                      height: 300,
                      child: ListView(
                        children: filteredMenus.map((menu) {
                          return ListTile(
                            title: Text(menu.nama),
                            trailing: Text('Rp ${menu.harga}'),
                            onTap: () {
                              setState(() {
                                final index = cart.indexWhere(
                                  (e) => e['menu_id'] == menu.id,
                                );

                                if (index >= 0) {
                                  cart[index]['qty']++;
                                } else {
                                  cart.add({
                                    'menu_id': menu.id,
                                    'name': menu.nama,
                                    'qty': 1,
                                    'price': menu.harga,
                                    'mitra_id': menu.mitraId,
                                  });
                                }

                                hitungTotal();
                                hitungKembalian();
                              });

                              searchMenuController.clear();
                              Navigator.pop(context);
                            },
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Kasir Angkringan'),
            const SizedBox(width: 12),
            Stack(
              children: [
                GestureDetector(
                  onTap: bukaHoldDialog,
                  child: Stack(
                    children: [
                      const Icon(Icons.pause_circle_outline),
                      if (holdTransactions.isNotEmpty)
                        Positioned(
                          right: 0,
                          child: CircleAvatar(
                            radius: 8,
                            backgroundColor: Colors.red,
                            child: Text(
                              holdTransactions.length.toString(),
                              style: const TextStyle(
                                fontSize: 10,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),

      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            /// ================== MAIN CONTENT ==================
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  /// ============ KIRI ============
                  Expanded(
                    flex: 2,
                    child: Card(
                      elevation: 2,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            DropdownButtonFormField(
                              value: selectedKasir,
                              decoration: const InputDecoration(
                                labelText: 'Pilih Kasir',
                              ),
                              items: ['Caca', 'Randi', 'Hiba', 'Balqis']
                                  .map(
                                    (e) => DropdownMenuItem(
                                      value: e,
                                      child: Text(e),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) =>
                                  setState(() => selectedKasir = v),
                            ),
                            const SizedBox(height: 12),

                            DropdownButtonFormField(
                              value: paymentMethod,
                              decoration: const InputDecoration(
                                labelText: 'Metode Bayar',
                              ),
                              items: ['Cash', 'QRIS']
                                  .map(
                                    (e) => DropdownMenuItem(
                                      value: e,
                                      child: Text(e),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) =>
                                  setState(() => paymentMethod = v),
                            ),

                            if (paymentMethod == 'Cash') ...[
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: bayarController,
                                keyboardType: TextInputType.number,
                                onChanged: (_) => hitungKembalian(),
                                decoration: const InputDecoration(
                                  labelText: 'Nominal Bayar',
                                  prefixText: 'Rp ',
                                ),
                              ),
                            ],

                            const SizedBox(height: 12),

                            DropdownButtonFormField(
                              value: selectedPrinter,
                              decoration: const InputDecoration(
                                labelText: 'Pilih Printer',
                              ),
                              items: ['Printer A', 'Printer B']
                                  .map(
                                    (e) => DropdownMenuItem(
                                      value: e,
                                      child: Text(e),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) =>
                                  setState(() => selectedPrinter = v),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 16),

                  /// ============ KANAN ============
                  Expanded(
                    flex: 3,
                    child: Card(
                      elevation: 2,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Daftar Pesanan',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                TextButton.icon(
                                  onPressed: pilihMenuDialog,
                                  icon: const Icon(Icons.add),
                                  label: const Text('Menu'),
                                ),
                              ],
                            ),
                            const Divider(),
                            Expanded(
                              child: ListView(
                                children: cart.map((e) {
                                  return ListTile(
                                    title: Text(e['name']),
                                    subtitle: Text('Rp ${e['price']}'),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: const Icon(Icons.remove),
                                          onPressed: () {
                                            setState(() {
                                              e['qty']--;
                                              if (e['qty'] <= 0) {
                                                cart.remove(e);
                                              }
                                              hitungTotal();
                                              hitungKembalian();
                                            });
                                          },
                                        ),
                                        Text('${e['qty']}'),
                                        IconButton(
                                          icon: const Icon(Icons.add),
                                          onPressed: () {
                                            setState(() {
                                              e['qty']++;
                                              hitungTotal();
                                              hitungKembalian();
                                            });
                                          },
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            /// ================== BOTTOM BAR ==================
            Row(
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 20,
                    ),
                    child: Column(
                      children: [
                        const Text('TOTAL'),
                        Text(
                          'Rp $total',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                        if (paymentMethod == 'Cash')
                          Text(
                            selisihBayar >= 0
                                ? 'Kembalian: Rp $selisihBayar'
                                : 'Kurang: Rp ${selisihBayar.abs()}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: selisihBayar >= 0
                                  ? Colors.green
                                  : Colors.red,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                const Spacer(),

                SizedBox(
                  width: 140,
                  child: OutlinedButton(
                    onPressed: holdTransaction,
                    child: const Text('HOLD'),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 160,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                    ),
                    onPressed: simpanTransaksi,
                    child: const Text('SIMPAN'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
