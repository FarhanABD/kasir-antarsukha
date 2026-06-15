import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'receipt_preview_barber.dart';
import '../models/barber_model.dart';
import '../models/service_model.dart';
import '../services/printer_service.dart';

class KasirBarberPage extends StatefulWidget {
  const KasirBarberPage({super.key});

  @override
  State<KasirBarberPage> createState() => _KasirBarberPageState();
}

class _KasirBarberPageState extends State<KasirBarberPage> {
  final TextEditingController customerController = TextEditingController();
  final TextEditingController diskonController = TextEditingController();
  final TextEditingController bayarController = TextEditingController();
  String getSelectedBarberName() {
    final barber = barbers.firstWhere(
      (b) => b.id == selectedBarberId,
      orElse: () => BarberModel(id: 0, name: '-'),
    );
    return barber.name;
  }

  List<BarberModel> barbers = [];
  List<ServiceModel> services = [];

  int? selectedBarberId;
  String? selectedKasir;
  String? paymentMethod;

  List<Map<String, dynamic>> selectedServices = [];
  int total = 0;
  int selisihBayar = 0;

  List<Map<String, dynamic>> holdTransactions = [];

  @override
  void initState() {
    super.initState();
    fetchBarberAndServices();

    // Listener untuk update kembalian otomatis saat input bayar
    bayarController.addListener(() {
      hitungKembalian();
    });
  }

  Future<void> fetchBarberAndServices() async {
    try {
      final fetchedBarbers = await ApiService.fetchBarbers();
      final fetchedServices = await ApiService.fetchServices();
      setState(() {
        barbers = fetchedBarbers;
        services = fetchedServices;
      });
    } catch (e) {
      print("Error fetching barber/services: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Gagal load data barber/layanan")),
      );
    }
  }

  void hitungTotal() {
    int sum = selectedServices.fold(0, (prev, e) {
      final price = e['price'] is int
          ? e['price'] as int
          : (e['price'] as num).toInt();
      final qty = e['qty'] is int ? e['qty'] as int : (e['qty'] as num).toInt();
      return prev + price * qty;
    });

    int diskon = int.tryParse(diskonController.text) ?? 0;
    int potongan = (sum * diskon / 100).round();
    setState(() {
      total = sum - potongan;
    });
    hitungKembalian();
  }

  void hitungKembalian() {
    if (paymentMethod == 'Cash') {
      final bayar = int.tryParse(bayarController.text.replaceAll(',', '')) ?? 0;
      setState(() {
        selisihBayar = bayar - total;
      });
    } else {
      setState(() => selisihBayar = 0);
    }
  }

  void resetForm() {
    setState(() {
      customerController.clear();
      diskonController.clear();
      bayarController.clear();
      selectedBarberId = null;
      paymentMethod = null;
      selectedKasir = null;
      selectedServices.clear();
      total = 0;
      selisihBayar = 0;
    });
  }

  void holdTransaction() {
    if (selectedServices.isEmpty) return;

    setState(() {
      holdTransactions.add({
        'kasir': selectedKasir,
        'payment': paymentMethod,
        'barber': selectedBarberId,
        'customer': customerController.text,
        'diskon': diskonController.text,
        'services': List.from(selectedServices),
        'total': total,
        'time': DateTime.now(),
      });
    });

    resetForm();
  }

  Future<void> simpanTransaksi() async {
    if (selectedServices.isEmpty ||
        selectedKasir == null ||
        paymentMethod == null ||
        selectedBarberId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Lengkapi transaksi terlebih dahulu")),
      );
      return;
    }

    final bayarFix = paymentMethod == 'Cash'
        ? int.tryParse(bayarController.text) ?? 0
        : total;

    if (paymentMethod == 'Cash' && bayarFix < total) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Uang bayar kurang")));
      return;
    }

    /// ================= PAYLOAD KE API =================
    final payload = {
      "customer_name": customerController.text,
      "barber_id": selectedBarberId,
      "diskon": int.tryParse(diskonController.text) ?? 0,
      "total": total,
      "metode_pembayaran": paymentMethod,
      "nama_kasir": selectedKasir,
      "items": selectedServices
          .map((e) => {"service_id": e['service_id'], "price": e['price']})
          .toList(),
    };
    final success = await ApiService.saveBarberTransaction(payload);

    if (!mounted || !success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Gagal menyimpan transaksi")),
      );
      return;
    }

    /// ================= DATA CETAK =================
    final servicesForPrint = selectedServices.map((e) {
      return {"name": e['name'], "price": e['price']};
    }).toList();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReceiptPreviewBarber(
          shopName: "ANTARSUKHA BARBER",
          cashier: selectedKasir!,
          barber: getSelectedBarberName(),
          services: servicesForPrint,
          total: total,
          bayar: bayarFix,
          onPrint: () async {
            await PrinterService.printBarber(
              shopName: "ANTARSUKHA BARBER",
              cashier: selectedKasir!,
              barber: getSelectedBarberName(),
              services: servicesForPrint,
              total: total,
              bayar: bayarFix,
            );

            resetForm(); // 🔥 reset SETELAH cetak
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kasir Barber'), centerTitle: true),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  /// KIRI: Form data pelanggan
                  Expanded(
                    flex: 2,
                    child: Card(
                      elevation: 2,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextField(
                              controller: customerController,
                              decoration: const InputDecoration(
                                labelText: 'Nama Pelanggan',
                              ),
                            ),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<int>(
                              value: selectedBarberId,
                              decoration: const InputDecoration(
                                labelText: 'Pilih Barber',
                              ),
                              items: barbers
                                  .map(
                                    (b) => DropdownMenuItem(
                                      value: b.id,
                                      child: Text(b.name),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) =>
                                  setState(() => selectedBarberId = v),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: diskonController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Diskon (%)',
                              ),
                              onChanged: (_) => hitungTotal(),
                            ),
                            const SizedBox(height: 12),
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
                              TextField(
                                controller: bayarController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Nominal Bayar',
                                  prefixText: 'Rp ',
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 16),

                  /// KANAN: Daftar layanan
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
                                  'Daftar Layanan',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                DropdownButton<ServiceModel>(
                                  hint: const Text('Tambah Layanan'),
                                  items: services
                                      .map(
                                        (s) => DropdownMenuItem(
                                          value: s,
                                          child: Text(
                                            '${s.name} - Rp ${s.price}',
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (s) {
                                    if (s != null) {
                                      setState(() {
                                        selectedServices.add({
                                          'service_id': s.id,
                                          'name': s.name,
                                          'price': s.price,
                                          'qty': 1,
                                        });
                                        hitungTotal();
                                      });
                                    }
                                  },
                                ),
                              ],
                            ),
                            const Divider(),
                            Expanded(
                              child: ListView(
                                children: selectedServices.map((e) {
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
                                              if (e['qty'] <= 0)
                                                selectedServices.remove(e);
                                              hitungTotal();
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

            const SizedBox(height: 12),

            /// BOTTOM BAR
            Row(
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 20,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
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
                    onPressed: simpanTransaksi,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                    ),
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
