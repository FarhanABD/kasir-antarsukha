import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import '../models/menu_model.dart';

class MenuPage extends StatefulWidget {
  const MenuPage({super.key});

  @override
  State<MenuPage> createState() => _MenuPageState();
}

class _MenuPageState extends State<MenuPage> {
  List<MenuModel> menus = [];
  bool loading = true;

  String rupiah(dynamic number) {
    final value = double.tryParse(number.toString()) ?? 0;
    return NumberFormat.currency(
      locale: 'id',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(value);
  }

  @override
  void initState() {
    super.initState();
    loadData();
  }

  loadData() async {
    final data = await ApiService.fetchMenus();

    if (mounted) {
      setState(() {
        menus = data;
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView.builder(
      itemCount: menus.length,
      itemBuilder: (context, index) {
        final menu = menus[index];

        return ListTile(
          title: Text(menu.nama),
          subtitle: Text(rupiah(menu.harga)),
          trailing: null,
          onTap: () {},
        );
      },
    );
  }
}
