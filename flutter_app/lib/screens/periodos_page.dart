import 'package:flutter/material.dart';

import '../api_service.dart';
import '../models/models.dart';
import '../theme.dart';

class PeriodosPage extends StatefulWidget {
  const PeriodosPage({super.key, required this.api});

  final ApiService api;

  @override
  State<PeriodosPage> createState() => _PeriodosPageState();
}

class _PeriodosPageState extends State<PeriodosPage> {
  bool _loading = true;
  String? _error;
  List<PeriodoItem> _periodos = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await widget.api.getPeriodos();
      if (!mounted) return;
      setState(() {
        _periodos = list;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _createPeriodo() async {
    final created = await showDialog<bool>(
      context: context,
      builder: (_) => _CreatePeriodoDialog(api: widget.api),
    );
    if (created == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createPeriodo,
        backgroundColor: MiBoletaTheme.forest,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Nuevo periodo'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return ListView(
        children: [
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Text(_error!, textAlign: TextAlign.center),
                const SizedBox(height: 10),
                FilledButton(onPressed: _load, child: const Text('Reintentar')),
              ],
            ),
          ),
        ],
      );
    }
    if (_periodos.isEmpty) {
      return ListView(
        children: const [
          Padding(
            padding: EdgeInsets.all(32),
            child: Center(
              child: Text(
                'No hay periodos registrados.',
                style: TextStyle(color: MiBoletaTheme.muted),
              ),
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
      itemCount: _periodos.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final p = _periodos[index];
        final isClosed = p.estadoProceso == 'CERRADO';
        return Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: MiBoletaTheme.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${p.nombremes} ${p.anno}',
                      style: const TextStyle(
                        color: MiBoletaTheme.ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isClosed
                          ? const Color(0xFFE7F1EB)
                          : const Color(0xFFFFF4E0),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      p.estadoProceso,
                      style: TextStyle(
                        color: isClosed
                            ? MiBoletaTheme.forest
                            : const Color(0xFF9A6700),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Carpeta: ${p.ruta}',
                style:
                    const TextStyle(color: MiBoletaTheme.muted, fontSize: 12.5),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _MetaPill(
                    icon: Icons.receipt_long_outlined,
                    label: '${p.boletasCount} boletas',
                  ),
                  const SizedBox(width: 8),
                  _MetaPill(
                    icon: Icons.attach_file_rounded,
                    label: '${p.anexosCount} anexos',
                  ),
                  const Spacer(),
                  Text(
                    p.estado,
                    style: const TextStyle(
                      color: MiBoletaTheme.green,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: MiBoletaTheme.background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: MiBoletaTheme.forest),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: MiBoletaTheme.ink,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _CreatePeriodoDialog extends StatefulWidget {
  const _CreatePeriodoDialog({required this.api});

  final ApiService api;

  @override
  State<_CreatePeriodoDialog> createState() => _CreatePeriodoDialogState();
}

class _CreatePeriodoDialogState extends State<_CreatePeriodoDialog> {
  static const _monthNames = [
    'ENERO',
    'FEBRERO',
    'MARZO',
    'ABRIL',
    'MAYO',
    'JUNIO',
    'JULIO',
    'AGOSTO',
    'SETIEMBRE',
    'OCTUBRE',
    'NOVIEMBRE',
    'DICIEMBRE',
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _annoController;
  late final TextEditingController _nombreController;
  int _mes = DateTime.now().month;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _annoController =
        TextEditingController(text: DateTime.now().year.toString());
    _nombreController = TextEditingController(text: _monthNames[_mes - 1]);
  }

  @override
  void dispose() {
    _annoController.dispose();
    _nombreController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await widget.api.createPeriodo(
        anno: int.parse(_annoController.text.trim()),
        mes: _mes,
        nombremes: _nombreController.text.trim().toUpperCase(),
      );
      if (!mounted) return;
      showAppMessage(context, 'Periodo creado.');
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      showAppMessage(context, e.message, isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nuevo periodo'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _annoController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Año'),
              validator: (v) {
                final y = int.tryParse(v?.trim() ?? '');
                if (y == null || y < 2000 || y > 2100) {
                  return 'Año inválido.';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: _mes,
              decoration: const InputDecoration(labelText: 'Mes'),
              items: [
                for (int m = 1; m <= 12; m++)
                  DropdownMenuItem(
                    value: m,
                    child: Text('$m · ${_monthNames[m - 1]}'),
                  ),
              ],
              onChanged: (value) {
                if (value == null) return;
                setState(() {
                  _mes = value;
                  _nombreController.text = _monthNames[value - 1];
                });
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _nombreController,
              decoration: const InputDecoration(labelText: 'Nombre del mes'),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Ingresa el nombre del mes.'
                  : null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          style: FilledButton.styleFrom(backgroundColor: MiBoletaTheme.green),
          child: const Text('Crear'),
        ),
      ],
    );
  }
}
