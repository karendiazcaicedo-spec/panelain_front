import 'package:flutter/material.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/parsers.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_badges.dart';
import '../models/movimiento_inventario.dart';
import '../models/tipo_movimiento.dart';

/// Historial auditable de movimientos (`GET /api/v1/inventario/movimientos`).
class MovimientosScreen extends StatefulWidget {
  const MovimientosScreen({
    super.key,
    this.initialPanelaId,
    this.initialPanelaNombre,
  });

  final int? initialPanelaId;
  final String? initialPanelaNombre;

  @override
  State<MovimientosScreen> createState() => _MovimientosScreenState();
}

class _MovimientosScreenState extends State<MovimientosScreen> {
  static const List<int> _limiteOptions = [50, 100, 200, 500];

  List<MovimientoInventario> _movimientos = const [];
  int? _panelaId;
  String? _panelaNombre;
  TipoMovimiento? _filtroTipo;
  int _limite = 100;

  bool _isLoading = true;
  String? _errorMessage;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _panelaId = widget.initialPanelaId;
    _panelaNombre = widget.initialPanelaNombre;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _loadMovimientos();
    }
  }

  Future<void> _loadMovimientos() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final list =
          await AppScope.of(context).inventarioService.obtenerMovimientos(
                panelaId: _panelaId,
                tipo: _filtroTipo,
                limite: _limite,
              );
      if (!mounted) return;
      setState(() {
        _movimientos = list;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Movimientos'),
        actions: [
          PopupMenuButton<int>(
            tooltip: 'Límite de registros',
            initialValue: _limite,
            onSelected: (value) {
              setState(() => _limite = value);
              _loadMovimientos();
            },
            itemBuilder: (context) => _limiteOptions
                .map(
                  (limit) => PopupMenuItem<int>(
                    value: limit,
                    child: Text('Últimos $limit'),
                  ),
                )
                .toList(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  const Icon(Icons.tune_rounded, size: 18),
                  const SizedBox(width: 4),
                  Text(
                    '$_limite',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_panelaId != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
              child: Align(
                alignment: Alignment.centerLeft,
                child: InputChip(
                  avatar: const Icon(Icons.inventory_2_outlined, size: 16),
                  label: Text(
                    _panelaNombre ?? 'Panela #$_panelaId',
                    overflow: TextOverflow.ellipsis,
                  ),
                  onDeleted: () {
                    setState(() {
                      _panelaId = null;
                      _panelaNombre = null;
                    });
                    _loadMovimientos();
                  },
                ),
              ),
            ),
          SizedBox(
            height: 50,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: const Text('Todos'),
                    selected: _filtroTipo == null,
                    onSelected: (_) {
                      setState(() => _filtroTipo = null);
                      _loadMovimientos();
                    },
                  ),
                ),
                ...TipoMovimiento.values.map(
                  (tipo) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(tipo.label),
                      selected: _filtroTipo == tipo,
                      onSelected: (selected) {
                        setState(() => _filtroTipo = selected ? tipo : null);
                        _loadMovimientos();
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const LoadingView(message: 'Cargando historial de movimientos...');
    }

    if (_errorMessage != null) {
      return ErrorStateView(
        message: _errorMessage!,
        onRetry: _loadMovimientos,
      );
    }

    return RefreshIndicator(
      onRefresh: _loadMovimientos,
      child: _movimientos.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [
                SizedBox(height: 60),
                EmptyStateView(
                  icon: Icons.history_rounded,
                  title: 'Sin movimientos registrados',
                  subtitle:
                      'Las entradas por producción y los ajustes manuales aparecerán aquí.',
                ),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
              itemCount: _movimientos.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final mov = _movimientos[index];
                final isEntrada = mov.tipo.isEntrada;
                final accentColor = isEntrada
                    ? const Color(0xFF2E6B3E)
                    : const Color(0xFFB3392B);

                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: TipoMovimientoBadge(tipo: mov.tipo),
                            ),
                            Text(
                              '${isEntrada ? '+' : '-'}${formatQuantity(mov.cantidad)}',
                              style: TextStyle(
                                color: accentColor,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${mov.panelaNombre} · ${mov.panelaPresentacion}',
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.swap_horiz_rounded,
                              size: 16,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Stock: ${formatQuantity(mov.stockAnterior)} → ${formatQuantity(mov.stockNuevo)}',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          mov.motivo,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 12,
                          runSpacing: 4,
                          children: [
                            Text(
                              'Por: ${mov.usuarioNombre}',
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
                              formatDateTime(mov.fecha),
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
                );
              },
            ),
    );
  }
}
