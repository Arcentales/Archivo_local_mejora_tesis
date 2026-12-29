import 'package:flutter/material.dart';

import '../api_service.dart';
import '../models/models.dart';
import '../theme.dart';
import 'empleados_page.dart';
import 'periodos_page.dart';
import 'usuarios_page.dart';

class GestionSection {
  const GestionSection({
    required this.key,
    required this.label,
    required this.icon,
  });

  final String key;
  final String label;
  final IconData icon;
}

class GestionPage extends StatefulWidget {
  const GestionPage({
    super.key,
    required this.api,
    required this.user,
    this.initialSubTab,
  });

  final ApiService api;
  final UserSession user;
  final String? initialSubTab;

  @override
  State<GestionPage> createState() => _GestionPageState();
}

class _GestionPageState extends State<GestionPage> {
  late String _activeKey;

  List<GestionSection> get _sections {
    final p = widget.user.permissions;
    return [
      if (p.empleados)
        const GestionSection(
          key: 'empleados',
          label: 'Empleados',
          icon: Icons.badge_outlined,
        ),
      if (p.usuarios)
        const GestionSection(
          key: 'usuarios',
          label: 'Usuarios',
          icon: Icons.manage_accounts_outlined,
        ),
      if (p.cargarBoletas)
        const GestionSection(
          key: 'periodos',
          label: 'Periodos',
          icon: Icons.calendar_month_outlined,
        ),
    ];
  }

  @override
  void initState() {
    super.initState();
    _activeKey = _resolveInitialKey();
  }

  @override
  void didUpdateWidget(covariant GestionPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialSubTab != null &&
        widget.initialSubTab != oldWidget.initialSubTab &&
        _sections.any((s) => s.key == widget.initialSubTab)) {
      _activeKey = widget.initialSubTab!;
    }
  }

  String _resolveInitialKey() {
    final sections = _sections;
    if (widget.initialSubTab != null &&
        sections.any((s) => s.key == widget.initialSubTab)) {
      return widget.initialSubTab!;
    }
    return sections.isNotEmpty ? sections.first.key : 'empleados';
  }

  Widget _buildActiveView(String key) {
    switch (key) {
      case 'empleados':
        return EmpleadosPage(api: widget.api);
      case 'usuarios':
        return UsuariosPage(api: widget.api);
      case 'periodos':
        return PeriodosPage(api: widget.api);
      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    final sections = _sections;
    if (sections.isEmpty) {
      return const Center(
        child: Text(
          'No tienes permisos de administración habilitados.',
          style: TextStyle(color: ConsultaTheme.muted),
        ),
      );
    }
    final active = sections.any((s) => s.key == _activeKey)
        ? _activeKey
        : sections.first.key;

    return Column(
      children: [
        if (sections.length > 1)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: ConsultaTheme.cardBorder),
              ),
            ),
            child: SegmentedButton<String>(
              segments: [
                for (final s in sections)
                  ButtonSegment<String>(
                    value: s.key,
                    label: Text(s.label),
                    icon: Icon(s.icon, size: 17),
                  ),
              ],
              selected: {active},
              style: ButtonStyle(
                backgroundColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) {
                    return ConsultaTheme.surfaceAlt;
                  }
                  return Colors.white;
                }),
                foregroundColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) {
                    return ConsultaTheme.navy;
                  }
                  return ConsultaTheme.muted;
                }),
              ),
              onSelectionChanged: (selection) {
                setState(() => _activeKey = selection.first);
              },
            ),
          ),
        Expanded(child: _buildActiveView(active)),
      ],
    );
  }
}
