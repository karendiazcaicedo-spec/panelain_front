import 'package:flutter/material.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/parsers.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_badges.dart';
import '../../panelas/models/tipo_panela.dart';
import '../models/inventario_item.dart';
import 'ajuste_inventario_screen.dart';
import 'movimientos_screen.dart';

/// Vista de stock actual, métricas resumen y accesos a movimientos y ajustes.
class InventarioScreen extends StatefulWidget {
  const InventarioScreen({super.key});

  @override
  State<InventarioScreen> createState() => _InventarioScreenState();
}

class _InventarioScreenState extends State<InventarioScreen> {
  List<InventarioItem> _items = const [];
  TipoPanela? _filtroTipo;
  bool _soloConStock = false;

  bool _isLoading = true;
  String? _errorMessage;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _loadStock();
    }
  }

  Future<void> _loadStock() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final list = await AppScope.of(context).inventarioService.obtenerStock(
            tipo: _filtroTipo,
            soloConStock: _soloConStock,
          );
      if (!mounted) return;
      setState(() {
        _items = list;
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

  Future<void> _openAjuste({int? panelaId}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AjusteInventarioScreen(initialPanelaId: panelaId),
      ),
    );
    if (saved == true && mounted) {
      await _loadStock();
    }
  }

  void _openMovimientos({int? panelaId, String? panelaNombre}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MovimientosScreen(
          initialPanelaId: panelaId,
          initialPanelaNombre: panelaNombre,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canAjustar = AppScope.of(context)
            .sessionController
            .currentUser
            ?.rol
            .canCreateAjuste ??
        false;

    final totalUnidades = _items.fold<double>(
      0,
      (sum, item) => sum + item.stockActual,
    );
    final valorTotal = _items.fold<double>(
      0,
      (sum, item) => sum + item.valorTotal,
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: canAjustar
          ? FloatingActionButton.extended(
              onPressed: () => _openAjuste(),
              icon: const Icon(Icons.tune_rounded),
              label: const Text('Ajuste manual'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Card(
              color: Theme.of(context).colorScheme.primary,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _SummaryMetric(
                            label: 'Productos',
                            value: '${_items.length}',
                          ),
                        ),
                        Expanded(
                          child: _SummaryMetric(
                            label: 'Unidades',
                            value: formatQuantity(totalUnidades),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: _SummaryMetric(
                            label: 'Valor estimado',
                            value: formatCurrency(valorTotal),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.18),
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 36),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        onPressed: () => _openMovimientos(),
                        icon: const Icon(Icons.history_rounded, size: 18),
                        label: const Text('Ver movimientos'),
                      ),
                    ),
                  ],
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
                      _loadStock();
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
                        _loadStock();
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
            child: Row(
              children: [
                Text(
                  'Solo con stock disponible',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const Spacer(),
                Switch(
                  value: _soloConStock,
                  onChanged: (value) {
                    setState(() => _soloConStock = value);
                    _loadStock();
                  },
                ),
              ],
            ),
          ),
          Expanded(child: _buildBody(canAjustar)),
        ],
      ),
    );
  }

  Widget _buildBody(bool canAjustar) {
    if (_isLoading) {
      return const LoadingView(message: 'Cargando inventario actual...');
    }

    if (_errorMessage != null) {
      return ErrorStateView(
        message: _errorMessage!,
        onRetry: _loadStock,
      );
    }

    return RefreshIndicator(
      onRefresh: _loadStock,
      child: _items.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [
                SizedBox(height: 60),
                EmptyStateView(
                  icon: Icons.warehouse_outlined,
                  title: 'Sin existencias para mostrar',
                  subtitle:
                      'Ajusta los filtros o registra un lote de producción.',
                ),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
              itemCount: _items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final item = _items[index];
                final hasStock = item.stockActual > 0;
                final stockColor = hasStock
                    ? const Color(0xFF2E6B3E)
                    : const Color(0xFFB36B15);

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
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.nombre,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${item.presentacion} · ${formatCurrency(item.precioUnitario)} c/u',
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
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: stockColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    formatQuantity(item.stockActual),
                                    style: TextStyle(
                                      color: stockColor,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    'stock',
                                    style: TextStyle(
                                      color: stockColor,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            TipoPanelaBadge(tipo: item.tipo),
                            Text(
                              'Actualizado: ${formatDateTime(item.actualizadoEn)}',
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
                        const Divider(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton.icon(
                              onPressed: () => _openMovimientos(
                                panelaId: item.id,
                                panelaNombre: item.nombre,
                              ),
                              icon: const Icon(Icons.history_rounded, size: 18),
                              label: const Text('Movimientos'),
                            ),
                            if (canAjustar) ...[
                              const SizedBox(width: 8),
                              OutlinedButton.icon(
                                onPressed: () => _openAjuste(panelaId: item.id),
                                icon: const Icon(Icons.tune_rounded, size: 18),
                                label: const Text('Ajustar'),
                              ),
                            ],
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

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.78),
            fontSize: 11.5,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}
