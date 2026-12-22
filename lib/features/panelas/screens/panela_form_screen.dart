import 'package:flutter/material.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/parsers.dart';
import '../../../core/widgets/app_feedback.dart';
import '../models/panela.dart';
import '../models/tipo_panela.dart';

/// Formulario para crear o editar una panela (`ADMIN`, `JEFE_PRODUCCION`).
///
/// Por regla de negocio del backend, **no permite editar `stock_actual`**.
class PanelaFormScreen extends StatefulWidget {
  const PanelaFormScreen({super.key, this.panela});

  final Panela? panela;

  @override
  State<PanelaFormScreen> createState() => _PanelaFormScreenState();
}

class _PanelaFormScreenState extends State<PanelaFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nombreController;
  late final TextEditingController _presentacionController;
  late final TextEditingController _precioController;
  late final TextEditingController _descripcionController;

  late TipoPanela _tipo;
  bool _isSubmitting = false;

  bool get _isEditing => widget.panela != null;

  @override
  void initState() {
    super.initState();
    final panela = widget.panela;
    _nombreController = TextEditingController(text: panela?.nombre ?? '');
    _presentacionController =
        TextEditingController(text: panela?.presentacion ?? '');
    _precioController = TextEditingController(
      text: panela != null ? formatDecimalForApi(panela.precioUnitario) : '',
    );
    _descripcionController =
        TextEditingController(text: panela?.descripcion ?? '');
    _tipo = panela?.tipo ?? TipoPanela.bloque;
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _presentacionController.dispose();
    _precioController.dispose();
    _descripcionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final precio = tryParseDecimal(_precioController.text);
    if (precio == null || precio <= 0) {
      showErrorSnackBar(context, 'Ingresa un precio unitario mayor a 0.');
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final service = AppScope.of(context).panelaService;
      if (_isEditing) {
        final request = UpdatePanelaRequest(
          nombre: _nombreController.text,
          tipo: _tipo,
          presentacion: _presentacionController.text,
          precioUnitario: precio,
          descripcion: _descripcionController.text,
        );
        await service.actualizar(widget.panela!.id, request);
        if (!mounted) return;
        showSuccessSnackBar(context, 'Panela actualizada correctamente.');
      } else {
        final request = CreatePanelaRequest(
          nombre: _nombreController.text,
          tipo: _tipo,
          presentacion: _presentacionController.text,
          precioUnitario: precio,
          descripcion: _descripcionController.text,
        );
        await service.crear(request);
        if (!mounted) return;
        showSuccessSnackBar(context, 'Panela creada con stock inicial 0.');
      }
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
      appBar: AppBar(
        title: Text(_isEditing ? 'Editar panela' : 'Nueva panela'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_isEditing) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: colorScheme.secondary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: colorScheme.secondary.withValues(alpha: 0.28),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.inventory_2_outlined,
                          color: colorScheme.secondary,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Stock actual: ${formatQuantity(widget.panela!.stockActual)} unidades',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'El stock no se edita aquí; se actualiza al registrar producción o mediante ajustes de inventario.',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
                TextFormField(
                  controller: _nombreController,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Nombre',
                    hintText: 'Ej. Panela bloque especial',
                    prefixIcon: Icon(Icons.label_outline_rounded),
                  ),
                  validator: (value) {
                    final text = value?.trim() ?? '';
                    if (text.length < 2) {
                      return 'Ingresa un nombre válido (mínimo 2 caracteres).';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<TipoPanela>(
                  initialValue: _tipo,
                  decoration: const InputDecoration(
                    labelText: 'Tipo de panela',
                    prefixIcon: Icon(Icons.category_outlined),
                  ),
                  items: TipoPanela.values
                      .map(
                        (tipo) => DropdownMenuItem(
                          value: tipo,
                          child: Text(tipo.label),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _tipo = value);
                    }
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _presentacionController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Presentación',
                    hintText: 'Ej. 500g, 1kg, botella 350ml',
                    prefixIcon: Icon(Icons.scale_outlined),
                  ),
                  validator: (value) {
                    if ((value?.trim() ?? '').isEmpty) {
                      return 'Ingresa la presentación del producto.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _precioController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Precio unitario (COP)',
                    hintText: 'Ej. 4800.00',
                    prefixIcon: Icon(Icons.attach_money_rounded),
                  ),
                  validator: (value) {
                    final parsed = tryParseDecimal(value);
                    if (parsed == null || parsed <= 0) {
                      return 'Ingresa un precio mayor a 0.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _descripcionController,
                  maxLines: 3,
                  maxLength: 300,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Descripción (opcional)',
                    hintText: 'Características del producto o empaque...',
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
                      : const Icon(Icons.save_outlined),
                  label: Text(
                    _isEditing ? 'Guardar cambios' : 'Crear panela',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
