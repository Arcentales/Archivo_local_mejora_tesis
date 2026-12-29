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
              _HeaderBanner(
                user: user,
                misBoletas: stats.misBoletas,
                onTapBoletas: user.permissions.consultarBoletas
                    ? () => widget.onNavigateTab('boletas')
                    : null,
              ),
              const SizedBox(height: 20),
              const Text(
                'Resumen del sistema',
                style: TextStyle(
                  color: ConsultaTheme.ink,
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
                childAspectRatio: 1.5,
                children: [
                  _StatCard(
                    label: 'Empleados',
                    value: stats.empleados.toString(),
                    icon: Icons.badge_outlined,
                    color: ConsultaTheme.navy,
                    badgeBg: const Color(0xFFE6ECF5),
                    onTap: user.permissions.empleados
                        ? () => widget.onNavigateTab('empleados')
                        : null,
                  ),
                  _StatCard(
                    label: 'Usuarios activos',
                    value: stats.usuariosActivos.toString(),
                    icon: Icons.people_outline_rounded,
                    color: ConsultaTheme.blue,
                    badgeBg: const Color(0xFFE8F0FE),
                    onTap: user.permissions.usuarios
                        ? () => widget.onNavigateTab('usuarios')
                        : null,
                  ),
                  _StatCard(
                    label: 'Boletas cargadas',
                    value: stats.boletas.toString(),
                    icon: Icons.receipt_long_outlined,
                    color: ConsultaTheme.amber,
                    badgeBg: const Color(0xFFFEF3C7),
                    onTap: user.permissions.consultarBoletas
                        ? () => widget.onNavigateTab('boletas')
                        : null,
                  ),
                  _StatCard(
                    label: 'Áreas',
                    value: stats.areas.toString(),
                    icon: Icons.apartment_rounded,
                    color: ConsultaTheme.teal,
                    badgeBg: const Color(0xFFCCFBF1),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              const Text(
                'Accesos rápidos',
                style: TextStyle(
                  color: ConsultaTheme.ink,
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
                  color: ConsultaTheme.ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: ConsultaTheme.cardBorder),
                ),
                child: data.periodos.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(20),
                        child: Text(
                          'No hay periodos registrados.',
                          style: TextStyle(color: ConsultaTheme.muted),
                        ),
                      )
                    : Column(
                        children: [
                          for (int i = 0; i < data.periodos.length; i++) ...[
                            if (i > 0)
                              const Divider(
                                height: 1,
                                color: ConsultaTheme.cardBorder,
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
  const _HeaderBanner({
    required this.user,
    required this.misBoletas,
    this.onTapBoletas,
  });

  final UserSession user;
  final int misBoletas;
  final VoidCallback? onTapBoletas;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: ConsultaTheme.headerGradient,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x2216325B),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.verified_user_outlined,
              color: Colors.white,
              size: 27,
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
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Rol: ${user.rol} · Mis boletas: $misBoletas',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.88),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          if (onTapBoletas != null)
            InkWell(
              onTap: onTapBoletas,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.download_rounded, color: Colors.white, size: 17),
                    SizedBox(width: 4),
                    Text(
                      'Ver',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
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
    required this.badgeBg,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Color badgeBg;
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
            border: Border.all(color: ConsultaTheme.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: color, size: 19),
                  ),
                  if (onTap != null)
                    const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 13,
                      color: ConsultaTheme.muted,
                    ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      color: ConsultaTheme.ink,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: ConsultaTheme.muted,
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
      avatar: Icon(icon, size: 18, color: ConsultaTheme.blue),
      label: Text(label),
      backgroundColor: Colors.white,
      side: const BorderSide(color: ConsultaTheme.cardBorder),
      labelStyle: const TextStyle(
        color: ConsultaTheme.ink,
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
        backgroundColor: ConsultaTheme.surfaceAlt,
        child: Text(
          periodo.mes.toString().padLeft(2, '0'),
          style: const TextStyle(
            color: ConsultaTheme.navy,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
      ),
      title: Text(
        '${periodo.nombremes} ${periodo.anno}',
        style: const TextStyle(
          color: ConsultaTheme.ink,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        'Estado: ${periodo.estado}',
        style: const TextStyle(color: ConsultaTheme.muted, fontSize: 12.5),
      ),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isClosed ? const Color(0xFFCCFBF1) : const Color(0xFFFEF3C7),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          periodo.estadoProceso,
          style: TextStyle(
            color: isClosed ? ConsultaTheme.teal : ConsultaTheme.amber,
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
                size: 46, color: ConsultaTheme.muted),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: ConsultaTheme.ink),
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
