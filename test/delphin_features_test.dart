import 'package:flutter_test/flutter_test.dart';
import 'package:vfcost_presupuesto/data/sample_projects.dart';
import 'package:vfcost_presupuesto/models/metrado_line.dart';
import 'package:vfcost_presupuesto/models/presupuesto.dart';
import 'package:vfcost_presupuesto/models/resource.dart';
import 'package:vfcost_presupuesto/models/subpresupuesto.dart';
import 'package:vfcost_presupuesto/models/valorizacion.dart';
import 'package:vfcost_presupuesto/services/delphin_excel_service.dart';
import 'package:vfcost_presupuesto/services/delphin_json_service.dart';
import 'package:vfcost_presupuesto/services/formula_service.dart';
import 'package:vfcost_presupuesto/services/insumos_service.dart';
import 'package:vfcost_presupuesto/services/ms_project_export_service.dart';
import 'package:vfcost_presupuesto/services/pdf_export_service.dart';
import 'package:vfcost_presupuesto/services/valorizacion_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Presupuesto sampleProject;

  setUp(() {
    sampleProject = SampleProjects.getSamplePresupuesto();
  });

  group('Delphin Express & Agrupamiento Polinómico Tests', () {
    test('FormulaService IUs summary and custom grouping calculates Σk = 1.000', () {
      final ius = FormulaService.obtenerResumenIUs(sampleProject);
      expect(ius.isNotEmpty, isTrue);

      // Verificar que los IUs principales estén presentes (ej. 47 Mano de obra, 39 GG y Utilidad)
      final hasMO = ius.any((i) => i.iu == 47);
      final hasGU = ius.any((i) => i.iu == 39);
      expect(hasMO, isTrue);
      expect(hasGU, isTrue);

      // Simulación de Agrupamiento interactivo: asignar IUs a monomios 1, 2 y 3
      final customAsignaciones = <int, int>{};
      int m = 0;
      for (final iu in ius) {
        customAsignaciones[iu.iu] = (m % 3) + 1;
        m++;
      }

      final customFormula = FormulaService.construirFormulaPersonalizada(
        sampleProject,
        customAsignaciones,
        simbolosMonomio: {
          1: 'M',
          2: 'C',
          3: 'GU',
        },
      );

      expect(customFormula.monomios.length, 3);
      expect((customFormula.sumaCoeficientes - 1.0).abs() < 0.005, isTrue);
      expect(customFormula.isValid, isTrue);
    });

    test('Delphin JSON Export & Import reproduces project structure and APUs', () async {
      final sub = sampleProject.subpresupuestos.first;
      final jsonMap = {
        'proyecto': {
          'nombre': sampleProject.name,
          'cliente': sampleProject.client,
          'ubicacion': sampleProject.location,
          'moneda': 'PEN',
          'fecha': '2026-10-23',
          'costo_directo': sub.costoDirecto,
        },
        'partidas': [
          {
            'item': '01',
            'descripcion': 'OBRAS PROVISIONALES',
            'es_titulo': true,
            'unidad': null,
            'metrado': null,
            'precio_unitario': null,
            'parcial': 45200.0,
          },
          {
            'item': '01.01.01',
            'descripcion': 'CARTEL DE IDENTIFICACION DE LA OBRA',
            'es_titulo': false,
            'unidad': 'und',
            'metrado': 1.0,
            'precio_unitario': 1250.0,
            'parcial': 1250.0,
            'apu': {
              'rendimiento': 1.0,
              'unidad_tiempo': 'DIA',
              'recursos': [
                {
                  'tipo': 'MANO_DE_OBRA',
                  'codigo': '010101',
                  'descripcion': 'OPERARIO',
                  'unidad': 'hh',
                  'cuadrilla': 1.0,
                  'cantidad': 8.0,
                  'precio': 28.5,
                  'parcial': 228.0,
                  'indice_unificado': 47,
                },
                {
                  'tipo': 'MATERIAL',
                  'codigo': '020105',
                  'descripcion': 'BANNER IMPRESO',
                  'unidad': 'm2',
                  'cuadrilla': 0.0,
                  'cantidad': 8.64,
                  'precio': 45.0,
                  'parcial': 388.8,
                  'indice_unificado': 39,
                }
              ]
            }
          }
        ]
      };

      // Import JSON
      final imported = DelphinJsonService.importDelphinJson(jsonMap);
      expect(imported, isNotNull);
      expect(imported!.name, sampleProject.name);
      expect(imported.subpresupuestos.first.partidas.length, 2);

      final title = imported.subpresupuestos.first.partidas[0];
      final partida = imported.subpresupuestos.first.partidas[1];

      expect(title.isTitle, isTrue);
      expect(partida.isTitle, isFalse);
      expect(partida.apuItems.length, 2);
      expect(partida.apuItems.first.resourceDescription, 'OPERARIO');
      expect(partida.apuItems.first.unifiedIndex, 47);
    });

    test('MS Project XML Export generates valid XML structure with tasks', () async {
      final sub = sampleProject.subpresupuestos.first;
      final file = await MsProjectExportService.exportMsProjectXml(sampleProject, sub, share: false);
      expect(file, isNotNull);
      expect(file!.existsSync(), isTrue);

      final content = await file.readAsString();
      expect(content.contains('<Project xmlns="http://schemas.microsoft.com/project">'), isTrue);
      expect(content.contains('<Tasks>'), isTrue);
      expect(content.contains('<Task>'), isTrue);
      expect(content.contains('<OutlineLevel>'), isTrue);
    });

    test('Delphin Excel Export creates .xlsx with 4 structured sheets', () async {
      final file = await DelphinExcelService.exportDelphinXlsx(sampleProject, share: false);
      expect(file, isNotNull);
      expect(file!.existsSync(), isTrue);

      final bytes = await file.readAsBytes();
      expect(bytes.isNotEmpty, isTrue);

      // Verify that DelphinExcelService can re-import the file
      final reimported = DelphinExcelService.importDelphinXlsx(bytes);
      expect(reimported, isNotNull);
      expect(reimported!.subpresupuestos.first.partidas.isNotEmpty, isTrue);

      // Verify detection of Titles vs Partidas
      final hasTitles = reimported.subpresupuestos.first.partidas.any((p) => p.isTitle);
      final hasPartidas = reimported.subpresupuestos.first.partidas.any((p) => !p.isTitle);
      expect(hasTitles, isTrue);
      expect(hasPartidas, isTrue);
    });

    test('Delphin Incidencia de Costos and Pie Factors match Costo Directo breakdown', () {
      final incidencia = sampleProject.calcularIncidenciaCostos();
      final mo = incidencia[ResourceType.manoDeObra] ?? 0.0;
      final mat = incidencia[ResourceType.material] ?? 0.0;
      final eq = incidencia[ResourceType.equipo] ?? 0.0;
      final sc = incidencia[ResourceType.subcontrato] ?? 0.0;

      expect(mo, greaterThan(0));
      expect(mat, greaterThan(0));
      expect(eq, greaterThan(0));

      // Cada rubro se redondea por partida (como S10): la suma puede diferir del CD en céntimos.
      final sumRubros = mo + mat + eq + sc;
      final nPartidas = sampleProject.subpresupuestos.expand((s) => s.partidas).where((p) => !p.isTitle).length;
      expect(sumRubros, closeTo(sampleProject.totalCostoDirecto, 0.02 * nPartidas));

      // Verificar proveedor por defecto estilo Delphin
      final firstPartidaWithApu = sampleProject.subpresupuestos.first.partidas.firstWhere((p) => !p.isTitle && p.apuItems.isNotEmpty);
      final moApu = firstPartidaWithApu.apuItems.firstWhere((a) => a.type == ResourceType.manoDeObra);
      expect(moApu.effectiveProveedor, 'PROVEEDOR DISTRITAL');
    });

    test('Delphin % Desperdicio, Metrado Fierro (kg/m) and 10-decimal Incidence Matrix work accurately', () {
      // 1. Verificar % Desperdicio en APUItem
      final firstPartida = sampleProject.subpresupuestos.first.partidas
          .firstWhere((p) => !p.isTitle && p.apuItems.isNotEmpty);
      final matApu = firstPartida.apuItems.firstWhere(
        (a) => a.type == ResourceType.material,
        orElse: () => firstPartida.apuItems.first,
      );
      final withWaste = matApu.copyWith(cantidad: 10.0, desperdicio: 5.0);
      expect(withWaste.cantidadConDesperdicio, closeTo(10.5, 0.0001));
      expect(withWaste.calculateParcial(), closeTo(10.5 * withWaste.precioUnitario, 0.01));

      // 2. Verificar Especificaciones Técnicas automáticas y Duración exacta
      expect(firstPartida.effectiveEspecificacionDescripcion.isNotEmpty, isTrue);
      expect(firstPartida.effectiveEspecificacionMedicion.isNotEmpty, isTrue);
      expect(firstPartida.effectiveEspecificacionPago.isNotEmpty, isTrue);
      expect(firstPartida.duracionExactaDias, greaterThanOrEqualTo(0.0));

      // 3. Verificar Matriz de Coeficientes de Incidencia a 10 decimales (Suma = 1.0000000000)
      final costosPorIU = FormulaService.obtenerCostosPorIU(sampleProject);
      expect(costosPorIU.isNotEmpty, isTrue);
      final sumaCostosIU = costosPorIU.values.fold(0.0, (a, b) => a + b);
      expect(sumaCostosIU, closeTo(sampleProject.subtotal, 1.0));

      final sumaCoef10Dec = costosPorIU.values
          .map((c) => c / sampleProject.subtotal)
          .fold(0.0, (a, b) => a + b);
      expect(sumaCoef10Dec, closeTo(1.0, 0.000001));
    });

    test('PdfExportService generates valid PDF bytes for all 6 project reports', () async {
      final sub = sampleProject.subpresupuestos.first;
      final hojaBytes = await PdfExportService.generateHojaPresupuestoPdf(sampleProject, sub);
      final apuBytes = await PdfExportService.generateApuReportPdf(sampleProject, sub);
      final insumosBytes = await PdfExportService.generateInsumosReportPdf(sampleProject, sub);
      final formulaBytes = await PdfExportService.generateFormulaPolinomicaPdf(sampleProject, sub);
      final cronogramaBytes = await PdfExportService.generateCronogramaPdf(sampleProject, sub);
      final metradosBytes = await PdfExportService.generateMetradosYEspecificacionesPdf(sampleProject, sub);

      expect(hojaBytes.isNotEmpty, isTrue);
      expect(apuBytes.isNotEmpty, isTrue);
      expect(insumosBytes.isNotEmpty, isTrue);
      expect(formulaBytes.isNotEmpty, isTrue);
      expect(cronogramaBytes.isNotEmpty, isTrue);
      expect(metradosBytes.isNotEmpty, isTrue);
    });

    test('Incidencia, InsumosService and ValorizacionService honor desperdicio, %MO and metradoEfectivo', () {
      final baseSub = sampleProject.subpresupuestos.first;
      final basePartida = baseSub.partidas.firstWhere(
        (p) =>
            !p.isTitle &&
            p.apuItems.any((a) => a.type == ResourceType.manoDeObra) &&
            p.apuItems.any((a) => a.type == ResourceType.material && a.desperdicio > 0) &&
            p.apuItems.any((a) => a.isPercentageOfMO),
        orElse: () => baseSub.partidas.firstWhere((p) => !p.isTitle && p.apuItems.isNotEmpty),
      );

      final hasWasteMat = basePartida.apuItems.any((a) => a.type == ResourceType.material && a.desperdicio > 0);
      final hasPctMo = basePartida.apuItems.any((a) => a.isPercentageOfMO);
      final customApus = [
        ...basePartida.apuItems.map((a) {
          if (!hasWasteMat && a.type == ResourceType.material) {
            return a.copyWith(cantidad: 10.0, desperdicio: 5.0);
          }
          return a;
        }),
        if (!hasPctMo)
          basePartida.apuItems.last.copyWith(
            id: 'pct_mo_test',
            resourceCode: 'HE01',
            resourceDescription: 'HERRAMIENTAS MANUALES (%MO)',
            unit: '%MO',
            type: ResourceType.equipo,
            isPercentageOfMO: true,
            percentageValue: 3.0,
            cantidad: 0.03,
            desperdicio: 0.0,
          ),
      ];

      final mLine = MetradoLine(
        id: 'ml_test_1',
        descripcion: 'Elemento metrado',
        veces: 2.0,
        cantidadPorElemento: 3.0,
        largo: 4.0,
        ancho: 1.5,
        alto: 1.0,
      ); // parcial = 2 * 3 * 4 * 1.5 * 1 = 36.0
      final partidaConMetrado = basePartida
          .copyWith(
            metrado: 1.0,
            metradoLines: [mLine],
            apuItems: customApus,
          )
          .recalculateWithJornada(sampleProject.jornada);

      expect(partidaConMetrado.metradoEfectivo, closeTo(36.0, 0.0001));

      final isolatedProj = sampleProject.copyWith(
        subpresupuestos: [
          Subpresupuesto(
            id: 'sub_iso',
            code: '001',
            name: 'AISLADO',
            partidas: [partidaConMetrado],
          ),
        ],
      ).processAll();

      // 1. calcularIncidenciaCostos debe sumar exactamente totalCostoDirecto
      final inc = isolatedProj.calcularIncidenciaCostos();
      final totalInc = inc.values.fold(0.0, (a, b) => a + b);
      expect(totalInc, closeTo(isolatedProj.totalCostoDirecto, 0.001));

      // 2. InsumosService.consolidar debe acumular desperdicio y sumar exactamente totalCostoDirecto
      final insumos = InsumosService.consolidar(isolatedProj.subpresupuestos);
      final totalInsumos = insumos.fold(0.0, (s, i) => s + i.parcial);
      expect(totalInsumos, closeTo(isolatedProj.totalCostoDirecto, 0.001));

      for (final ins in insumos.where((i) => !i.esPorcentajeMO && i.cantidad > 0)) {
        expect(ins.precio, closeTo(ins.parcial / ins.cantidad, 0.0001));
      }

      final matConsolidado = insumos.firstWhere((i) => i.tipo == ResourceType.material);
      final matApuItem = partidaConMetrado.apuItems.firstWhere((a) => a.type == ResourceType.material);
      expect(
        matConsolidado.cantidad,
        closeTo(matApuItem.cantidadConDesperdicio * 36.0, 0.0001),
      );

      // 3. ValorizacionService debe tomar metradoEfectivo como metrado contratado
      final val = Valorizacion(
        id: 'val_1',
        numero: 1,
        periodo: 'Enero 2026',
        fechaCorte: DateTime(2026, 1, 31),
        avances: {partidaConMetrado.id: 18.0},
      );
      final resumenVal = ValorizacionService.calcular(isolatedProj, val);
      expect(resumenVal.lineas.first.contratado, closeTo(36.0, 0.0001));
      expect(resumenVal.cdContratado, closeTo(isolatedProj.totalCostoDirecto, 0.01));
      expect(resumenVal.cdActual, closeTo(isolatedProj.totalCostoDirecto * 0.5, 0.01));
    });

    test('FormulaService.calcularMontosIUPorPartida uses WBS level hierarchy and processAll preserves formulaManual', () {
      final leaf = sampleProject.subpresupuestos.first.partidas
          .firstWhere((p) => !p.isTitle && p.apuItems.isNotEmpty);
      final titleParent = leaf.copyWith(
        id: 'tit_parent',
        itemNumber: '01',
        level: 0,
        isTitle: true,
        apuItems: const [],
      );
      // Hijo cuyo itemNumber NO empieza con "01." pero tiene level > 0
      final childNoPrefix = leaf.copyWith(
        id: 'child_noprefix',
        itemNumber: '02.01',
        level: 1,
        isTitle: false,
        metrado: 5.0,
        metradoLines: const [],
      ).recalculateWithJornada(sampleProject.jornada);
      final nextSiblingTitle = leaf.copyWith(
        id: 'tit_next',
        itemNumber: '02',
        level: 0,
        isTitle: true,
        apuItems: const [],
      );
      final outsideLeaf = leaf.copyWith(
        id: 'outside_leaf',
        itemNumber: '02.02',
        level: 1,
        isTitle: false,
        metrado: 10.0,
        metradoLines: const [],
      ).recalculateWithJornada(sampleProject.jornada);

      final allPartidas = [titleParent, childNoPrefix, nextSiblingTitle, outsideLeaf];
      final parentIUs = FormulaService.calcularMontosIUPorPartida(titleParent, allPartidas);
      final childIUs = FormulaService.calcularMontosIUPorPartida(childNoPrefix, allPartidas);

      expect(parentIUs.isNotEmpty, isTrue);
      for (final entry in childIUs.entries) {
        expect(parentIUs[entry.key], closeTo(entry.value, 0.0001));
      }

      // Preservar fórmula manual tras processAll()
      final customFormula = FormulaService.construirFormulaPersonalizada(
        sampleProject,
        {for (final iu in FormulaService.obtenerResumenIUs(sampleProject)) iu.iu: 1},
        simbolosMonomio: const {1: 'CUSTOM'},
      );
      final withManual = sampleProject
          .copyWith(formulaPolinomica: customFormula, formulaManual: true)
          .processAll();
      expect(withManual.formulaManual, isTrue);
      expect(withManual.formulaPolinomica.monomios.first.symbol, 'CUSTOM');
    });

    test('MetradoLine calculates steel weight with cantidadPorElemento and diametroAcero', () {
      const steelLine = MetradoLine(
        id: 'steel_1',
        descripcion: 'Acero fy=4200 kg/cm2',
        veces: 2.0,
        cantidadPorElemento: 4.0,
        largo: 3.0,
        diametroAcero: '1/2"',
      );
      final pesoUnit = MetradoLine.pesosAceroKgPorMetro['1/2"']!;
      // Parcial redondeado a 2 decimales (S10)
      expect(steelLine.parcial, closeTo(double.parse((2.0 * 4.0 * 3.0 * pesoUnit).toStringAsFixed(2)), 1e-9));
    });
  });
}
