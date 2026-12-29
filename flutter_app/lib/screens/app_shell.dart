import 'package:flutter/material.dart';

import '../api_service.dart';
import '../main.dart';
import '../models/models.dart';
import '../theme.dart';
import 'boletas_page.dart';
import 'dashboard_page.dart';
import 'gestion_page.dart';
import 'profile_page.dart';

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
  String? _gestionSubTab;

  bool get _hasGestion {
    final p = widget.user.permissions;
    return p.empleados || p.usuarios || p.cargarBoletas;
  }

  List<_NavItem> get _items {
    final p = widget.user.permissions;
    return <_NavItem>[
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
      if (_hasGestion)
        const _NavItem(
          key: 'gestion',
          label: 'Gestión',
          icon: Icons.dashboard_customize_outlined,
          selectedIcon: Icons.dashboard_customize_rounded,
        ),
      const _NavItem(
        key: 'perfil',
        label: 'Perfil',
        icon: Icons.person_outline_rounded,
        selectedIcon: Icons.person_rounded,
      ),
    ];
  }

  void _navigateToTab(String tabKey) {
    final items = _items;
    if (tabKey == 'empleados' || tabKey == 'usuarios' || tabKey == 'periodos') {
      final gestionIndex = items.indexWhere((item) => item.key == 'gestion');
      if (gestionIndex >= 0) {
        setState(() {
          _gestionSubTab = tabKey;
          _selectedIndex = gestionIndex;
        });
      }
      return;
    }

    final index = items.indexWhere((item) => item.key == tabKey);
    if (index >= 0) {
      setState(() => _selectedIndex = index);
    }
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
      case 'gestion':
        return GestionPage(
          api: widget.api,
          user: widget.user,
          initialSubTab: _gestionSubTab,
        );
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
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                gradient: ConsultaTheme.headerGradient,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.manage_search_rounded,
                color: Colors.white,
                size: 19,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    current.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 17.5,
                      color: ConsultaTheme.ink,
                    ),
                  ),
                  const Text(
                    'ConsultaApp',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: ConsultaTheme.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (current.key != 'perfil')
            IconButton(
              tooltip: 'Mi perfil',
              onPressed: () => _navigateToTab('perfil'),
              icon: const Icon(
                Icons.account_circle_outlined,
                color: ConsultaTheme.navy,
              ),
            ),
        ],
      ),
      body: _buildPage(current.key),
      bottomNavigationBar: NavigationBar(
        selectedIndex: safeIndex,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        indicatorColor: ConsultaTheme.surfaceAlt,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: [
          for (final item in items)
            NavigationDestination(
              icon: Icon(item.icon, color: ConsultaTheme.muted),
              selectedIcon: Icon(item.selectedIcon, color: ConsultaTheme.navy),
              label: item.label,
            ),
        ],
      ),
    );
  }
}
