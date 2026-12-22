import 'package:flutter/material.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/parsers.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/state_views.dart';
import '../../panelas/models/panela.dart';
import '../models/produccion.dart';

/// Formulario para registrar un lote de producción (`POST /api/v1/produccion`).
///
/// Cada registro suma automáticamente `cantidad` al inventario en una única
/// transacción de base de datos.
class ProduccionFormScreen extends StatefulWidget {
  const ProduccionFormScreen({super.key});

  @override
  State<ProduccionFormScreen> createState() => _ProduccionFormScreenState();
}

class _ProduccionFormScreenState extends State<ProduccionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _loteController = TextEditingController();
  final _cantidadController = TextEditingController();
  final _observacionesController = TextEditingController();

  List<Panela> _panelas = const [];
  int? _selectedPanelaId;
  DateTime _fecha = DateTime.now();

  bool _isLoadingPanelas = true;
  String? _loadError;
  bool _isSubmitting = false;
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
    _loteController.dispose();
    _cantidadController.dispose();
    _observacionesController.dispose();
    super.dispose();
  }

  Future<void> _loadPanelas() async {
    setState(() {
      _isLoadingPanelas = true;
      _loadError = null;
    });
    try {
      final list = await AppScope.of(context)
          .panelaService
          .listar(incluirInactivas: false);
      if (!mounted) return;
      setState(() {
        _panelas = list;
        _selectedPanelaId = list.isNotEmpty ? list.first.id : null;
        _isLoadingPanelas = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e.message;
        _isLoadingPanelas = false;
      });
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _fecha,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 1),
    );
    if (picked != null && mounted) {
      setState(() => _fecha = picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedPanelaId == null) {
      showErrorSnackBar(context, 'Selecciona una panela activa.');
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
      final request = RegistrarProduccionRequest(
        panelaId: _selectedPanelaId!,
        lote: _loteController.text,
        fecha: _fecha,
        cantidad: cantidad,
        observaciones: _observacionesController.text,
      );
      final created =
          await AppScope.of(context).produccionService.registrar(request);
      if (!mounted) return;
      showSuccessSnackBar(
        context,
        'Lote ${created.lote} registrado. +${formatQuantity(created.cantidad)} sumados al inventario.',
      );
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      showErrorSnackBar(context, e.message);
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Registrar lote')),
      body: SafeArea(
        child: _isLoadingPanelas
            ? const LoadingView(message: 'Cargando panelas activas...')
            : _loadError != null
                ? ErrorStateView(
                    message: _loadError!,
                    onRetry: _loadPanelas,
                  )
                : _panelas.isEmpty
                    ? const EmptyStateView(
                        icon: Icons.inventory_2_outlined,
                        title: 'No hay panelas activas',
                        subtitle:
                            'Necesitas al menos una panela activa en el catálogo para registrar producción.',
                      )
                    : SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF2E6B3E)
                                      .withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: const Color(0xFF2E6B3E)
                                        .withValues(alpha: 0.25),
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(
                                      Icons.sync_alt_rounded,
                                      color: Color(0xFF2E6B3E),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        'Al guardar este lote, la cantidad se sumará automáticamente al inventario en una transacción atómica.',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 20),
                              DropdownButtonFormField<int>(
                                key: ValueKey(_selectedPanelaId),
                                initialValue: _selectedPanelaId,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Panela producida',
                                  prefixIcon: Icon(Icons.inventory_2_outlined),
                                ),
                                items: _panelas
                                    .map(
                                      (panela) => DropdownMenuItem<int>(
                                        value: panela.id,
                                        child: Text(
                                          '${panela.nombre} · ${panela.presentacion} (${panela.tipo.label})',
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) {
                                  setState(() => _selectedPanelaId = value);
                                },
                                validator: (value) => value == null
                                    ? 'Selecciona una panela.'
                                    : null,
                              ),
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _loteController,
                                textCapitalization:
                                    TextCapitalization.characters,
                                textInputAction: TextInputAction.next,
                                decoration: const InputDecoration(
                                  labelText: 'Código de lote',
                                  hintText: 'Ej. LOTE-2026-001',
                                  prefixIcon: Icon(Icons.qr_code_2_rounded),
                                ),
                                validator: (value) {
                                  if ((value?.trim() ?? '').isEmpty) {
                                    return 'Ingresa el código del lote.';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),
                              InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: _pickDate,
                                child: InputDecorator(
                                  decoration: InputDecoration(
                                    labelText: 'Fecha de producción',
                                    helperText:
                                        'Se envía en formato YYYY-MM-DD (${toApiDate(_fecha)})',
                                    prefixIcon: const Icon(
                                      Icons.calendar_today_outlined,
                                    ),
                                    suffixIcon: Icon(
                                      Icons.edit_calendar_outlined,
                                      color: colorScheme.primary,
                                    ),
                                  ),
                                  child: Text(
                                    formatDate(_fecha),
                                    style:
                                        Theme.of(context).textTheme.bodyLarge,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _cantidadController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                textInputAction: TextInputAction.next,
                                decoration: const InputDecoration(
                                  labelText: 'Cantidad producida',
                                  hintText: 'Ej. 120.00',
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
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _observacionesController,
                                maxLines: 3,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                decoration: const InputDecoration(
                                  labelText: 'Observaciones (opcional)',
                                  hintText: 'Ej. Molienda de la mañana',
                                  alignLabelWithHint: true,
                                ),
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
                                    : const Icon(Icons.factory_outlined),
                                label: const Text('Registrar lote'),
                              ),
                            ],
                          ),
                        ),
                      ),
      ),
    );
  }
}
