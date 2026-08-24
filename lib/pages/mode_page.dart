// mode_page.dart
import 'package:flutter/material.dart';
import 'dashboard_page.dart';

class ModePage extends StatelessWidget {
  final VoidCallback? onToggleTheme;

  const ModePage({super.key, this.onToggleTheme});

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Pilih Mode Aplikasi"),
        actions: [
          IconButton(
            icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
            onPressed: () {
              if (onToggleTheme != null) {
                onToggleTheme!();
              }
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
                  builder: (_) => DashboardPage(
                    initialMode: "POS Barber",
                    onToggleTheme: onToggleTheme ?? () {},
                  ),
                ),
              ),
              child: const Text("Masuk POS Barber"),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => DashboardPage(
                    initialMode: "POS Angkringan",
                    onToggleTheme: onToggleTheme ?? () {},
                  ),
                ),
              ),
              child: const Text("Masuk POS Angkringan"),
            ),
          ],
        ),
      ),
    );
  }
}
