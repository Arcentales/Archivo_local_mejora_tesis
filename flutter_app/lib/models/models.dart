class UserPermissions {
  const UserPermissions({
    required this.empleados,
    required this.usuarios,
    required this.cargarBoletas,
    required this.consultarBoletas,
    required this.verBoletas,
  });

  final bool empleados;
  final bool usuarios;
  final bool cargarBoletas;
  final bool consultarBoletas;
  final bool verBoletas;

  factory UserPermissions.fromJson(Map<String, dynamic> json) {
    return UserPermissions(
      empleados: json['empleados'] == true,
      usuarios: json['usuarios'] == true,
      cargarBoletas: json['cargar_boletas'] == true,
      consultarBoletas: json['consultar_boletas'] == true,
      verBoletas: json['ver_boletas'] == true,
    );
  }

  Map<String, bool> toJson() => {
        'empleados': empleados,
        'usuarios': usuarios,
        'cargar_boletas': cargarBoletas,
        'consultar_boletas': consultarBoletas,
        'ver_boletas': verBoletas,
      };
}

class UserSession {
  const UserSession({
    required this.id,
    required this.dni,
    required this.rol,
    required this.permissions,
    this.empleadoId,
    this.areaId,
  });

  final int id;
  final String dni;
  final String rol;
  final UserPermissions permissions;
  final int? empleadoId;
  final int? areaId;

  bool get isAdmin =>
      rol == 'Administrador' || rol == 'Jefe' || permissions.empleados;

  factory UserSession.fromJson(Map<String, dynamic> json) {
    final perms = json['permissions'];
    return UserSession(
      id: (json['id'] as num?)?.toInt() ?? 0,
      dni: (json['dni'] ?? '').toString(),
      rol: (json['rol'] ?? 'Usuario').toString(),
      empleadoId: (json['empleado_id'] as num?)?.toInt(),
      areaId: (json['area_id'] as num?)?.toInt(),
      permissions: perms is Map<String, dynamic>
          ? UserPermissions.fromJson(perms)
          : const UserPermissions(
              empleados: false,
              usuarios: false,
              cargarBoletas: false,
              consultarBoletas: false,
              verBoletas: false,
            ),
    );
  }
}

class DashboardStats {
  const DashboardStats({
    required this.empleados,
    required this.usuariosActivos,
    required this.boletas,
    required this.areas,
    required this.misBoletas,
  });

  final int empleados;
  final int usuariosActivos;
  final int boletas;
  final int areas;
  final int misBoletas;

  factory DashboardStats.fromJson(Map<String, dynamic> json) {
    return DashboardStats(
      empleados: (json['empleados'] as num?)?.toInt() ?? 0,
      usuariosActivos: (json['usuarios_activos'] as num?)?.toInt() ?? 0,
      boletas: (json['boletas'] as num?)?.toInt() ?? 0,
      areas: (json['areas'] as num?)?.toInt() ?? 0,
      misBoletas: (json['mis_boletas'] as num?)?.toInt() ?? 0,
    );
  }
}

class PeriodoItem {
  const PeriodoItem({
    required this.id,
    required this.anno,
    required this.mes,
    required this.nombremes,
    required this.ruta,
    required this.archivo,
    required this.estado,
    required this.estadoProceso,
    this.anexosCount = 0,
    this.boletasCount = 0,
  });

  final int id;
  final int anno;
  final int mes;
  final String nombremes;
  final String ruta;
  final String archivo;
  final String estado;
  final String estadoProceso;
  final int anexosCount;
  final int boletasCount;

  factory PeriodoItem.fromJson(Map<String, dynamic> json) {
    return PeriodoItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      anno: (json['anno'] as num?)?.toInt() ?? 0,
      mes: (json['mes'] as num?)?.toInt() ?? 0,
      nombremes: (json['nombremes'] ?? '').toString(),
      ruta: (json['ruta'] ?? '').toString(),
      archivo: (json['archivo'] ?? '').toString(),
      estado: (json['estado'] ?? '').toString(),
      estadoProceso: (json['estado_proceso'] ?? '').toString(),
      anexosCount: (json['anexos_count'] as num?)?.toInt() ?? 0,
      boletasCount: (json['boletas_count'] as num?)?.toInt() ?? 0,
    );
  }
}

class DashboardData {
  const DashboardData({
    required this.user,
    required this.stats,
    required this.periodos,
  });

  final UserSession user;
  final DashboardStats stats;
  final List<PeriodoItem> periodos;

  factory DashboardData.fromJson(Map<String, dynamic> json) {
    final rawPeriodos = json['periodos'] as List? ?? const [];
    return DashboardData(
      user: UserSession.fromJson(
        (json['user'] as Map<String, dynamic>?) ?? const {},
      ),
      stats: DashboardStats.fromJson(
        (json['stats'] as Map<String, dynamic>?) ?? const {},
      ),
      periodos: rawPeriodos
          .whereType<Map<String, dynamic>>()
          .map(PeriodoItem.fromJson)
          .toList(growable: false),
    );
  }
}

class BoletaItem {
  const BoletaItem({
    required this.id,
    required this.numeroDni,
    required this.anno,
    required this.mes,
    required this.rutaArchivo,
    required this.archivo,
    required this.codigoVerificacion,
    required this.visualizacion,
    required this.direccionIp,
  });

  final int id;
  final String numeroDni;
  final int anno;
  final int mes;
  final String rutaArchivo;
  final String archivo;
  final String codigoVerificacion;
  final String visualizacion;
  final String direccionIp;

  bool get fueVisualizada =>
      visualizacion.isNotEmpty && !visualizacion.startsWith('0000');

  String get mesNombre {
    const meses = [
      '',
      'Enero',
      'Febrero',
      'Marzo',
      'Abril',
      'Mayo',
      'Junio',
      'Julio',
      'Agosto',
      'Setiembre',
      'Octubre',
      'Noviembre',
      'Diciembre',
    ];
    if (mes >= 1 && mes <= 12) return meses[mes];
    return mes.toString().padLeft(2, '0');
  }

  factory BoletaItem.fromJson(Map<String, dynamic> json) {
    return BoletaItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      numeroDni: (json['numero_dni'] ?? '').toString(),
      anno: (json['anno'] as num?)?.toInt() ?? 0,
      mes: (json['mes'] as num?)?.toInt() ?? 0,
      rutaArchivo: (json['ruta_archivo'] ?? '').toString(),
      archivo: (json['archivo'] ?? '').toString(),
      codigoVerificacion: (json['codigo_verificacion'] ?? '').toString(),
      visualizacion: (json['visualizacion'] ?? '').toString(),
      direccionIp: (json['direccion_ip'] ?? '').toString(),
    );
  }
}

class EmpleadoItem {
  const EmpleadoItem({
    required this.id,
    required this.nombre,
    required this.apepat,
    required this.apemat,
    required this.dni,
    required this.movil,
    required this.email,
    required this.estatus,
    required this.direccion,
    required this.cargo,
    required this.modalidad,
    required this.regimen,
    required this.fechanacimiento,
  });

  final int id;
  final String nombre;
  final String apepat;
  final String apemat;
  final String dni;
  final String movil;
  final String email;
  final String estatus;
  final String direccion;
  final String cargo;
  final String modalidad;
  final String regimen;
  final String fechanacimiento;

  String get nombreCompleto =>
      [nombre, apepat, apemat].where((s) => s.trim().isNotEmpty).join(' ');

  factory EmpleadoItem.fromJson(Map<String, dynamic> json) {
    return EmpleadoItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      nombre: (json['nombre'] ?? '').toString(),
      apepat: (json['apepat'] ?? '').toString(),
      apemat: (json['apemat'] ?? '').toString(),
      dni: (json['dni'] ?? '').toString(),
      movil: (json['movil'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      estatus: (json['estatus'] ?? 'ACTIVO').toString(),
      direccion: (json['direccion'] ?? '').toString(),
      cargo: (json['cargo'] ?? '').toString(),
      modalidad: (json['modalidad'] ?? '').toString(),
      regimen: (json['regimen'] ?? '').toString(),
      fechanacimiento: (json['fechanacimiento'] ?? '').toString(),
    );
  }
}

class AreaItem {
  const AreaItem({required this.id, required this.nombre});

  final int id;
  final String nombre;

  factory AreaItem.fromJson(Map<String, dynamic> json) {
    return AreaItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      nombre: (json['nombre'] ?? '').toString(),
    );
  }
}

class UsuarioItem {
  const UsuarioItem({
    required this.id,
    required this.dni,
    required this.empleadoId,
    required this.empleadoNombre,
    required this.areaId,
    required this.areaNombre,
    required this.rol,
    required this.estatus,
    required this.permissions,
  });

  final int id;
  final String dni;
  final int? empleadoId;
  final String empleadoNombre;
  final int? areaId;
  final String areaNombre;
  final String rol;
  final String estatus;
  final UserPermissions permissions;

  factory UsuarioItem.fromJson(Map<String, dynamic> json) {
    final perms = json['permissions'];
    return UsuarioItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      dni: (json['dni'] ?? '').toString(),
      empleadoId: (json['empleado_id'] as num?)?.toInt(),
      empleadoNombre: (json['empleado_nombre'] ?? '').toString(),
      areaId: (json['area_id'] as num?)?.toInt(),
      areaNombre: (json['area_nombre'] ?? '').toString(),
      rol: (json['rol'] ?? 'Usuario').toString(),
      estatus: (json['estatus'] ?? 'ACTIVO').toString(),
      permissions: perms is Map<String, dynamic>
          ? UserPermissions.fromJson(perms)
          : const UserPermissions(
              empleados: false,
              usuarios: false,
              cargarBoletas: false,
              consultarBoletas: false,
              verBoletas: false,
            ),
    );
  }
}

class ProfileData {
  const ProfileData({
    required this.user,
    required this.nombre,
    required this.apepat,
    required this.apemat,
    required this.email,
    required this.movil,
    required this.direccion,
    required this.cargo,
    required this.modalidad,
    required this.regimen,
    required this.area,
  });

  final UserSession user;
  final String nombre;
  final String apepat;
  final String apemat;
  final String email;
  final String movil;
  final String direccion;
  final String cargo;
  final String modalidad;
  final String regimen;
  final String area;

  String get nombreCompleto {
    final full = [nombre, apepat, apemat]
        .where((s) => s.trim().isNotEmpty)
        .join(' ');
    return full.isEmpty ? 'DNI ${user.dni}' : full;
  }

  factory ProfileData.fromJson(Map<String, dynamic> json) {
    final emp = (json['empleado'] as Map<String, dynamic>?) ?? const {};
    return ProfileData(
      user: UserSession.fromJson(
        (json['user'] as Map<String, dynamic>?) ?? const {},
      ),
      nombre: (emp['nombre'] ?? '').toString(),
      apepat: (emp['apepat'] ?? '').toString(),
      apemat: (emp['apemat'] ?? '').toString(),
      email: (emp['email'] ?? '').toString(),
      movil: (emp['movil'] ?? '').toString(),
      direccion: (emp['direccion'] ?? '').toString(),
      cargo: (emp['cargo'] ?? '').toString(),
      modalidad: (emp['modalidad'] ?? '').toString(),
      regimen: (emp['regimen'] ?? '').toString(),
      area: (emp['area'] ?? '').toString(),
    );
  }
}
