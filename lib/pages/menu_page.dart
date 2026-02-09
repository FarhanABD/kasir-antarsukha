import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/menu_model.dart';

class MenuPage extends StatefulWidget {
  @override
  State<MenuPage> createState() => _MenuPageState();
}

class _MenuPageState extends State<MenuPage> {
  List<MenuModel> menus = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  loadData() async {
    final data = await ApiService.fetchMenus();

    menus = data.map((e) => MenuModel.fromJson(e)).toList();

    setState(() {
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return Center(child: CircularProgressIndicator());
    }

    return ListView.builder(
      itemCount: menus.length,
      itemBuilder: (context, index) {
        final menu = menus[index];

        return ListTile(
          title: Text(menu.nama),
          subtitle: Text("Rp ${menu.harga}"),
          trailing: null,

          onTap: () {
            print(menu.nama);
          },
        );
      },
    );
  }
}
