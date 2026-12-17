import 'dart:math' as math;

/// Redondeo estilo S10 / Delphin para presupuestos de obra en Perú:
/// - Aportes (cantidades del APU): 4 decimales.
/// - Precios, parciales, metrados, costo directo y pie de presupuesto: 2 decimales.
/// Así el presupuesto cuadra al céntimo con lo que se imprime en el expediente.
class Redondeo {
  static const int decimalesCantidad = 4;
  static const int decimalesMonto = 2;

  /// Redondea a [decimales] con medio hacia arriba (lejos de cero).
  /// Limpia antes el ruido binario (1.005 × 100 = 100.4999…) para que 1.005 → 1.01.
  static double a(double v, int decimales) {
    if (v.isNaN || v.isInfinite) return 0.0;
    final f = math.pow(10, decimales).toDouble();
    final escalado = double.parse((v * f).toStringAsPrecision(15));
    final r = escalado >= 0 ? (escalado + 0.5).floorToDouble() : -((-escalado + 0.5).floorToDouble());
    return r / f;
  }

  /// Montos (S/): 2 decimales.
  static double monto(double v) => a(v, decimalesMonto);

  /// Aportes / cantidades del APU: 4 decimales.
  static double cantidad(double v) => a(v, decimalesCantidad);

  /// Metrados: 2 decimales.
  static double metrado(double v) => a(v, decimalesMonto);
}
