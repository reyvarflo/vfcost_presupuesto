# Auditoría técnica: VF COST Pro (diciembre 2026)

Cómo se hizo: Antigravity (Gemini) leyó los 56 archivos de `lib/` que se cargan desde `main.dart` (todo el código de la app), además de `server/`, el manual y el README. Claude comprobó a mano en el código los hallazgos marcados con ✅. También corrió `flutter analyze` (0 errores, 1 warning, 58 avisos de APIs obsoletas) y `flutter test` (30/30 pasan).

## Veredicto

**Todavía no sirve para presupuestos oficiales ni para expedientes de obra pública en Perú.** La base está bien planteada: el APU, el pie de presupuesto, los metrados y la estructura tipo S10/Delphin siguen la lógica peruana. Pero hay fallas que dan **montos equivocados** o **hacen perder datos**. Para presupuestos privados o referenciales ya sirve, siempre que alguien revise los números.

## Lo que está bien

- APU: aporte de MO/equipo = cuadrilla × jornada / rendimiento; herramientas como % de MO; desperdicio en materiales.
- Pie: CD + GG fijos + GG variables + utilidad = subtotal; IGV 18 % sobre el subtotal.
- Gastos generales desagregados que se sincronizan con el pie.
- Metrados: planilla clásica (veces × elementos × L × A × H) y acero por diámetro (kg/m).
- Al guardar se conservan subpresupuestos, metrados, valorizaciones, fórmula, cronograma y GG.
- Fórmula polinómica: coeficientes redondeados a 3 decimales con ajuste para que sumen 1.000.

## Fallas críticas (dan montos erróneos o rompen la app)

| # | Problema | Dónde | Verificado |
|---|----------|-------|-----------|
| 1 | Al importar de Delphin, las herramientas manuales en `%mo` se toman como cantidad × precio, así que 3 × 80.40 da **S/ 241.20 en vez de S/ 2.41** | `services/delphin_json_service.dart:196-207`, `delphin_sqlite_direct_service.dart` | ✅ |
| 2 | En los importadores, cada insumo recibe un `resourceId` nuevo (`uuid`), así que la relación de insumos no junta el mismo recurso, y a todo insumo sin índice le pone IU 39 | `delphin_json_service.dart:198,206` | ✅ |
| 3 | Reajuste K siempre = 1.000: no hay pantalla para cargar los índices base (Io). `setIndiceBase` existe pero nada lo llama, y la pantalla muestra 100 como si fuera un valor real | `services/formula_service.dart:391-393`, `views/tabs/valorizaciones_tab.dart:159` | ✅ |
| 4 | Valorizaciones: al abrir la pestaña se muestra la última valorización, pero los avances que se escriben **se descartan** hasta tocar un chip | `views/tabs/valorizaciones_tab.dart:128` | ✅ |
| 5 | El botón "Aplicar" de Agrupamiento de fórmula **se cae** (TypeError): pasa una `FormulaPolinomica` donde se espera un `Presupuesto` | `views/formula_grouping_screen.dart:177` → `:544` | ✅ |
| 6 | Si un proyecto guardado no se puede leer, la app carga el ejemplo y el siguiente guardado **reemplaza todos los proyectos** | `services/storage_service.dart:34-37` | ✅ |
| 7 | No hay redondeo estilo S10 (cantidades a 4 decimales; PU y parciales a 2), así que los totales no cuadran al céntimo con el expediente | `models/partida.dart:152-186`, `pie_presupuesto.dart` | ✅ |
| 8 | Catálogo de Índices Unificados: desde el código 08 no coincide con la tabla INEI (por ejemplo 09 "Arena", 80 "Transformador"). El acero corrugado usa IU 02 (liso) en vez de 03 | `services/formula_service.dart:44-128`, `data/catalog_data.dart:114` | ✅ (hay que cotejarlo con la tabla oficial del INEI) |
| 9 | `server/app.py`: si SQL Server falla devuelve datos demo como si fuera éxito, usa la clave `percentageRate` en vez de `percentageValue`, arma el SQL concatenando texto (inyección SQL) y tiene una ruta `C:\Users\VARFLO` fija | `server/app.py:236,448,516,547` | (según Antigravity) |

### Estado (17-12-2026)

Corregidos los puntos 1 a 6, con pruebas en `test/critical_fixes_test.dart`:
- **1-2:** los importadores Delphin (JSON y SQLite) usan `services/import_helpers.dart`. El `%mo` pasa a ser un porcentaje de la mano de obra; el mismo insumo recibe siempre el mismo id, así que se agrupa en la relación de insumos; si falta el índice, se asigna por tipo (MO → 47, equipo → 48, herramientas → 37). La exportación JSON vuelve a escribir el `%mo` en formato Delphin.
- **3:** el diálogo de K permite cargar Io (se guarda para todo el proyecto) e Ir (por periodo). El botón avisa cuántos índices faltan.
- **4:** los avances se guardan en la valorización que se ve en pantalla.
- **5:** "Aplicar" y "Guardar" de Agrupamiento usan la fórmula ya calculada; ya no hay TypeError.
- **6:** cada proyecto se lee por separado y lo que no se puede leer se respalda (claves `vfcost_respaldo_danado_*`).

- **7:** redondeo estilo S10 (`lib/utils/redondeo.dart`, pruebas en `test/redondeo_s10_test.dart`). Aportes del APU a 4 decimales; parciales, PU, metrados, parcial de partida, CD, cada línea del pie, valorizaciones y GG a 2. Los totales son la suma de las líneas ya redondeadas. El % de GG desagregado ya no se trunca a 4 decimales. Los proyectos existentes pueden cambiar algunos céntimos al recalcularse.

Pendientes: el 8 (cotejar la tabla de índices con el INEI) y el 9 (`server/app.py`).

## Lo que falta para trabajo profesional en Perú

**Prioridad alta**
- Valorizaciones según el Reglamento de la Ley de Contrataciones: adelanto directo y de materiales, amortizaciones, deducción de reajustes, retenciones y reporte en PDF.
- Fórmula polinómica (D.S. 011-79-VC): validar máximo 8 monomios, coeficiente mínimo 0.050 y una fórmula **por subpresupuesto** (hoy hay una sola global). El proyecto de ejemplo trae un monomio de 0.040.
- PDF y Excel del expediente exportan **solo el subpresupuesto activo**.
- Pantalla de Costos Unitarios estilo Delphin: lo que se edita ahí **no se guarda**.
- El candado `isLocked` (proyecto bloqueado) no impide editar.
- Cambiar un precio en el editor de APU no se refleja en los demás APUs que usan el mismo insumo.
- `MetradoLine.copyWith` borra largo, ancho, alto y diámetro si no se pasan (`models/metrado_line.dart:68-72`).

**Prioridad media**
- Calculadora de hora-hombre de Construcción Civil (jornal, BUC, movilidad, CTS, gratificaciones, EsSalud, SCTR, etc.).
- Ruta crítica real (CPM): hoy hay una sola predecesora fin-inicio, sin holguras, aunque el reporte dice "CPM".
- Subpartidas (la sección existe pero está vacía) y porcentajes `%eq`, `%mt`, `%pu`.
- Pie por subpresupuesto; obras por Administración Directa sin IGV.
- MS Project XML sin dependencias (`<PredecessorLink>`).
- Catálogo base muy chico: 29 insumos y 10 partidas.
- Monto en letras con errores ("100/100", "UN Y 00/100").

**Prioridad baja**
- Usar el símbolo `S/` (el `S/.` ya no es oficial).
- La opción de sincronización automática con la nube no hace nada.
- Guardado en Descargas en Android 11 o superior.
- El PDF usa Helvetica sin Unicode: símbolos como Ø, ≥ o — que escriba el usuario pueden salir mal. Conviene incrustar una fuente TTF.

## Orden recomendado

1. Arreglar los bugs 1-6 (son cortos y evitan montos falsos y pérdida de datos).
2. Agregar redondeo S10 y corregir la tabla de IU según el INEI.
3. Completar valorizaciones y fórmula polinómica por subpresupuesto con sus validaciones.
4. Exportar todos los subpresupuestos y guardar la pantalla de Costos Unitarios.
5. Calculadora de mano de obra de Construcción Civil, CPM y más catálogo.
