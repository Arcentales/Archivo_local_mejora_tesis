import 'package:flutter/material.dart';

import '../api_service.dart';
import '../models/models.dart';
import '../theme.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({
    super.key,
    required this.api,
    required this.user,
    required this.onNavigateTab,
  });

  final ApiService api;
  final UserSession user;
  final void Function(String tabKey) onNavigateTab;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  late Future<DashboardData> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.api.getDashboard();
  }

  Future<void> _refresh() async {
    final next = widget.api.getDashboard();
    setState(() => _future = next);
    await next;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DashboardData>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError && !snapshot.hasData) {
          return _ErrorView(
            message: snapshot.error.toString(),
            onRetry: _refresh,
          );
        }

        final data = snapshot.data!;
        final stats = data.stats;
        final user = data.user;

        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              _HeaderBanner(user: user, misBoletas: stats.misBoletas),
              const SizedBox(height: 18),
              const Text(
                'Resumen del sistema',
                style: TextStyle(
                  color: MiBoletaTheme.ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.55,
                children: [
                  _StatCard(
                    label: 'Empleados',
                    value: stats.empleados.toString(),
                    icon: Icons.badge_outlined,
                    color: MiBoletaTheme.forest,
                    onTap: user.permissions.empleados
                        ? () => widget.onNavigateTab('empleados')
                        : null,
                  ),
                  _StatCard(
                    label: 'Usuarios activos',
                    value: stats.usuariosActivos.toString(),
                    icon: Icons.people_outline_rounded,
                    color: MiBoletaTheme.green,
                    onTap: user.permissions.usuarios
                        ? () => widget.onNavigateTab('usuarios')
                        : null,
                  ),
                  _StatCard(
                    label: 'Boletas cargadas',
                    value: stats.boletas.toString(),
                    icon: Icons.receipt_long_outlined,
                    color: MiBoletaTheme.ochre,
                    onTap: user.permissions.consultarBoletas
                        ? () => widget.onNavigateTab('boletas')
                        : null,
                  ),
                  _StatCard(
                    label: 'Áreas',
                    value: stats.areas.toString(),
                    icon: Icons.apartment_rounded,
                    color: const Color(0xFF3E6B5C),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              const Text(
                'Accesos rápidos',
                style: TextStyle(
                  color: MiBoletaTheme.ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  if (user.permissions.consultarBoletas)
                    _QuickActionChip(
                      icon: Icons.receipt_long_rounded,
                      label: 'Consultar boletas',
                      onPressed: () => widget.onNavigateTab('boletas'),
                    ),
                  if (user.permissions.empleados)
                    _QuickActionChip(
                      icon: Icons.badge_rounded,
                      label: 'Empleados',
                      onPressed: () => widget.onNavigateTab('empleados'),
                    ),
                  if (user.permissions.usuarios)
                    _QuickActionChip(
                      icon: Icons.manage_accounts_rounded,
                      label: 'Usuarios',
                      onPressed: () => widget.onNavigateTab('usuarios'),
                    ),
                  if (user.permissions.cargarBoletas)
                    _QuickActionChip(
                      icon: Icons.calendar_month_rounded,
                      label: 'Periodos',
                      onPressed: () => widget.onNavigateTab('periodos'),
                    ),
                  _QuickActionChip(
                    icon: Icons.person_outline_rounded,
                    label: 'Mi perfil',
                    onPressed: () => widget.onNavigateTab('perfil'),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              const Text(
                'Últimos periodos',
                style: TextStyle(
                  color: MiBoletaTheme.ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: MiBoletaTheme.cardBorder),
                ),
                child: data.periodos.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(20),
                        child: Text(
                          'No hay periodos registrados.',
                          style: TextStyle(color: MiBoletaTheme.muted),
                        ),
                      )
                    : Column(
                        children: [
                          for (int i = 0; i < data.periodos.length; i++) ...[
                            if (i > 0)
                              const Divider(
                                height: 1,
                                color: MiBoletaTheme.cardBorder,
                              ),
                            _PeriodoRow(periodo: data.periodos[i]),
                          ],
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _HeaderBanner extends StatelessWidget {
  const _HeaderBanner({required this.user, required this.misBoletas});

  final UserSession user;
  final int misBoletas;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: MiBoletaTheme.forest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.verified_user_outlined,
              color: Colors.white,
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'DNI ${user.dni}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Rol: ${user.rol} · Mis boletas: $misBoletas',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: MiBoletaTheme.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(icon, color: color, size: 22),
                  if (onTap != null)
                    const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 13,
                      color: MiBoletaTheme.muted,
                    ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      color: MiBoletaTheme.ink,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: MiBoletaTheme.muted,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActionChip extends StatelessWidget {
  const _QuickActionChip({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: Icon(icon, size: 18, color: MiBoletaTheme.forest),
      label: Text(label),
      backgroundColor: Colors.white,
      side: const BorderSide(color: MiBoletaTheme.cardBorder),
      labelStyle: const TextStyle(
        color: MiBoletaTheme.ink,
        fontWeight: FontWeight.w600,
      ),
      onPressed: onPressed,
    );
  }
}

class _PeriodoRow extends StatelessWidget {
  const _PeriodoRow({required this.periodo});

  final PeriodoItem periodo;

  @override
  Widget build(BuildContext context) {
    final isClosed = periodo.estadoProceso == 'CERRADO';
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: MiBoletaTheme.background,
        child: Text(
          periodo.mes.toString().padLeft(2, '0'),
          style: const TextStyle(
            color: MiBoletaTheme.forest,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
      ),
      title: Text(
        '${periodo.nombremes} ${periodo.anno}',
        style: const TextStyle(
          color: MiBoletaTheme.ink,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        'Estado: ${periodo.estado}',
        style: const TextStyle(color: MiBoletaTheme.muted, fontSize: 12.5),
      ),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isClosed
              ? const Color(0xFFE7F1EB)
              : const Color(0xFFFFF4E0),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          periodo.estadoProceso,
          style: TextStyle(
            color: isClosed ? MiBoletaTheme.forest : const Color(0xFF9A6700),
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded,
                size: 46, color: MiBoletaTheme.muted),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: MiBoletaTheme.ink),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}
