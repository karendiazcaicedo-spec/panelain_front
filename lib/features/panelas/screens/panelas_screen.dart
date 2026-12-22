import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/parsers.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_badges.dart';
import '../models/panela.dart';
import '../models/tipo_panela.dart';
import 'panela_form_screen.dart';

/// Catálogo de panelas con búsqueda, filtros por tipo y acciones por rol.
class PanelasScreen extends StatefulWidget {
  const PanelasScreen({super.key});

  @override
  State<PanelasScreen> createState() => _PanelasScreenState();
}

class _PanelasScreenState extends State<PanelasScreen> {
  final _searchController = TextEditingController();
  Timer? _debounce;

  List<Panela> _panelas = const [];
  TipoPanela? _filtroTipo;
  bool _incluirInactivas = false;
  bool _isLoading = true;
  String? _errorMessage;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _loadPanelas();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String _) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _loadPanelas);
  }

  Future<void> _loadPanelas() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final list = await AppScope.of(context).panelaService.listar(
            tipo: _filtroTipo,
            buscar: _searchController.text,
            incluirInactivas: _incluirInactivas,
          );
      if (!mounted) return;
      setState(() {
        _panelas = list;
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

  Future<void> _openForm({Panela? panela}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PanelaFormScreen(panela: panela),
      ),
    );
    if (saved == true && mounted) {
      await _loadPanelas();
    }
  }

  Future<void> _openDetail(Panela panela) async {
    final canManage = AppScope.of(context)
            .sessionController
            .currentUser
            ?.rol
            .canManagePanelas ??
        false;

    final action = await showModalBottomSheet<_PanelaSheetAction>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _PanelaDetailSheet(
        panelaId: panela.id,
        fallbackPanela: panela,
        canManage: canManage,
      ),
    );

    if (!mounted || action == null) return;
    switch (action.type) {
      case _PanelaActionType.edit:
        await _openForm(panela: action.panela);
      case _PanelaActionType.deactivate:
        await _confirmDeactivate(action.panela);
      case _PanelaActionType.reactivate:
        await _reactivate(action.panela);
    }
  }

  Future<void> _confirmDeactivate(Panela panela) async {
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'Desactivar panela',
      content:
          '¿Deseas desactivar "${panela.nombre}"? Esta acción aplica borrado lógico (activo = false) para conservar el historial de lotes y movimientos.',
      confirmLabel: 'Desactivar',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    try {
      await AppScope.of(context).panelaService.desactivar(panela.id);
      if (!mounted) return;
      showSuccessSnackBar(context, 'Panela desactivada correctamente.');
      await _loadPanelas();
    } on ApiException catch (e) {
      if (!mounted) return;
      showErrorSnackBar(context, e.message);
    }
  }

  Future<void> _reactivate(Panela panela) async {
    try {
      await AppScope.of(context).panelaService.actualizar(
            panela.id,
            const UpdatePanelaRequest(activo: true),
          );
      if (!mounted) return;
      showSuccessSnackBar(context, 'Panela reactivada correctamente.');
      await _loadPanelas();
    } on ApiException catch (e) {
      if (!mounted) return;
      showErrorSnackBar(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canManage = AppScope.of(context)
            .sessionController
            .currentUser
            ?.rol
            .canManagePanelas ??
        false;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: canManage
          ? FloatingActionButton.extended(
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Nueva panela'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _loadPanelas(),
              decoration: InputDecoration(
                hintText: 'Buscar por nombre o presentación...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _debounce?.cancel();
                          _searchController.clear();
                          _loadPanelas();
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: const Text('Todas'),
                    selected: _filtroTipo == null,
                    onSelected: (_) {
                      setState(() => _filtroTipo = null);
                      _loadPanelas();
                    },
                  ),
                ),
                ...TipoPanela.values.map(
                  (tipo) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(tipo.label),
                      selected: _filtroTipo == tipo,
                      onSelected: (selected) {
                        setState(() => _filtroTipo = selected ? tipo : null);
                        _loadPanelas();
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (canManage)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
              child: Row(
                children: [
                  Text(
                    'Incluir inactivas',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const Spacer(),
                  Switch(
                    value: _incluirInactivas,
                    onChanged: (value) {
                      setState(() => _incluirInactivas = value);
                      _loadPanelas();
                    },
                  ),
                ],
              ),
            ),
          Expanded(
            child: _buildBody(canManage),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(bool canManage) {
    if (_isLoading) {
      return const LoadingView(message: 'Cargando catálogo de panelas...');
    }

    if (_errorMessage != null) {
      return ErrorStateView(
        message: _errorMessage!,
        onRetry: _loadPanelas,
      );
    }

    return RefreshIndicator(
      onRefresh: _loadPanelas,
      child: _panelas.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: 60),
                EmptyStateView(
                  icon: Icons.inventory_2_outlined,
                  title: 'No se encontraron panelas',
                  subtitle: canManage
                      ? 'Crea una nueva panela o ajusta los filtros de búsqueda.'
                      : 'Ajusta los filtros de búsqueda para ver otros productos.',
                  action: canManage
                      ? FilledButton.icon(
                          onPressed: () => _openForm(),
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Crear panela'),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(180, 44),
                          ),
                        )
                      : null,
                ),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 92),
              itemCount: _panelas.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final panela = _panelas[index];
                return Card(
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => _openDetail(panela),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      panela.nombre,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Presentación: ${panela.presentacion}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                formatCurrency(panela.precioUnitario),
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color:
                                          Theme.of(context).colorScheme.primary,
                                    ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              TipoPanelaBadge(tipo: panela.tipo),
                              if (!panela.activo)
                                const ActivoBadge(activo: false),
                              Text(
                                'Stock: ${formatQuantity(panela.stockActual)}',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: panela.stockActual > 0
                                          ? const Color(0xFF2E6B3E)
                                          : Theme.of(context)
                                              .colorScheme
                                              .onSurfaceVariant,
                                    ),
                              ),
                            ],
                          ),
                          if (panela.descripcion != null &&
                              panela.descripcion!.trim().isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              panela.descripcion!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                            ),
                          ],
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

enum _PanelaActionType { edit, deactivate, reactivate }

class _PanelaSheetAction {
  const _PanelaSheetAction(this.type, this.panela);

  final _PanelaActionType type;
  final Panela panela;
}

class _PanelaDetailSheet extends StatefulWidget {
  const _PanelaDetailSheet({
    required this.panelaId,
    required this.fallbackPanela,
    required this.canManage,
  });

  final int panelaId;
  final Panela fallbackPanela;
  final bool canManage;

  @override
  State<_PanelaDetailSheet> createState() => _PanelaDetailSheetState();
}

class _PanelaDetailSheetState extends State<_PanelaDetailSheet> {
  late Future<Panela> _detailFuture;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _detailFuture =
          AppScope.of(context).panelaService.obtenerPorId(widget.panelaId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Panela>(
      future: _detailFuture,
      initialData: widget.fallbackPanela,
      builder: (context, snapshot) {
        final panela = snapshot.data ?? widget.fallbackPanela;
        final isLoadingLive =
            snapshot.connectionState == ConnectionState.waiting;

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
                        panela.nombre,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ),
                    if (isLoadingLive)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                  ],
                ),
                if (snapshot.hasError) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Mostrando datos locales: ${snapshot.error}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.error,
                        ),
                  ),
                ],
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    TipoPanelaBadge(tipo: panela.tipo),
                    ActivoBadge(activo: panela.activo),
                  ],
                ),
                const SizedBox(height: 16),
                _DetailRow(label: 'Presentación', value: panela.presentacion),
                _DetailRow(
                  label: 'Precio unitario',
                  value: formatCurrency(panela.precioUnitario),
                ),
                _DetailRow(
                  label: 'Stock actual',
                  value: '${formatQuantity(panela.stockActual)} unidades',
                ),
                _DetailRow(
                  label: 'Creada el',
                  value: formatDateTime(panela.creadoEn),
                ),
                _DetailRow(
                  label: 'Actualizada el',
                  value: formatDateTime(panela.actualizadoEn),
                ),
                if (panela.descripcion != null &&
                    panela.descripcion!.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Descripción',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(panela.descripcion!),
                ],
                if (widget.canManage) ...[
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => Navigator.of(context).pop(
                            _PanelaSheetAction(_PanelaActionType.edit, panela),
                          ),
                          icon: const Icon(Icons.edit_outlined),
                          label: const Text('Editar'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: panela.activo
                            ? FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor:
                                      Theme.of(context).colorScheme.error,
                                  foregroundColor:
                                      Theme.of(context).colorScheme.onError,
                                  minimumSize: const Size(0, 44),
                                ),
                                onPressed: () => Navigator.of(context).pop(
                                  _PanelaSheetAction(
                                    _PanelaActionType.deactivate,
                                    panela,
                                  ),
                                ),
                                icon: const Icon(Icons.block_rounded),
                                label: const Text('Desactivar'),
                              )
                            : FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size(0, 44),
                                ),
                                onPressed: () => Navigator.of(context).pop(
                                  _PanelaSheetAction(
                                    _PanelaActionType.reactivate,
                                    panela,
                                  ),
                                ),
                                icon: const Icon(Icons.restore_rounded),
                                label: const Text('Reactivar'),
                              ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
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
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 125,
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
