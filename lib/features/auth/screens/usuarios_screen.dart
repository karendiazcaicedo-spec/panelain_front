import 'package:flutter/material.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/parsers.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_badges.dart';
import '../models/rol_usuario.dart';
import '../models/usuario.dart';

/// Gestión de usuarios y roles (`ADMIN`, `RF6.2`).
class UsuariosScreen extends StatefulWidget {
  const UsuariosScreen({super.key});

  @override
  State<UsuariosScreen> createState() => _UsuariosScreenState();
}

class _UsuariosScreenState extends State<UsuariosScreen> {
  final _searchController = TextEditingController();

  List<Usuario> _usuarios = const [];
  RolUsuario? _filtroRol;
  bool _isLoading = true;
  String? _errorMessage;
  int? _updatingUserId;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _loadUsuarios();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadUsuarios() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final list = await AppScope.of(context).authService.getUsuarios();
      if (!mounted) return;
      setState(() {
        _usuarios = list;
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

  List<Usuario> get _filteredUsuarios {
    final query = _searchController.text.trim().toLowerCase();
    return _usuarios.where((usuario) {
      if (_filtroRol != null && usuario.rol != _filtroRol) {
        return false;
      }
      if (query.isEmpty) return true;
      return usuario.nombre.toLowerCase().contains(query) ||
          usuario.correo.toLowerCase().contains(query);
    }).toList();
  }

  Future<void> _cambiarRol(Usuario usuario, RolUsuario nuevoRol) async {
    if (usuario.rol == nuevoRol) return;

    final confirmed = await showConfirmDialog(
      context: context,
      title: 'Cambiar rol',
      content:
          '¿Deseas cambiar el rol de ${usuario.nombre} de ${usuario.rol.label} a ${nuevoRol.label}?',
      confirmLabel: 'Cambiar rol',
    );
    if (!confirmed || !mounted) return;

    setState(() => _updatingUserId = usuario.id);
    try {
      final updated = await AppScope.of(context).authService.cambiarRol(
            usuarioId: usuario.id,
            rol: nuevoRol,
          );
      if (!mounted) return;
      setState(() {
        _usuarios = _usuarios
            .map((item) => item.id == updated.id ? updated : item)
            .toList();
      });
      showSuccessSnackBar(
        context,
        'Rol de ${updated.nombre} actualizado a ${updated.rol.label}.',
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      showErrorSnackBar(context, e.message);
    } finally {
      if (mounted) {
        setState(() => _updatingUserId = null);
      }
    }
  }

  Future<void> _cambiarEstado(Usuario usuario, bool nuevoActivo) async {
    final currentUserId = AppScope.of(context).sessionController.currentUser?.id;
    if (!nuevoActivo && usuario.id == currentUserId) {
      showInfoSnackBar(context, 'No puedes desactivar tu propia cuenta.');
      return;
    }

    final confirmed = await showConfirmDialog(
      context: context,
      title: nuevoActivo ? 'Activar usuario' : 'Desactivar usuario',
      content: nuevoActivo
          ? '¿Deseas reactivar la cuenta de ${usuario.nombre}?'
          : '¿Deseas desactivar la cuenta de ${usuario.nombre}? Esto revocará automáticamente todas sus sesiones abiertas.',
      confirmLabel: nuevoActivo ? 'Activar' : 'Desactivar',
      isDestructive: !nuevoActivo,
    );
    if (!confirmed || !mounted) return;

    setState(() => _updatingUserId = usuario.id);
    try {
      final updated = await AppScope.of(context).authService.cambiarEstado(
            usuarioId: usuario.id,
            activo: nuevoActivo,
          );
      if (!mounted) return;
      setState(() {
        _usuarios = _usuarios
            .map((item) => item.id == updated.id ? updated : item)
            .toList();
      });
      showSuccessSnackBar(
        context,
        updated.activo
            ? 'Cuenta de ${updated.nombre} activada.'
            : 'Cuenta de ${updated.nombre} desactivada.',
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      showErrorSnackBar(context, e.message);
    } finally {
      if (mounted) {
        setState(() => _updatingUserId = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = AppScope.of(context).sessionController.currentUser?.id;

    if (_isLoading) {
      return const LoadingView(message: 'Cargando usuarios...');
    }

    if (_errorMessage != null) {
      return ErrorStateView(
        message: _errorMessage!,
        onRetry: _loadUsuarios,
      );
    }

    final filtered = _filteredUsuarios;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Buscar por nombre o correo...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
            ),
          ),
        ),
        SizedBox(
          height: 46,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  label: const Text('Todos'),
                  selected: _filtroRol == null,
                  onSelected: (_) => setState(() => _filtroRol = null),
                ),
              ),
              ...RolUsuario.values.map(
                (rol) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(rol.label),
                    selected: _filtroRol == rol,
                    onSelected: (selected) {
                      setState(() => _filtroRol = selected ? rol : null);
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadUsuarios,
            child: filtered.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: const [
                      SizedBox(height: 60),
                      EmptyStateView(
                        icon: Icons.group_off_outlined,
                        title: 'Sin usuarios para mostrar',
                        subtitle:
                            'Prueba cambiando el filtro de rol o la búsqueda.',
                      ),
                    ],
                  )
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final usuario = filtered[index];
                      final isSelf = usuario.id == currentUserId;
                      final isBusy = _updatingUserId == usuario.id;

                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CircleAvatar(
                                    backgroundColor: Theme.of(context)
                                        .colorScheme
                                        .primary
                                        .withValues(alpha: 0.12),
                                    child: Text(
                                      usuario.nombre.isNotEmpty
                                          ? usuario.nombre[0].toUpperCase()
                                          : '?',
                                      style: TextStyle(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          isSelf
                                              ? '${usuario.nombre} (Tú)'
                                              : usuario.nombre,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleSmall
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          usuario.correo,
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
                                  if (isBusy)
                                    const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  else
                                    Tooltip(
                                      message: isSelf
                                          ? 'No puedes desactivar tu propia cuenta'
                                          : (usuario.activo
                                              ? 'Desactivar cuenta'
                                              : 'Activar cuenta'),
                                      child: Switch(
                                        value: usuario.activo,
                                        onChanged: isSelf
                                            ? null
                                            : (value) =>
                                                _cambiarEstado(usuario, value),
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
                                  RoleBadge(rol: usuario.rol),
                                  ActivoBadge(
                                    activo: usuario.activo,
                                    activeLabel: 'Activo',
                                    inactiveLabel: 'Inactivo',
                                  ),
                                  Text(
                                    'Alta: ${formatDate(usuario.creadoEn)}',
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
                              Align(
                                alignment: Alignment.centerRight,
                                child: PopupMenuButton<RolUsuario>(
                                  enabled: !isBusy,
                                  initialValue: usuario.rol,
                                  onSelected: (rol) =>
                                      _cambiarRol(usuario, rol),
                                  itemBuilder: (context) => RolUsuario.values
                                      .map(
                                        (rol) => PopupMenuItem(
                                          value: rol,
                                          child: Row(
                                            children: [
                                              Icon(
                                                rol == usuario.rol
                                                    ? Icons.check_rounded
                                                    : Icons.person_outline,
                                                size: 18,
                                              ),
                                              const SizedBox(width: 8),
                                              Text(rol.label),
                                            ],
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  child: IgnorePointer(
                                    child: OutlinedButton.icon(
                                      onPressed: () {},
                                      icon: const Icon(
                                        Icons.admin_panel_settings_outlined,
                                        size: 18,
                                      ),
                                      label: const Text('Cambiar rol'),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}
