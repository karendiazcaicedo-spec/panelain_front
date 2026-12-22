import 'package:flutter/material.dart';

import '../../features/auth/models/rol_usuario.dart';
import '../../features/inventario/models/tipo_movimiento.dart';
import '../../features/panelas/models/tipo_panela.dart';

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.color,
    this.icon,
  });

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// Etiqueta visual para el rol de usuario.
class RoleBadge extends StatelessWidget {
  const RoleBadge({super.key, required this.rol});

  final RolUsuario rol;

  @override
  Widget build(BuildContext context) {
    final color = switch (rol) {
      RolUsuario.admin => const Color(0xFF7A4419),
      RolUsuario.jefeProduccion => const Color(0xFF1D5D8C),
      RolUsuario.operario => const Color(0xFF2E6B3E),
      RolUsuario.vendedor => const Color(0xFFB36B15),
    };
    return _StatusPill(
      label: rol.label,
      color: color,
      icon: Icons.badge_outlined,
    );
  }
}

/// Etiqueta visual para el tipo de panela.
class TipoPanelaBadge extends StatelessWidget {
  const TipoPanelaBadge({super.key, required this.tipo});

  final TipoPanela tipo;

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (tipo) {
      TipoPanela.bloque => (const Color(0xFF7A4419), Icons.crop_square_rounded),
      TipoPanela.pulverizada => (const Color(0xFFB36B15), Icons.grain_rounded),
      TipoPanela.liquida => (const Color(0xFF1D5D8C), Icons.water_drop_outlined),
      TipoPanela.otra => (const Color(0xFF5D534A), Icons.category_outlined),
    };
    return _StatusPill(label: tipo.label, color: color, icon: icon);
  }
}

/// Etiqueta visual para el tipo de movimiento de inventario.
class TipoMovimientoBadge extends StatelessWidget {
  const TipoMovimientoBadge({super.key, required this.tipo});

  final TipoMovimiento tipo;

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (tipo) {
      TipoMovimiento.entradaProduccion => (
          const Color(0xFF2E6B3E),
          Icons.factory_outlined,
        ),
      TipoMovimiento.ajusteEntrada => (
          const Color(0xFF1D5D8C),
          Icons.add_circle_outline_rounded,
        ),
      TipoMovimiento.ajusteSalida => (
          const Color(0xFFB3392B),
          Icons.remove_circle_outline_rounded,
        ),
    };
    return _StatusPill(label: tipo.label, color: color, icon: icon);
  }
}

/// Etiqueta visual para indicar si una entidad está activa o inactiva.
class ActivoBadge extends StatelessWidget {
  const ActivoBadge({
    super.key,
    required this.activo,
    this.activeLabel = 'Activa',
    this.inactiveLabel = 'Inactiva',
  });

  final bool activo;
  final String activeLabel;
  final String inactiveLabel;

  @override
  Widget build(BuildContext context) {
    return _StatusPill(
      label: activo ? activeLabel : inactiveLabel,
      color: activo ? const Color(0xFF2E6B3E) : const Color(0xFF8C3B32),
      icon: activo ? Icons.check_circle_outline : Icons.block_rounded,
    );
  }
}
