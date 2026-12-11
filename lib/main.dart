import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'screens/home_screen.dart';
import 'screens/pos_screen.dart';
import 'screens/products_screen.dart';
import 'screens/settings_screen.dart';

void main() => runApp(const CashierApp());

class CashierApp extends StatelessWidget {
  const CashierApp({super.key});

  @override
  Widget build(BuildContext context) {
    Intl.defaultLocale = 'ar';
    const teal = Color(0xFF10B8B0);
    const navy = Color(0xFF10243D);
    return MaterialApp(
      title: 'CASHIER',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: teal, primary: teal, surface: const Color(0xFFF5F7FA)),
        scaffoldBackgroundColor: const Color(0xFFF5F7FA),
        appBarTheme: const AppBarTheme(backgroundColor: navy, foregroundColor: Colors.white, centerTitle: false),
        cardTheme: CardThemeData(elevation: 0, color: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
        fontFamily: 'Arial',
      ),
      home: const Directionality(textDirection: ui.TextDirection.rtl, child: MainShell()),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int selected = 0;
  final pages = const [HomeScreen(), PosScreen(), ProductsScreen(), SettingsScreen()];
  final labels = const ['الرئيسية', 'نقطة البيع', 'المنتجات', 'الإعدادات'];
  final icons = const [Icons.dashboard_rounded, Icons.point_of_sale_rounded, Icons.inventory_2_rounded, Icons.settings_rounded];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Row(children: [const Icon(Icons.shopping_cart_checkout_rounded, color: Color(0xFF10B8B0)), const SizedBox(width: 9), const Text('CASHIER', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.2)), const Spacer(), Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(color: Colors.white12, borderRadius: BorderRadius.circular(20)), child: const Text('متجر تجريبي', style: TextStyle(fontSize: 11))) ])),
    body: SafeArea(child: pages[selected]),
    bottomNavigationBar: NavigationBar(selectedIndex: selected, onDestinationSelected: (v) => setState(() => selected = v), destinations: [for (var i=0;i<labels.length;i++) NavigationDestination(icon: Icon(icons[i]), label: labels[i])]),
  );
}
