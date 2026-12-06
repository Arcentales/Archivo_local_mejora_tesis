import 'package:flutter/material.dart';

import '../api_service.dart';
import '../main.dart';
import '../models/models.dart';
import '../theme.dart';
import 'boletas_page.dart';
import 'dashboard_page.dart';
import 'empleados_page.dart';
import 'periodos_page.dart';
import 'profile_page.dart';
import 'usuarios_page.dart';

class _NavItem {
  const _NavItem({
    required this.key,
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String key;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.api,
    required this.user,
  });

  final ApiService api;
  final UserSession user;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;

  List<_NavItem> get _items {
    final p = widget.user.permissions;
    final items = <_NavItem>[
      const _NavItem(
        key: 'inicio',
        label: 'Inicio',
        icon: Icons.home_outlined,
        selectedIcon: Icons.home_rounded,
      ),
      if (p.consultarBoletas)
        const _NavItem(
          key: 'boletas',
          label: 'Boletas',
          icon: Icons.receipt_long_outlined,
          selectedIcon: Icons.receipt_long_rounded,
        ),
      if (p.empleados)
        const _NavItem(
          key: 'empleados',
          label: 'Empleados',
          icon: Icons.badge_outlined,
          selectedIcon: Icons.badge_rounded,
        ),
      if (p.usuarios)
        const _NavItem(
          key: 'usuarios',
          label: 'Usuarios',
          icon: Icons.manage_accounts_outlined,
          selectedIcon: Icons.manage_accounts_rounded,
        ),
      if (p.cargarBoletas)
        const _NavItem(
          key: 'periodos',
          label: 'Periodos',
          icon: Icons.calendar_month_outlined,
          selectedIcon: Icons.calendar_month_rounded,
        ),
    ];

    if (items.length < 5) {
      items.add(
        const _NavItem(
          key: 'perfil',
          label: 'Perfil',
          icon: Icons.person_outline_rounded,
          selectedIcon: Icons.person_rounded,
        ),
      );
    }
    return items;
  }

  void _navigateToTab(String tabKey) {
    final items = _items;
    final index = items.indexWhere((item) => item.key == tabKey);
    if (index >= 0) {
      setState(() => _selectedIndex = index);
      return;
    }
    if (tabKey == 'perfil') {
      _openProfileScreen();
    }
  }

  void _openProfileScreen() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Mi perfil')),
          body: ProfilePage(
            api: widget.api,
            user: widget.user,
            onLogout: _handleLogout,
          ),
        ),
      ),
    );
  }

  void _handleLogout() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => LoginPage(api: widget.api)),
      (_) => false,
    );
  }

  Widget _buildPage(String key) {
    switch (key) {
      case 'inicio':
        return DashboardPage(
          api: widget.api,
          user: widget.user,
          onNavigateTab: _navigateToTab,
        );
      case 'boletas':
        return BoletasPage(api: widget.api, user: widget.user);
      case 'empleados':
        return EmpleadosPage(api: widget.api);
      case 'usuarios':
        return UsuariosPage(api: widget.api);
      case 'periodos':
        return PeriodosPage(api: widget.api);
      case 'perfil':
        return ProfilePage(
          api: widget.api,
          user: widget.user,
          onLogout: _handleLogout,
        );
      default:
        return DashboardPage(
          api: widget.api,
          user: widget.user,
          onNavigateTab: _navigateToTab,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    final safeIndex = _selectedIndex.clamp(0, items.length - 1);
    final current = items[safeIndex];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: MiBoletaTheme.forest,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.receipt_long_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              current.label,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 19,
              ),
            ),
          ],
        ),
        actions: [
          if (current.key != 'perfil')
            IconButton(
              tooltip: 'Mi perfil',
              onPressed: _openProfileScreen,
              icon: const Icon(Icons.account_circle_outlined),
            ),
        ],
      ),
      body: _buildPage(current.key),
      bottomNavigationBar: NavigationBar(
        selectedIndex: safeIndex,
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFE1EDE5),
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: [
          for (final item in items)
            NavigationDestination(
              icon: Icon(item.icon),
              selectedIcon: Icon(item.selectedIcon, color: MiBoletaTheme.forest),
              label: item.label,
            ),
        ],
      ),
    );
  }
}
