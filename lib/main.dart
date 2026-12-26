import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/subak_provider.dart';
import 'screens/dashboard_screen.dart';
import 'screens/iuran_pelanggaran_screen.dart';
import 'screens/jadwal_screen.dart';
import 'screens/petak_list_screen.dart';
import 'services/subak_repository.dart';
import 'theme/subak_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const GiliranAirSubakApp());
}

class GiliranAirSubakApp extends StatelessWidget {
  const GiliranAirSubakApp({super.key, this.repository});

  final SubakRepository? repository;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<SubakProvider>(
      create: (_) => SubakProvider(repository: repository)..loadAllData(),
      child: MaterialApp(
        title: 'Giliran Air Subak',
        debugShowCheckedModeBanner: false,
        theme: SubakTheme.light(),
        home: const MainShell(),
      ),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  void _pindahTab(int index) {
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> screens = [
      DashboardScreen(onPindahTab: _pindahTab),
      const PetakListScreen(),
      const JadwalScreen(),
      const IuranPelanggaranScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: screens),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: SubakColors.surface,
          border: Border(top: BorderSide(color: SubakColors.border, width: 1)),
        ),
        child: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: _pindahTab,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.water_drop_outlined),
              selectedIcon: Icon(Icons.water_drop_rounded),
              label: 'Beranda',
            ),
            NavigationDestination(
              icon: Icon(Icons.grass_outlined),
              selectedIcon: Icon(Icons.grass_rounded),
              label: 'Petak',
            ),
            NavigationDestination(
              icon: Icon(Icons.schedule_outlined),
              selectedIcon: Icon(Icons.schedule_rounded),
              label: 'Jadwal',
            ),
            NavigationDestination(
              icon: Icon(Icons.payments_outlined),
              selectedIcon: Icon(Icons.payments_rounded),
              label: 'Iuran',
            ),
          ],
        ),
      ),
    );
  }
}
