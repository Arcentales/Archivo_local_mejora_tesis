import 'package:flutter/material.dart';

import '../api_service.dart';
import '../models/models.dart';
import '../theme.dart';

class UsuariosPage extends StatefulWidget {
  const UsuariosPage({super.key, required this.api});

  final ApiService api;

  @override
  State<UsuariosPage> createState() => _UsuariosPageState();
}

class _UsuariosPageState extends State<UsuariosPage> {
  final _searchController = TextEditingController();
  bool _loading = true;
  String? _error;
  List<UsuarioItem> _usuarios = const [];
  List<AreaItem> _areas = const [];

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
      final result = await widget.api.getUsuarios(query: _searchController.text);
      if (!mounted) return;
      setState(() {
        _usuarios = result.usuarios;
        _areas = result.areas;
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

  Future<void> _openForm([UsuarioItem? usuario]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => UsuarioFormPage(
          api: widget.api,
          areas: _areas,
          usuario: usuario,
        ),
      ),
    );
    if (saved == true) _load();
  }

  Future<void> _delete(UsuarioItem user) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar usuario'),
        content: Text('¿Eliminar al usuario ${user.dni}?'),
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
      await widget.api.deleteUsuario(user.id);
      if (!mounted) return;
      showAppMessage(context, 'Usuario eliminado.');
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
        icon: const Icon(Icons.person_add_rounded),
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
                      hintText: 'Buscar por DNI o nombre',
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
    if (_usuarios.isEmpty) {
      return const Center(
        child: Text(
          'No se encontraron usuarios.',
          style: TextStyle(color: MiBoletaTheme.muted),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
      itemCount: _usuarios.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final u = _usuarios[index];
        final isActive = u.estatus == 'ACTIVO';
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: MiBoletaTheme.cardBorder),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            title: Text(
              u.empleadoNombre.isNotEmpty ? u.empleadoNombre : 'DNI ${u.dni}',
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
                  'Usuario: ${u.dni} · Rol: ${u.rol}',
                  style: const TextStyle(color: MiBoletaTheme.muted, fontSize: 12.5),
                ),
                if (u.areaNombre.isNotEmpty)
                  Text(
                    u.areaNombre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
                    u.estatus,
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
                if (action == 'edit') _openForm(u);
                if (action == 'delete') _delete(u);
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Editar')),
                PopupMenuItem(value: 'delete', child: Text('Eliminar')),
              ],
            ),
            onTap: () => _openForm(u),
          ),
        );
      },
    );
  }
}

class UsuarioFormPage extends StatefulWidget {
  const UsuarioFormPage({
    super.key,
    required this.api,
    required this.areas,
    this.usuario,
  });

  final ApiService api;
  final List<AreaItem> areas;
  final UsuarioItem? usuario;

  @override
  State<UsuarioFormPage> createState() => _UsuarioFormPageState();
}

class _UsuarioFormPageState extends State<UsuarioFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _dni;
  late final TextEditingController _password;
  late final TextEditingController _empleadoId;
  int? _areaId;
  late String _rol;
  late String _estatus;
  late bool _mEmpleado;
  late bool _mUsuario;
  late bool _mCargar;
  late bool _mConsultar;
  late bool _mVisualizar;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final u = widget.usuario;
    _dni = TextEditingController(text: u?.dni ?? '');
    _password = TextEditingController();
    _empleadoId = TextEditingController(
      text: u?.empleadoId != null ? u!.empleadoId.toString() : '',
    );
    _areaId = widget.areas.any((a) => a.id == u?.areaId) ? u?.areaId : null;
    _rol = u?.rol ?? 'Usuario';
    _estatus = u?.estatus ?? 'ACTIVO';
    _mEmpleado = u?.permissions.empleados ?? false;
    _mUsuario = u?.permissions.usuarios ?? false;
    _mCargar = u?.permissions.cargarBoletas ?? false;
    _mConsultar = u?.permissions.consultarBoletas ?? true;
    _mVisualizar = u?.permissions.verBoletas ?? true;
  }

  @override
  void dispose() {
    _dni.dispose();
    _password.dispose();
    _empleadoId.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await widget.api.saveUsuario(
        id: widget.usuario?.id,
        dni: _dni.text.trim(),
        password: _password.text,
        empleadoId: int.tryParse(_empleadoId.text.trim()),
        areaId: _areaId,
        rol: _rol,
        estatus: _estatus,
        permissions: UserPermissions(
          empleados: _mEmpleado,
          usuarios: _mUsuario,
          cargarBoletas: _mCargar,
          consultarBoletas: _mConsultar,
          verBoletas: _mVisualizar,
        ),
      );
      if (!mounted) return;
      showAppMessage(
        context,
        widget.usuario == null ? 'Usuario creado.' : 'Usuario actualizado.',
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
    final isEdit = widget.usuario != null;
    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Editar usuario' : 'Nuevo usuario')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _dni,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Usuario (DNI)'),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Ingresa el DNI.'
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _password,
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'Contraseña',
                hintText: isEdit ? '(sin cambios)' : 'Por defecto: 123456',
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _empleadoId,
              keyboardType: TextInputType.number,
              decoration:
                  const InputDecoration(labelText: 'ID de empleado (opcional)'),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<int?>(
              initialValue: _areaId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Área'),
              items: [
                const DropdownMenuItem<int?>(value: null, child: Text('—')),
                for (final a in widget.areas)
                  DropdownMenuItem<int?>(
                    value: a.id,
                    child: Text(a.nombre, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (v) => setState(() => _areaId = v),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _rol,
              decoration: const InputDecoration(labelText: 'Rol'),
              items: const [
                DropdownMenuItem(value: 'Usuario', child: Text('Usuario')),
                DropdownMenuItem(value: 'Jefe', child: Text('Jefe')),
                DropdownMenuItem(
                    value: 'Administrador', child: Text('Administrador')),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _rol = v);
              },
            ),
            const SizedBox(height: 14),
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
            const SizedBox(height: 18),
            const Text(
              'Permisos de menú',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: MiBoletaTheme.ink,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: MiBoletaTheme.cardBorder),
              ),
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Gestión de empleados'),
                    value: _mEmpleado,
                    onChanged: (v) => setState(() => _mEmpleado = v),
                  ),
                  SwitchListTile(
                    title: const Text('Gestión de usuarios'),
                    value: _mUsuario,
                    onChanged: (v) => setState(() => _mUsuario = v),
                  ),
                  SwitchListTile(
                    title: const Text('Cargar / gestionar periodos'),
                    value: _mCargar,
                    onChanged: (v) => setState(() => _mCargar = v),
                  ),
                  SwitchListTile(
                    title: const Text('Consultar boletas'),
                    value: _mConsultar,
                    onChanged: (v) => setState(() => _mConsultar = v),
                  ),
                  SwitchListTile(
                    title: const Text('Visualizar boleta PDF'),
                    value: _mVisualizar,
                    onChanged: (v) => setState(() => _mVisualizar = v),
                  ),
                ],
              ),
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
                    : Text(isEdit ? 'Guardar cambios' : 'Crear usuario'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
