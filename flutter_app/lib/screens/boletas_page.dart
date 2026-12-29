import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../api_service.dart';
import '../models/models.dart';
import '../theme.dart';

const _pdfChannel = MethodChannel('miboleta/pdf');

Future<String> saveBoletaPdfToDownloads(BoletaItem boleta, Uint8List bytes) async {
  final mes = boleta.mes.toString().padLeft(2, '0');
  final fileName = 'boleta_${boleta.anno}_${mes}_${boleta.numeroDni}.pdf';
  final saved = await _pdfChannel.invokeMethod<String>(
    'savePdf',
    {'bytes': bytes, 'fileName': fileName},
  );
  return saved ?? 'Descargas/ConsultaApp/$fileName';
}

class BoletasPage extends StatefulWidget {
  const BoletasPage({
    super.key,
    required this.api,
    required this.user,
  });

  final ApiService api;
  final UserSession user;

  @override
  State<BoletasPage> createState() => _BoletasPageState();
}

class _BoletasPageState extends State<BoletasPage> {
  final _dniController = TextEditingController();
  final _annoController = TextEditingController();
  int? _selectedMes;
  bool _scopeAll = false;
  bool _loading = true;
  int? _downloadingId;
  String? _error;
  List<BoletaItem> _boletas = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _dniController.dispose();
    _annoController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final anno = int.tryParse(_annoController.text.trim());
      final list = await widget.api.getBoletas(
        anno: anno,
        mes: _selectedMes,
        dni: _scopeAll ? _dniController.text.trim() : null,
        scopeAll: _scopeAll,
      );
      if (!mounted) return;
      setState(() {
        _boletas = list;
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

  Future<void> _downloadBoleta(BoletaItem boleta) async {
    if (_downloadingId != null) return;
    setState(() => _downloadingId = boleta.id);
    try {
      final bytes = await widget.api.downloadBoletaPdf(boleta.id);
      final location = await saveBoletaPdfToDownloads(boleta, bytes);
      if (!mounted) return;
      showAppMessage(context, 'Boleta guardada en $location');
      _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      showAppMessage(context, e.message, isError: true);
    } on PlatformException catch (e) {
      if (!mounted) return;
      showAppMessage(
        context,
        e.message ?? 'No se pudo guardar el PDF en Descargas.',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _downloadingId = null);
    }
  }

  void _clearFilters() {
    _dniController.clear();
    _annoController.clear();
    setState(() => _selectedMes = null);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = widget.user.isAdmin;
    final canDownload = widget.user.permissions.verBoletas || isAdmin;

    return Column(
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isAdmin) ...[
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                      value: false,
                      label: Text('Mis boletas'),
                      icon: Icon(Icons.person_outline_rounded, size: 18),
                    ),
                    ButtonSegment(
                      value: true,
                      label: Text('Todas (Admin)'),
                      icon: Icon(Icons.folder_shared_outlined, size: 18),
                    ),
                  ],
                  selected: {_scopeAll},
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
                    setState(() => _scopeAll = selection.first);
                    _load();
                  },
                ),
                const SizedBox(height: 10),
              ],
              Row(
                children: [
                  if (isAdmin && _scopeAll) ...[
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: _dniController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          hintText: 'DNI',
                          isDense: true,
                          prefixIcon: Icon(Icons.badge_outlined, size: 18),
                        ),
                        onSubmitted: (_) => _load(),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _annoController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        hintText: 'Año',
                        isDense: true,
                      ),
                      onSubmitted: (_) => _load(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 3,
                    child: DropdownButtonFormField<int?>(
                      initialValue: _selectedMes,
                      isDense: true,
                      decoration: const InputDecoration(
                        hintText: 'Mes',
                        isDense: true,
                      ),
                      items: [
                        const DropdownMenuItem<int?>(
                          value: null,
                          child: Text('Todos'),
                        ),
                        for (int m = 1; m <= 12; m++)
                          DropdownMenuItem<int?>(
                            value: m,
                            child: Text(_monthName(m)),
                          ),
                      ],
                      onChanged: (value) {
                        setState(() => _selectedMes = value);
                        _load();
                      },
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton.filled(
                    onPressed: _load,
                    tooltip: 'Filtrar',
                    style: IconButton.styleFrom(
                      backgroundColor: ConsultaTheme.blue,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.search_rounded),
                  ),
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: ConsultaTheme.cardBorder),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: _buildBody(canDownload),
          ),
        ),
      ],
    );
  }

  Widget _buildBody(bool canDownload) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return ListView(
        children: [
          Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              children: [
                const Icon(Icons.error_outline_rounded,
                    size: 44, color: ConsultaTheme.danger),
                const SizedBox(height: 10),
                Text(_error!, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton(onPressed: _load, child: const Text('Reintentar')),
              ],
            ),
          ),
        ],
      );
    }
    if (_boletas.isEmpty) {
      return ListView(
        children: [
          Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              children: [
                const Icon(Icons.receipt_long_outlined,
                    size: 52, color: ConsultaTheme.muted),
                const SizedBox(height: 12),
                Text(
                  _scopeAll
                      ? 'No se encontraron boletas con ese filtro.'
                      : 'No tienes boletas registradas para tu DNI (${widget.user.dni}).',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: ConsultaTheme.muted),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: _clearFilters,
                  child: const Text('Limpiar filtros'),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _boletas.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final boleta = _boletas[index];
        final isDownloading = _downloadingId == boleta.id;

        return Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () async {
              await Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => BoletaDetailPage(
                    api: widget.api,
                    user: widget.user,
                    boleta: boleta,
                  ),
                ),
              );
              _load();
            },
            child: Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: ConsultaTheme.cardBorder),
              ),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: ConsultaTheme.surfaceAlt,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.picture_as_pdf_outlined,
                      color: ConsultaTheme.navy,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${boleta.mesNombre} ${boleta.anno}',
                          style: const TextStyle(
                            color: ConsultaTheme.ink,
                            fontWeight: FontWeight.w700,
                            fontSize: 15.5,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'DNI: ${boleta.numeroDni} · Cód: ${boleta.codigoVerificacion}',
                          style: const TextStyle(
                            color: ConsultaTheme.muted,
                            fontSize: 12.5,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          boleta.fueVisualizada
                              ? 'Visto: ${boleta.visualizacion}'
                              : 'Disponible para descargar',
                          style: TextStyle(
                            color: boleta.fueVisualizada
                                ? ConsultaTheme.teal
                                : ConsultaTheme.blue,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (canDownload)
                    IconButton(
                      tooltip: 'Descargar PDF',
                      onPressed:
                          isDownloading ? null : () => _downloadBoleta(boleta),
                      icon: isDownloading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(
                              Icons.download_rounded,
                              color: ConsultaTheme.blue,
                            ),
                    ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: ConsultaTheme.muted,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  static String _monthName(int mes) {
    const names = [
      '',
      'Ene',
      'Feb',
      'Mar',
      'Abr',
      'May',
      'Jun',
      'Jul',
      'Ago',
      'Set',
      'Oct',
      'Nov',
      'Dic',
    ];
    return names[mes];
  }
}

class BoletaDetailPage extends StatefulWidget {
  const BoletaDetailPage({
    super.key,
    required this.api,
    required this.user,
    required this.boleta,
  });

  final ApiService api;
  final UserSession user;
  final BoletaItem boleta;

  @override
  State<BoletaDetailPage> createState() => _BoletaDetailPageState();
}

class _BoletaDetailPageState extends State<BoletaDetailPage> {
  bool _openingPdf = false;
  bool _downloadingPdf = false;

  Future<void> _openPdf() async {
    setState(() => _openingPdf = true);
    try {
      final bytes = await widget.api.downloadBoletaPdf(widget.boleta.id);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => BoletaPdfPage(
            boleta: widget.boleta,
            title: '${widget.boleta.mesNombre} ${widget.boleta.anno}',
            pdfBytes: bytes,
          ),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      showAppMessage(context, e.message, isError: true);
    } finally {
      if (mounted) setState(() => _openingPdf = false);
    }
  }

  Future<void> _downloadPdf() async {
    setState(() => _downloadingPdf = true);
    try {
      final bytes = await widget.api.downloadBoletaPdf(widget.boleta.id);
      final location = await saveBoletaPdfToDownloads(widget.boleta, bytes);
      if (!mounted) return;
      showAppMessage(context, 'Boleta guardada en $location');
    } on ApiException catch (e) {
      if (!mounted) return;
      showAppMessage(context, e.message, isError: true);
    } on PlatformException catch (e) {
      if (!mounted) return;
      showAppMessage(
        context,
        e.message ?? 'No se pudo guardar el PDF en Descargas.',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _downloadingPdf = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.boleta;
    final canView = widget.user.permissions.verBoletas || widget.user.isAdmin;

    return Scaffold(
      appBar: AppBar(title: Text('${b.mesNombre} ${b.anno}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: ConsultaTheme.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Detalle de boleta',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: ConsultaTheme.ink,
                  ),
                ),
                const SizedBox(height: 14),
                _DetailRow(label: 'Periodo', value: '${b.mesNombre} ${b.anno}'),
                _DetailRow(label: 'DNI', value: b.numeroDni),
                _DetailRow(
                  label: 'Código de verificación',
                  value: b.codigoVerificacion,
                ),
                _DetailRow(label: 'Carpeta', value: b.rutaArchivo),
                _DetailRow(label: 'Archivo', value: b.archivo),
                _DetailRow(
                  label: 'Última visualización',
                  value: b.fueVisualizada ? b.visualizacion : 'Nunca',
                ),
                if (b.direccionIp.isNotEmpty)
                  _DetailRow(label: 'IP registrada', value: b.direccionIp),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (canView) ...[
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: (_openingPdf || _downloadingPdf) ? null : _openPdf,
                style: FilledButton.styleFrom(
                  backgroundColor: ConsultaTheme.navy,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: _openingPdf
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.picture_as_pdf_rounded),
                label: Text(_openingPdf ? 'Abriendo PDF...' : 'Ver boleta PDF'),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 52,
              child: OutlinedButton.icon(
                onPressed:
                    (_openingPdf || _downloadingPdf) ? null : _downloadPdf,
                style: OutlinedButton.styleFrom(
                  foregroundColor: ConsultaTheme.blue,
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: ConsultaTheme.blue),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: _downloadingPdf
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.download_rounded),
                label: Text(
                  _downloadingPdf ? 'Descargando...' : 'Descargar PDF',
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 145,
            child: Text(
              label,
              style: const TextStyle(color: ConsultaTheme.muted, fontSize: 13.5),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '—' : value,
              style: const TextStyle(
                color: ConsultaTheme.ink,
                fontWeight: FontWeight.w600,
                fontSize: 13.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class BoletaPdfPage extends StatefulWidget {
  const BoletaPdfPage({
    super.key,
    required this.boleta,
    required this.title,
    required this.pdfBytes,
  });

  final BoletaItem boleta;
  final String title;
  final Uint8List pdfBytes;

  @override
  State<BoletaPdfPage> createState() => _BoletaPdfPageState();
}

class _BoletaPdfPageState extends State<BoletaPdfPage> {
  late Future<List<Uint8List>> _pagesFuture;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _pagesFuture = _render();
  }

  Future<List<Uint8List>> _render() async {
    final result = await _pdfChannel.invokeMethod<List<dynamic>>(
      'renderPdf',
      {'bytes': widget.pdfBytes},
    );
    return (result ?? const [])
        .whereType<Uint8List>()
        .toList(growable: false);
  }

  Future<void> _download() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final location =
          await saveBoletaPdfToDownloads(widget.boleta, widget.pdfBytes);
      if (!mounted) return;
      showAppMessage(context, 'Boleta guardada en $location');
    } on PlatformException catch (e) {
      if (!mounted) return;
      showAppMessage(
        context,
        e.message ?? 'No se pudo guardar el PDF en Descargas.',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('PDF · ${widget.title}'),
        actions: [
          IconButton(
            tooltip: 'Descargar PDF',
            onPressed: _saving ? null : _download,
            icon: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.download_rounded, color: ConsultaTheme.blue),
          ),
        ],
      ),
      body: FutureBuilder<List<Uint8List>>(
        future: _pagesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'No se pudo renderizar el PDF: ${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          final pages = snapshot.data ?? const [];
          if (pages.isEmpty) {
            return const Center(child: Text('El documento no tiene páginas.'));
          }
          return InteractiveViewer(
            minScale: 1,
            maxScale: 4,
            child: ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: pages.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) => Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x14000000),
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Image.memory(pages[index], fit: BoxFit.contain),
              ),
            ),
          );
        },
      ),
    );
  }
}
