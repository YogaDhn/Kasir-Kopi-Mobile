import 'package:material_ui/material_ui.dart';
import 'package:uas_pmobile/models/menu_item.dart';
import 'package:uas_pmobile/pages/order_page.dart';
import 'package:uas_pmobile/services/menu_storage_service.dart';
import 'package:uas_pmobile/theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const KasirWarungKopiApp());
}

class KasirWarungKopiApp extends StatefulWidget {
  const KasirWarungKopiApp({super.key});

  @override
  State<KasirWarungKopiApp> createState() => _KasirWarungKopiAppState();
}

class _KasirWarungKopiAppState extends State<KasirWarungKopiApp> {
  List<MenuItem> _menuList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMenu();
  }

  Future<void> _loadMenu() async {
    final List<MenuItem> loaded = await MenuStorageService.loadMenuItems();
    if (!mounted) return;
    setState(() {
      _menuList = loaded;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kasir Warung Kopi',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.theme,
      home: _isLoading
          ? const Scaffold(
              body: Center(
                child: CircularProgressIndicator(
                  color: AppColors.borderDark,
                  strokeWidth: 3,
                ),
              ),
            )
          : OrderPage(
              menuList: _menuList,
              onMenuUpdated: (updated) {
                setState(() {
                  _menuList = List<MenuItem>.from(updated);
                });
              },
            ),
    );
  }
}