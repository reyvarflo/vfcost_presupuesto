import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vfcost_presupuesto/data/sample_projects.dart';
import 'package:vfcost_presupuesto/models/formula_polinomica.dart';
import 'package:vfcost_presupuesto/models/resource.dart';
import 'package:vfcost_presupuesto/services/delphin_json_service.dart';
import 'package:vfcost_presupuesto/services/formula_service.dart';
import 'package:vfcost_presupuesto/services/insumos_service.dart';
import 'package:vfcost_presupuesto/services/storage_service.dart';

Map<String, dynamic> _partidaDelphin(String item, double metrado) => {
      'item': item,
      'descripcion': 'TARRAJEO $item',
      'unidad': 'm2',
      'metrado': metrado,
      'apu': {
        'rendimiento': 10.0,
        'recursos': [
          {'tipo': 'MANO DE OBRA', 'codigo': '0101', 'descripcion': 'OPERARIO', 'unidad': 'hh', 'cuadrilla': 1.0, 'cantidad': 0.8, 'precio': 25.0},
          {'tipo': 'MANO DE OBRA', 'codigo': '0102', 'descripcion': 'PEON', 'unidad': 'hh', 'cuadrilla': 1.0, 'cantidad': 0.8, 'precio': 18.0},
          {'tipo': 'MATERIAL', 'codigo': '0201', 'descripcion': 'CEMENTO PORTLAND TIPO I', 'unidad': 'bol', 'cantidad': 0.2, 'precio': 30.0, 'indice_unificado': 21},
          {'tipo': 'EQUIPO', 'codigo': '0301', 'descripcion': 'HERRAMIENTAS MANUALES', 'unidad': '%mo', 'cantidad': 3.0, 'precio': 34.4},
        ],
      },
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Importación Delphin JSON', () {
    final p = DelphinJsonService.importDelphinJson({
      'proyecto': {'nombre': 'PRUEBA', 'jornada': 8.0},
      'partidas': [_partidaDelphin('01.01', 10), _partidaDelphin('01.02', 5)],
    })!;
    final partida = p.subpresupuestos.first.partidas.firstWhere((x) => !x.isTitle);

    test('%mo se importa como porcentaje de la mano de obra, no como cantidad × precio', () {
      final herr = partida.apuItems.firstWhere((a) => a.unit == '%mo');
      expect(herr.isPercentageOfMO, isTrue);
      expect(herr.percentageValue, 3.0);
      expect(herr.unifiedIndex, 37);

      final mo = partida.subtotalMO; // 0.8×25 + 0.8×18 = 34.40
      expect(mo, closeTo(34.40, 1e-9));
      expect(herr.calculateParcial(subtotalMO: mo), closeTo(1.03, 1e-9)); // 3% de 34.40 = 1.032 -> 1.03
      // PU = 34.40 MO + 6.00 cemento + 1.03 herramientas (antes daba 103.20 por herramientas)
      expect(partida.calculateUnitPrice(), closeTo(41.43, 1e-9));
    });

    test('mano de obra sin IU recibe IU 47', () {
      final operario = partida.apuItems.firstWhere((a) => a.resourceDescription == 'OPERARIO');
      expect(operario.type, ResourceType.manoDeObra);
      expect(operario.unifiedIndex, 47);
    });

    test('el mismo insumo en varias partidas se consolida en una sola fila', () {
      final insumos = InsumosService.consolidar(p.subpresupuestos);
      final cemento = insumos.where((i) => i.descripcion == 'CEMENTO PORTLAND TIPO I').toList();
      expect(cemento.length, 1);
      expect(cemento.first.cantidad, closeTo(0.2 * 15, 1e-9));
      expect(insumos.where((i) => i.descripcion == 'HERRAMIENTAS MANUALES').length, 1);
    });
  });

  group('Reajuste K', () {
    const f = FormulaPolinomica(monomios: [
      Monomio(monomioNumber: 1, symbol: 'M', coeficiente: 0.6, submonomios: [
        Submonomio(unifiedIndex: 47, description: 'MO', factor: 1.0),
      ]),
      Monomio(monomioNumber: 2, symbol: 'C', coeficiente: 0.4, submonomios: [
        Submonomio(unifiedIndex: 21, description: 'Cemento', factor: 1.0),
      ]),
    ]);

    test('con Io e Ir cargados K refleja la variación de índices', () {
      final k = FormulaService.calcularK(f, {47: 500.0, 21: 400.0}, {47: 550.0, 21: 400.0});
      expect(k, closeTo(1.060, 1e-9)); // 0.6×1.10 + 0.4×1.00
      expect(FormulaService.indicesFaltantes(f, {47: 500.0, 21: 400.0}, {47: 550.0, 21: 400.0}), isEmpty);
    });

    test('indica qué índices faltan cuando no hay Io', () {
      expect(FormulaService.indicesFaltantes(f, {}, {47: 550.0}), [21, 47]);
    });
  });

  group('Carga de proyectos guardados', () {
    test('un proyecto dañado no borra los demás y queda respaldado', () async {
      final bueno = SampleProjects.getSamplePresupuesto().toJson();
      SharedPreferences.setMockInitialValues({
        'vfcost_presupuestos_v1': jsonEncode([
          bueno,
          {'id': 'roto'}, // le faltan campos obligatorios
        ]),
      });

      final list = await StorageService.loadPresupuestos();
      expect(list.length, 1);
      expect(list.first.id, bueno['id']);
      expect(await StorageService.listarRespaldosDanados(), hasLength(1));
    });

    test('si todo el archivo está dañado se respalda antes de cargar el ejemplo', () async {
      SharedPreferences.setMockInitialValues({'vfcost_presupuestos_v1': '{no es json'});
      final list = await StorageService.loadPresupuestos();
      expect(list, hasLength(1));
      final respaldos = await StorageService.listarRespaldosDanados();
      expect(respaldos, hasLength(1));
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(respaldos.first), '{no es json');
    });
  });
}
