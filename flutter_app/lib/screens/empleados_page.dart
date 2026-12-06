import 'package:flutter/material.dart';

import '../api_service.dart';
import '../models/models.dart';
import '../theme.dart';

class EmpleadosPage extends StatefulWidget {
  const EmpleadosPage({super.key, required this.api});

  final ApiService api;

  @override
  State<EmpleadosPage> createState() => _EmpleadosPageState();
}

class _EmpleadosPageState extends State<EmpleadosPage> {
  final _searchController = TextEditingController();
  bool _loading = true;
  String? _error;
  List<EmpleadoItem> _empleados = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await widget.api.getEmpleados(query: _searchController.text);
      if (!mounted) return;
      setState(() {
        _empleados = list;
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

  Future<void> _openForm([EmpleadoItem? empleado]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => EmpleadoFormPage(api: widget.api, empleado: empleado),
      ),
    );
    if (saved == true) _load();
  }

  Future<void> _delete(EmpleadoItem emp) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar empleado'),
        content: Text('¿Eliminar a ${emp.nombreCompleto} (DNI ${emp.dni})?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: MiBoletaTheme.danger),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.api.deleteEmpleado(emp.id);
      if (!mounted) return;
      showAppMessage(context, 'Empleado eliminado.');
      _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      showAppMessage(context, e.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        backgroundColor: MiBoletaTheme.forest,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Nuevo'),
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: const InputDecoration(
                      hintText: 'Buscar por nombre o DNI',
                      isDense: true,
                      prefixIcon: Icon(Icons.search_rounded),
                    ),
                    onSubmitted: (_) => _load(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _load,
                  style: IconButton.styleFrom(
                    backgroundColor: MiBoletaTheme.green,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.search_rounded),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: MiBoletaTheme.cardBorder),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: _buildList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildList() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 10),
              FilledButton(onPressed: _load, child: const Text('Reintentar')),
            ],
          ),
        ),
      );
    }
    if (_empleados.isEmpty) {
      return const Center(
        child: Text(
          'No se encontraron empleados.',
          style: TextStyle(color: MiBoletaTheme.muted),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
      itemCount: _empleados.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final emp = _empleados[index];
        final isActive = emp.estatus == 'ACTIVO';
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: MiBoletaTheme.cardBorder),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            title: Text(
              emp.nombreCompleto,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: MiBoletaTheme.ink,
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text(
                  'DNI: ${emp.dni}${emp.cargo.isNotEmpty ? ' · ${emp.cargo}' : ''}',
                  style: const TextStyle(color: MiBoletaTheme.muted, fontSize: 12.5),
                ),
                if (emp.email.isNotEmpty)
                  Text(
                    emp.email,
                    style: const TextStyle(color: MiBoletaTheme.muted, fontSize: 12),
                  ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: isActive
                        ? const Color(0xFFE7F1EB)
                        : const Color(0xFFFBE9E7),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    emp.estatus,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: isActive ? MiBoletaTheme.forest : MiBoletaTheme.danger,
                    ),
                  ),
                ),
              ],
            ),
            trailing: PopupMenuButton<String>(
              onSelected: (action) {
                if (action == 'edit') _openForm(emp);
                if (action == 'delete') _delete(emp);
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Editar')),
                PopupMenuItem(value: 'delete', child: Text('Eliminar')),
              ],
            ),
            onTap: () => _openForm(emp),
          ),
        );
      },
    );
  }
}

class EmpleadoFormPage extends StatefulWidget {
  const EmpleadoFormPage({
    super.key,
    required this.api,
    this.empleado,
  });

  final ApiService api;
  final EmpleadoItem? empleado;

  @override
  State<EmpleadoFormPage> createState() => _EmpleadoFormPageState();
}

class _EmpleadoFormPageState extends State<EmpleadoFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nombre;
  late final TextEditingController _apepat;
  late final TextEditingController _apemat;
  late final TextEditingController _dni;
  late final TextEditingController _movil;
  late final TextEditingController _email;
  late final TextEditingController _direccion;
  late final TextEditingController _cargo;
  late final TextEditingController _modalidad;
  late final TextEditingController _regimen;
  late final TextEditingController _nacimiento;
  late String _estatus;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.empleado;
    _nombre = TextEditingController(text: e?.nombre ?? '');
    _apepat = TextEditingController(text: e?.apepat ?? '');
    _apemat = TextEditingController(text: e?.apemat ?? '');
    _dni = TextEditingController(text: e?.dni ?? '');
    _movil = TextEditingController(text: e?.movil ?? '');
    _email = TextEditingController(text: e?.email ?? '');
    _direccion = TextEditingController(text: e?.direccion ?? '');
    _cargo = TextEditingController(text: e?.cargo ?? '');
    _modalidad = TextEditingController(text: e?.modalidad ?? '');
    _regimen = TextEditingController(text: e?.regimen ?? '');
    _nacimiento = TextEditingController(
      text: (e?.fechanacimiento ?? '').startsWith('0000')
          ? ''
          : (e?.fechanacimiento ?? ''),
    );
    _estatus = e?.estatus ?? 'ACTIVO';
  }

  @override
  void dispose() {
    for (final c in [
      _nombre,
      _apepat,
      _apemat,
      _dni,
      _movil,
      _email,
      _direccion,
      _cargo,
      _modalidad,
      _regimen,
      _nacimiento,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await widget.api.saveEmpleado(
        id: widget.empleado?.id,
        nombre: _nombre.text.trim(),
        apepat: _apepat.text.trim(),
        apemat: _apemat.text.trim(),
        dni: _dni.text.trim(),
        movil: _movil.text.trim(),
        email: _email.text.trim(),
        estatus: _estatus,
        direccion: _direccion.text.trim(),
        cargo: _cargo.text.trim(),
        modalidad: _modalidad.text.trim(),
        regimen: _regimen.text.trim(),
        fechanacimiento: _nacimiento.text.trim(),
      );
      if (!mounted) return;
      showAppMessage(
        context,
        widget.empleado == null ? 'Empleado creado.' : 'Empleado actualizado.',
      );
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
    final isEdit = widget.empleado != null;
    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Editar empleado' : 'Nuevo empleado')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _field(_nombre, 'Nombres', required: true),
            _field(_apepat, 'Apellido paterno', required: true),
            _field(_apemat, 'Apellido materno'),
            _field(
              _dni,
              'DNI',
              required: true,
              keyboardType: TextInputType.number,
            ),
            _field(_movil, 'Móvil', keyboardType: TextInputType.phone),
            _field(_email, 'Correo electrónico',
                keyboardType: TextInputType.emailAddress),
            _field(_direccion, 'Dirección'),
            _field(_cargo, 'Cargo'),
            _field(_modalidad, 'Modalidad'),
            _field(_regimen, 'Régimen'),
            _field(_nacimiento, 'Fecha nacimiento (AAAA-MM-DD)'),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              initialValue: _estatus,
              decoration: const InputDecoration(labelText: 'Estado'),
              items: const [
                DropdownMenuItem(value: 'ACTIVO', child: Text('ACTIVO')),
                DropdownMenuItem(value: 'INACTIVO', child: Text('INACTIVO')),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _estatus = v);
              },
            ),
            const SizedBox(height: 22),
            SizedBox(
              height: 52,
              child: FilledButton(
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(
                  backgroundColor: MiBoletaTheme.green,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _saving
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(isEdit ? 'Guardar cambios' : 'Crear empleado'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool required = false,
    TextInputType? keyboardType,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(labelText: label),
        validator: required
            ? (v) => (v == null || v.trim().isEmpty)
                ? 'Campo obligatorio.'
                : null
            : null,
      ),
    );
  }
}
