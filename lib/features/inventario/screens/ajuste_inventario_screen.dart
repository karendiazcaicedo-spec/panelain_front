import 'package:flutter/material.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/parsers.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/state_views.dart';
import '../models/inventario_item.dart';
import '../models/movimiento_inventario.dart';
import '../models/tipo_movimiento.dart';

/// Formulario de ajuste manual (`POST /api/v1/inventario/ajustes`).
///
/// Solo disponible para `ADMIN` y `JEFE_PRODUCCION`.
class AjusteInventarioScreen extends StatefulWidget {
  const AjusteInventarioScreen({super.key, this.initialPanelaId});

  final int? initialPanelaId;

  @override
  State<AjusteInventarioScreen> createState() => _AjusteInventarioScreenState();
}

class _AjusteInventarioScreenState extends State<AjusteInventarioScreen> {
  final _formKey = GlobalKey<FormState>();
  final _cantidadController = TextEditingController();
  final _motivoController = TextEditingController();

  List<InventarioItem> _items = const [];
  int? _selectedPanelaId;
  TipoAjuste _tipo = TipoAjuste.ajusteEntrada;

  bool _isLoading = true;
  String? _loadError;
  bool _isSubmitting = false;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _loadStock();
    }
  }

  @override
  void dispose() {
    _cantidadController.dispose();
    _motivoController.dispose();
    super.dispose();
  }

  InventarioItem? get _selectedItem {
    if (_selectedPanelaId == null) return null;
    for (final item in _items) {
      if (item.id == _selectedPanelaId) return item;
    }
    return null;
  }

  Future<void> _loadStock() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final list = await AppScope.of(context).inventarioService.obtenerStock();
      if (!mounted) return;
      int? initialId;
      if (widget.initialPanelaId != null &&
          list.any((item) => item.id == widget.initialPanelaId)) {
        initialId = widget.initialPanelaId;
      } else if (list.isNotEmpty) {
        initialId = list.first.id;
      }
      setState(() {
        _items = list;
        _selectedPanelaId = initialId;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e.message;
        _isLoading = false;
      });
    }
  }

  Future<void> _showInsufficientStockDialog(String message) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: Icon(
          Icons.warning_amber_rounded,
          color: Theme.of(dialogContext).colorScheme.error,
          size: 36,
        ),
        title: const Text('Stock insuficiente'),
        content: Text(message),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 42)),
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Entendido'),
          ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedPanelaId == null) {
      showErrorSnackBar(context, 'Selecciona una panela.');
      return;
    }

    final cantidad = tryParseDecimal(_cantidadController.text);
    if (cantidad == null || cantidad <= 0) {
      showErrorSnackBar(context, 'La cantidad debe ser mayor a 0.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _isSubmitting = true);

    try {
      final request = AjusteInventarioRequest(
        panelaId: _selectedPanelaId!,
        tipo: _tipo,
        cantidad: cantidad,
        motivo: _motivoController.text,
      );
      final mov =
          await AppScope.of(context).inventarioService.registrarAjuste(request);
      if (!mounted) return;
      showSuccessSnackBar(
        context,
        'Ajuste aplicado: ${formatQuantity(mov.stockAnterior)} → ${formatQuantity(mov.stockNuevo)}.',
      );
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.isConflict) {
        await _showInsufficientStockDialog(e.message);
      } else {
        showErrorSnackBar(context, e.message);
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedItem = _selectedItem;
    final parsedCantidad = tryParseDecimal(_cantidadController.text);
    final double? projectedStock = (selectedItem != null &&
            parsedCantidad != null &&
            parsedCantidad > 0)
        ? (_tipo == TipoAjuste.ajusteEntrada
            ? selectedItem.stockActual + parsedCantidad
            : selectedItem.stockActual - parsedCantidad)
        : null;
    final wouldBeNegative = projectedStock != null && projectedStock < 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Ajuste manual')),
      body: SafeArea(
        child: _isLoading
            ? const LoadingView(message: 'Cargando panelas activas...')
            : _loadError != null
                ? ErrorStateView(message: _loadError!, onRetry: _loadStock)
                : _items.isEmpty
                    ? const EmptyStateView(
                        icon: Icons.inventory_2_outlined,
                        title: 'Sin panelas activas',
                        subtitle:
                            'No hay panelas activas disponibles para ajustar.',
                      )
                    : SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              DropdownButtonFormField<int>(
                                key: ValueKey(_selectedPanelaId),
                                initialValue: _selectedPanelaId,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Panela',
                                  prefixIcon: Icon(Icons.inventory_2_outlined),
                                ),
                                items: _items
                                    .map(
                                      (item) => DropdownMenuItem<int>(
                                        value: item.id,
                                        child: Text(
                                          '${item.nombre} · ${item.presentacion} (Stock: ${formatQuantity(item.stockActual)})',
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) {
                                  setState(() => _selectedPanelaId = value);
                                },
                              ),
                              const SizedBox(height: 18),
                              Text(
                                'Tipo de ajuste',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelLarge
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 8),
                              SegmentedButton<TipoAjuste>(
                                segments: const [
                                  ButtonSegment<TipoAjuste>(
                                    value: TipoAjuste.ajusteEntrada,
                                    label: Text('Entrada (+)'),
                                    icon: Icon(Icons.add_circle_outline),
                                  ),
                                  ButtonSegment<TipoAjuste>(
                                    value: TipoAjuste.ajusteSalida,
                                    label: Text('Salida (-)'),
                                    icon: Icon(Icons.remove_circle_outline),
                                  ),
                                ],
                                selected: {_tipo},
                                onSelectionChanged: (selection) {
                                  setState(() => _tipo = selection.first);
                                },
                              ),
                              const SizedBox(height: 18),
                              TextFormField(
                                controller: _cantidadController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                textInputAction: TextInputAction.next,
                                onChanged: (_) => setState(() {}),
                                decoration: const InputDecoration(
                                  labelText: 'Cantidad',
                                  hintText: 'Ej. 5.00',
                                  prefixIcon: Icon(Icons.numbers_rounded),
                                ),
                                validator: (value) {
                                  final parsed = tryParseDecimal(value);
                                  if (parsed == null || parsed <= 0) {
                                    return 'Ingresa una cantidad mayor a 0.';
                                  }
                                  return null;
                                },
                              ),
                              if (selectedItem != null &&
                                  projectedStock != null) ...[
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: (wouldBeNegative
                                            ? Theme.of(context)
                                                .colorScheme
                                                .error
                                            : const Color(0xFF2E6B3E))
                                        .withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: (wouldBeNegative
                                              ? Theme.of(context)
                                                  .colorScheme
                                                  .error
                                              : const Color(0xFF2E6B3E))
                                          .withValues(alpha: 0.3),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        wouldBeNegative
                                            ? Icons.warning_amber_rounded
                                            : Icons.calculate_outlined,
                                        color: wouldBeNegative
                                            ? Theme.of(context)
                                                .colorScheme
                                                .error
                                            : const Color(0xFF2E6B3E),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          wouldBeNegative
                                              ? 'Atención: el stock quedaría en ${formatQuantity(projectedStock)}. El servidor rechazará salidas que dejen el stock negativo.'
                                              : 'Stock proyectado: ${formatQuantity(selectedItem.stockActual)} → ${formatQuantity(projectedStock)}',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                fontWeight: FontWeight.w600,
                                                color: wouldBeNegative
                                                    ? Theme.of(context)
                                                        .colorScheme
                                                        .error
                                                    : const Color(0xFF2E6B3E),
                                              ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              const SizedBox(height: 18),
                              TextFormField(
                                controller: _motivoController,
                                maxLines: 3,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                decoration: const InputDecoration(
                                  labelText: 'Motivo (obligatorio)',
                                  hintText: 'Ej. Empaques dañados en bodega',
                                  helperText: 'Mínimo 3 caracteres',
                                  alignLabelWithHint: true,
                                ),
                                validator: (value) {
                                  if ((value?.trim() ?? '').length < 3) {
                                    return 'El motivo debe tener al menos 3 caracteres.';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 24),
                              FilledButton.icon(
                                onPressed: _isSubmitting ? null : _submit,
                                icon: _isSubmitting
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(Icons.check_rounded),
                                label: const Text('Aplicar ajuste'),
                              ),
                            ],
                          ),
                        ),
                      ),
      ),
    );
  }
}
