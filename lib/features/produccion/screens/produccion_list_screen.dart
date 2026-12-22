import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/parsers.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_badges.dart';
import '../../panelas/models/panela.dart';
import '../models/produccion.dart';
import 'produccion_form_screen.dart';

/// Listado filtrable de lotes de producción (`RF1.2`).
class ProduccionListScreen extends StatefulWidget {
  const ProduccionListScreen({super.key});

  @override
  State<ProduccionListScreen> createState() => _ProduccionListScreenState();
}

class _ProduccionListScreenState extends State<ProduccionListScreen> {
  final _loteController = TextEditingController();
  Timer? _debounce;

  List<Produccion> _lotes = const [];
  List<Panela> _panelas = const [];

  DateTime? _fechaDesde;
  DateTime? _fechaHasta;
  int? _filtroPanelaId;

  bool _isLoading = true;
  String? _errorMessage;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _loadInitial();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _loteController.dispose();
    super.dispose();
  }

  bool get _hasFilters =>
      _loteController.text.trim().isNotEmpty ||
      _fechaDesde != null ||
      _fechaHasta != null ||
      _filtroPanelaId != null;

  Future<void> _loadInitial() async {
    await Future.wait([
      _loadPanelasFilter(),
      _loadProduccion(),
    ]);
  }

  Future<void> _loadPanelasFilter() async {
    try {
      final panelas = await AppScope.of(context)
          .panelaService
          .listar(incluirInactivas: true);
      if (!mounted) return;
      setState(() => _panelas = panelas);
    } on ApiException {
      // El filtro por panela es opcional; el listado principal sigue operando.
    }
  }

  Future<void> _loadProduccion() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final list = await AppScope.of(context).produccionService.listar(
            fechaDesde: _fechaDesde,
            fechaHasta: _fechaHasta,
            lote: _loteController.text,
            panelaId: _filtroPanelaId,
          );
      if (!mounted) return;
      setState(() {
        _lotes = list;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    }
  }

  void _onLoteChanged(String _) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _loadProduccion);
  }

  Future<void> _pickFechaDesde() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _fechaDesde ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: _fechaHasta ?? DateTime(now.year + 1),
    );
    if (picked != null && mounted) {
      setState(() => _fechaDesde = picked);
      await _loadProduccion();
    }
  }

  Future<void> _pickFechaHasta() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _fechaHasta ?? _fechaDesde ?? now,
      firstDate: _fechaDesde ?? DateTime(now.year - 5),
      lastDate: DateTime(now.year + 1),
    );
    if (picked != null && mounted) {
      setState(() => _fechaHasta = picked);
      await _loadProduccion();
    }
  }

  void _clearFilters() {
    _debounce?.cancel();
    _loteController.clear();
    setState(() {
      _fechaDesde = null;
      _fechaHasta = null;
      _filtroPanelaId = null;
    });
    _loadProduccion();
  }

  Future<void> _openRegister() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const ProduccionFormScreen()),
    );
    if (created == true && mounted) {
      await _loadProduccion();
    }
  }

  Future<void> _openDetail(Produccion produccion) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _ProduccionDetailSheet(
        produccionId: produccion.id,
        fallback: produccion,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openRegister,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Registrar lote'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _loteController,
              onChanged: _onLoteChanged,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _loadProduccion(),
              decoration: InputDecoration(
                hintText: 'Filtrar por código de lote...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _loteController.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _debounce?.cancel();
                          _loteController.clear();
                          _loadProduccion();
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.event_outlined, size: 17),
                    label: Text(
                      _fechaDesde != null
                          ? 'Desde: ${formatDate(_fechaDesde!)}'
                          : 'Fecha desde',
                    ),
                    onPressed: _pickFechaDesde,
                  ),
                  const SizedBox(width: 8),
                  ActionChip(
                    avatar: const Icon(Icons.event_available_outlined, size: 17),
                    label: Text(
                      _fechaHasta != null
                          ? 'Hasta: ${formatDate(_fechaHasta!)}'
                          : 'Fecha hasta',
                    ),
                    onPressed: _pickFechaHasta,
                  ),
                  if (_panelas.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    PopupMenuButton<int?>(
                      tooltip: 'Filtrar por panela',
                      onSelected: (value) {
                        setState(() => _filtroPanelaId = value);
                        _loadProduccion();
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem<int?>(
                          value: null,
                          child: Text('Todas las panelas'),
                        ),
                        ..._panelas.map(
                          (panela) => PopupMenuItem<int?>(
                            value: panela.id,
                            child: Text(
                              '${panela.nombre} (${panela.presentacion})',
                            ),
                          ),
                        ),
                      ],
                      child: Chip(
                        avatar: const Icon(Icons.filter_list_rounded, size: 17),
                        label: Text(_selectedPanelaLabel()),
                      ),
                    ),
                  ],
                  if (_hasFilters) ...[
                    const SizedBox(width: 8),
                    TextButton.icon(
                      onPressed: _clearFilters,
                      icon: const Icon(Icons.clear_all_rounded, size: 18),
                      label: const Text('Limpiar filtros'),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  String _selectedPanelaLabel() {
    if (_filtroPanelaId == null) return 'Panela: Todas';
    for (final p in _panelas) {
      if (p.id == _filtroPanelaId) return p.nombre;
    }
    return 'Panela filtrada';
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const LoadingView(message: 'Cargando lotes de producción...');
    }

    if (_errorMessage != null) {
      return ErrorStateView(
        message: _errorMessage!,
        onRetry: _loadProduccion,
      );
    }

    return RefreshIndicator(
      onRefresh: _loadProduccion,
      child: _lotes.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: 60),
                EmptyStateView(
                  icon: Icons.factory_outlined,
                  title: 'No hay lotes registrados',
                  subtitle: _hasFilters
                      ? 'Prueba limpiando los filtros para ver otros lotes.'
                      : 'Registra el primer lote para sumar stock automáticamente.',
                  action: _hasFilters
                      ? OutlinedButton(
                          onPressed: _clearFilters,
                          child: const Text('Limpiar filtros'),
                        )
                      : FilledButton.icon(
                          onPressed: _openRegister,
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Registrar lote'),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(180, 44),
                          ),
                        ),
                ),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
              itemCount: _lotes.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final lote = _lotes[index];
                return Card(
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => _openDetail(lote),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  lote.lote,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w800),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF2E6B3E)
                                      .withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '+${formatQuantity(lote.cantidad)}',
                                  style: const TextStyle(
                                    color: Color(0xFF2E6B3E),
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${lote.panelaNombre} · ${lote.panelaPresentacion}',
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              TipoPanelaBadge(tipo: lote.panelaTipo),
                              Text(
                                'Fecha: ${formatDate(lote.fecha)}',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                              ),
                              Text(
                                'Por: ${lote.usuarioNombre}',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _ProduccionDetailSheet extends StatefulWidget {
  const _ProduccionDetailSheet({
    required this.produccionId,
    required this.fallback,
  });

  final int produccionId;
  final Produccion fallback;

  @override
  State<_ProduccionDetailSheet> createState() => _ProduccionDetailSheetState();
}

class _ProduccionDetailSheetState extends State<_ProduccionDetailSheet> {
  late Future<Produccion> _future;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _future = AppScope.of(context)
          .produccionService
          .obtenerPorId(widget.produccionId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Produccion>(
      future: _future,
      initialData: widget.fallback,
      builder: (context, snapshot) {
        final lote = snapshot.data ?? widget.fallback;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        lote.lote,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ),
                    if (snapshot.connectionState == ConnectionState.waiting)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TipoPanelaBadge(tipo: lote.panelaTipo),
                ),
                const SizedBox(height: 16),
                _ProduccionDetailRow(
                  label: 'Panela',
                  value: '${lote.panelaNombre} (${lote.panelaPresentacion})',
                ),
                _ProduccionDetailRow(
                  label: 'Cantidad',
                  value: '+${formatQuantity(lote.cantidad)} unidades',
                ),
                _ProduccionDetailRow(
                  label: 'Fecha lote',
                  value: formatDate(lote.fecha),
                ),
                _ProduccionDetailRow(
                  label: 'Registrado por',
                  value: lote.usuarioNombre,
                ),
                _ProduccionDetailRow(
                  label: 'Creado el',
                  value: formatDateTime(lote.creadoEn),
                ),
                if (lote.observaciones != null &&
                    lote.observaciones!.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Observaciones',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(lote.observaciones!),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ProduccionDetailRow extends StatelessWidget {
  const _ProduccionDetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
