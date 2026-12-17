import 'package:flutter_test/flutter_test.dart';
import 'package:vfcost_presupuesto/data/sample_projects.dart';
import 'package:vfcost_presupuesto/models/apu_item.dart';
import 'package:vfcost_presupuesto/models/partida.dart';
import 'package:vfcost_presupuesto/models/pie_presupuesto.dart';
import 'package:vfcost_presupuesto/models/resource.dart';
import 'package:vfcost_presupuesto/utils/redondeo.dart';

bool _esCentimo(double v) => (v * 100 - (v * 100).roundToDouble()).abs() < 1e-6;

void main() {
  group('Redondeo', () {
    test('medio hacia arriba sin ruido binario', () {
      expect(Redondeo.monto(1.005), 1.01);
      expect(Redondeo.monto(2.675), 2.68);
      expect(Redondeo.monto(1.004999), 1.0);
      expect(Redondeo.monto(-1.005), -1.01);
      expect(Redondeo.cantidad(0.88888888), 0.8889);
      expect(Redondeo.cantidad(1 * 8 / 6), 1.3333);
      expect(Redondeo.monto(double.nan), 0.0);
    });
  });

  group('APU y partida estilo S10', () {
    final partida = Partida(
      id: 'p',
      itemNumber: '01.01',
      description: 'MURO DE LADRILLO',
      unit: 'm2',
      metrado: 123.456,
      rendimiento: 6.0,
      apuItems: const [
        ApuItem(id: 'a', resourceId: 'op', resourceCode: '01', resourceDescription: 'OPERARIO', unit: 'hh', type: ResourceType.manoDeObra, cuadrilla: 1.0, precioUnitario: 26.47),
        ApuItem(id: 'b', resourceId: 'pe', resourceCode: '02', resourceDescription: 'PEON', unit: 'hh', type: ResourceType.manoDeObra, cuadrilla: 0.5, precioUnitario: 19.09),
        ApuItem(id: 'c', resourceId: 'la', resourceCode: '03', resourceDescription: 'LADRILLO', unit: 'und', type: ResourceType.material, cantidad: 39.0, desperdicio: 5.0, precioUnitario: 0.85),
        ApuItem(id: 'd', resourceId: 'he', resourceCode: '04', resourceDescription: 'HERRAMIENTAS', unit: '%mo', type: ResourceType.equipo, isPercentageOfMO: true, percentageValue: 3.0, precioUnitario: 0),
      ],
    ).recalculateWithJornada(8.0);

    test('aportes a 4 decimales; parciales, PU y parcial de partida a 2', () {
      final op = partida.apuItems.firstWhere((a) => a.resourceId == 'op');
      final pe = partida.apuItems.firstWhere((a) => a.resourceId == 'pe');
      expect(op.cantidad, 1.3333); // 1 × 8 / 6
      expect(pe.cantidad, 0.6667); // 0.5 × 8 / 6
      expect(op.calculateParcial(), 35.29); // 1.3333 × 26.47 = 35.2924
      expect(pe.calculateParcial(), 12.73); // 0.6667 × 19.09 = 12.7273
      expect(partida.subtotalMO, 48.02);
      final ladrillo = partida.apuItems.firstWhere((a) => a.resourceId == 'la');
      expect(ladrillo.cantidadConDesperdicio, 40.95);
      expect(ladrillo.calculateParcial(), 34.81); // 40.95 × 0.85 = 34.8075
      final herr = partida.apuItems.firstWhere((a) => a.resourceId == 'he');
      expect(herr.calculateParcial(subtotalMO: partida.subtotalMO), 1.44); // 3% × 48.02 = 1.4406

      // PU = suma de parciales redondeados
      expect(partida.precioUnitario, 84.27);
      // Metrado a 2 decimales y parcial = metrado × PU redondeado
      expect(partida.metrado, 123.46);
      expect(partida.costoParcial, Redondeo.monto(123.46 * 84.27));
    });
  });

  group('Pie de presupuesto', () {
    test('cada línea al céntimo y los totales son la suma exacta de las líneas', () {
      const pie = PiePresupuesto(porcentajeGGFijos: 3.333, porcentajeGGVariables: 7.777, porcentajeUtilidad: 8.123);
      const cd = 987654.321;
      final ggf = pie.calcularGGFijos(cd);
      final ggv = pie.calcularGGVariables(cd);
      final ut = pie.calcularUtilidad(cd);
      final sub = pie.calcularSubtotal(cd);
      final igv = pie.calcularIGV(cd);
      final total = pie.calcularTotalPresupuesto(cd);

      for (final v in [ggf, ggv, ut, sub, igv, total]) {
        expect(_esCentimo(v), isTrue, reason: '$v no está a 2 decimales');
      }
      expect(pie.calcularGGTotal(cd), closeTo(ggf + ggv, 1e-9));
      expect(sub, closeTo(Redondeo.monto(cd) + ggf + ggv + ut, 1e-6));
      expect(total, closeTo(sub + igv, 1e-6));
    });

    test('el presupuesto de ejemplo cuadra al céntimo', () {
      final p = SampleProjects.getSamplePresupuesto().processAll();
      for (final sub in p.subpresupuestos) {
        final suma = sub.partidas.where((x) => !x.isTitle).fold(0.0, (s, x) => s + x.costoParcial);
        expect(sub.costoDirecto, closeTo(suma, 1e-6));
        for (final x in sub.partidas) {
          expect(_esCentimo(x.costoParcial), isTrue, reason: '${x.itemNumber}: ${x.costoParcial}');
        }
      }
      expect(p.totalPresupuesto, closeTo(p.subtotal + p.igv, 1e-6));
    });
  });
}
