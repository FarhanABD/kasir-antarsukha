// mode_page.dart
import 'package:flutter/material.dart';
import 'dashboard_page.dart';
import '../main.dart'; // Import themeNotifier dari main.dart

class ModePage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text("Pilih Mode Aplikasi"),
        actions: [
          IconButton(
            icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
            onPressed: () {
              // Toggle tema
              themeNotifier.value = isDark ? ThemeMode.light : ThemeMode.dark;
            },
          ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton(
              onPressed: () => Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => DashboardPage(initialMode: "POS Barber"),
                ),
              ),
              child: Text("Masuk POS Barber"),
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => DashboardPage(initialMode: "POS Angkringan"),
                ),
              ),
              child: Text("Masuk POS Angkringan"),
            ),
          ],
        ),
      ),
    );
  }
}
