import '../models/apu_item.dart';
import '../models/resource.dart';

/// Utilidades comunes a los importadores (Delphin JSON / SQLite, S10).
class ImportHelpers {
  /// true si la unidad indica un porcentaje de la mano de obra (%MO, % M.O., %mo).
  static bool esUnidadPorcentajeMO(String unidad) {
    final u = unidad.toLowerCase().replaceAll(RegExp(r'[\s.]'), '');
    return u == '%mo' || u == '%manodeobra';
  }

  /// Identificador estable del insumo, para que el mismo recurso usado en
  /// varias partidas se consolide en la relación de insumos.
  static String resourceIdEstable(ResourceType tipo, String codigo, String descripcion, String unidad) {
    final d = descripcion.trim().toUpperCase().replaceAll(RegExp(r'\s+'), ' ');
    return 'imp:${tipo.name}:${codigo.trim()}:$d:${unidad.trim().toLowerCase()}';
  }

  /// Índice unificado por defecto cuando el archivo no lo trae.
  static int iuPorDefecto(ResourceType tipo, {bool porcentajeMO = false}) {
    if (porcentajeMO) return 37; // Herramienta manual
    switch (tipo) {
      case ResourceType.manoDeObra:
        return 47; // Mano de obra inc. leyes sociales
      case ResourceType.equipo:
        return 48; // Maquinaria y equipo nacional
      default:
        return 39;
    }
  }

  /// Construye un ApuItem importado. Si la unidad es %MO, [cantidad] es el
  /// porcentaje (ej. 3.0) y el parcial se calcula sobre la mano de obra,
  /// no como cantidad × precio.
  static ApuItem crearApuItem({
    required String id,
    required ResourceType tipo,
    required String codigo,
    required String descripcion,
    required String unidad,
    required double cuadrilla,
    required double cantidad,
    required double precio,
    int? indiceUnificado,
  }) {
    final esPct = esUnidadPorcentajeMO(unidad);
    // Un %MO no puede ser mano de obra (sería circular): va en equipos/herramientas.
    final tipoFinal = esPct && tipo == ResourceType.manoDeObra ? ResourceType.equipo : tipo;
    final iu = (indiceUnificado != null && indiceUnificado > 0)
        ? indiceUnificado
        : iuPorDefecto(tipoFinal, porcentajeMO: esPct);
    return ApuItem(
      id: id,
      resourceId: resourceIdEstable(tipoFinal, codigo, descripcion, unidad),
      resourceCode: codigo,
      resourceDescription: descripcion,
      type: tipoFinal,
      unit: unidad,
      unifiedIndex: iu,
      cuadrilla: esPct ? 0.0 : cuadrilla,
      cantidad: esPct ? 0.0 : cantidad,
      precioUnitario: esPct ? 0.0 : precio,
      isPercentageOfMO: esPct,
      percentageValue: esPct ? cantidad : 0.0,
    );
  }
}
