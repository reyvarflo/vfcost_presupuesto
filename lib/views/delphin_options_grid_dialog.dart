import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/presupuesto_provider.dart';
import 'cloud_drive_screen.dart';
import 'delphin_costos_unitarios_screen.dart';
import 'resource_catalog_screen.dart';

class DelphinOptionsGridDialog extends StatelessWidget {
  const DelphinOptionsGridDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 520,
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.grid_view_rounded, color: Colors.blueAccent),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Opciones y Maestros (Delphin Express)',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'Bancos de costos, insumos, índices INEI y catálogos centrales',
                        style: TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Flexible(
              child: SingleChildScrollView(
                child: GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1.15,
                  children: [
                    // 1. Costos Unitarios S/.
                    _buildTile(
                      context,
                      color: const Color(0xFF5B3C88),
                      symbol: 'S/.',
                      title: 'Costos Unitarios',
                      subtitle: 'Banco Maestro APUs',
                      onTap: () => _openCostosUnitarios(context),
                    ),
                    // 2. Grupos de Costos
                    _buildTile(
                      context,
                      color: const Color(0xFFE26D1E),
                      icon: Icons.folder_copy_outlined,
                      title: 'Grupos de Costos',
                      subtitle: 'Partidas por Especialidad',
                      onTap: () => _openGruposCostos(context),
                    ),
                    // 3. Unidades u
                    _buildTile(
                      context,
                      color: const Color(0xFF2C3238),
                      symbol: 'u',
                      title: 'Unidades',
                      subtitle: 'm3, m2, kg, hh, glb',
                      onTap: () => _openUnidades(context),
                    ),
                    // 4. Lista de Insumos
                    _buildTile(
                      context,
                      color: const Color(0xFF00A2D3),
                      icon: Icons.inventory_2_outlined,
                      title: 'Lista de Insumos',
                      subtitle: 'M.O, Materiales, Equipos',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ResourceCatalogScreen()),
                        );
                      },
                    ),
                    // 5. Diccionario
                    _buildTile(
                      context,
                      color: const Color(0xFF9E5429),
                      icon: Icons.menu_book_outlined,
                      title: 'Diccionario',
                      subtitle: 'Términos de Ingeniería',
                      onTap: () => _openDiccionario(context),
                    ),
                    // 6. Índices Unificados
                    _buildTile(
                      context,
                      color: const Color(0xFF4C8C2B),
                      icon: Icons.format_list_numbered,
                      title: 'Índices (01-80)',
                      subtitle: 'Tabla Oficial INEI',
                      onTap: () => _openIndicesInei(context),
                    ),
                    // 7. Proveedores
                    _buildTile(
                      context,
                      color: const Color(0xFFE8A800),
                      icon: Icons.storefront_outlined,
                      title: 'Proveedores',
                      subtitle: 'Cotizaciones y Compras',
                      onTap: () => _openProveedores(context),
                    ),
                    // 8. Clientes
                    _buildTile(
                      context,
                      color: const Color(0xFFF1C40F),
                      icon: Icons.people_alt_outlined,
                      title: 'Clientes',
                      subtitle: 'Entidades y Municipios',
                      textColor: Colors.black87,
                      onTap: () => _openClientes(context),
                    ),
                    // 9. Tipos de Obra
                    _buildTile(
                      context,
                      color: const Color(0xFF8E1B38),
                      icon: Icons.home_work_outlined,
                      title: 'Tipos de Obra',
                      subtitle: 'Viales, Edif, Saneam.',
                      onTap: () => _openTiposObra(context),
                    ),
                    // 10. Encabezados
                    _buildTile(
                      context,
                      color: const Color(0xFF679E22),
                      symbol: 'T..',
                      title: 'Encabezados',
                      subtitle: 'Formatos de Reportes',
                      onTap: () => _openEncabezados(context),
                    ),
                    // 11. Plantillas Costo
                    _buildTile(
                      context,
                      color: const Color(0xFFB5234A),
                      icon: Icons.dashboard_customize_outlined,
                      title: 'Plantillas Costo',
                      subtitle: 'Proyectos Tipo',
                      onTap: () => _openPlantillas(context),
                    ),
                    // 12. Parámetros
                    _buildTile(
                      context,
                      color: const Color(0xFF555B62),
                      icon: Icons.settings_suggest_outlined,
                      title: 'Parámetros',
                      subtitle: 'Moneda, Jornada, IGV',
                      onTap: () => _openParametros(context),
                    ),
                    // 13. Google Drive & Red
                    _buildTile(
                      context,
                      color: const Color(0xFF4285F4),
                      icon: Icons.cloud_sync,
                      title: 'Google Drive',
                      subtitle: 'Respaldo y Red',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const CloudDriveScreen()),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTile(
    BuildContext context, {
    required Color color,
    IconData? icon,
    String? symbol,
    required String title,
    required String subtitle,
    Color textColor = Colors.white,
    required VoidCallback onTap,
  }) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        splashColor: Colors.white24,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (symbol != null)
                Text(
                  symbol,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                    fontFamily: 'serif',
                  ),
                )
              else if (icon != null)
                Icon(icon, color: textColor, size: 24),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 9,
                      color: textColor.withOpacity(0.8),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- SUBDIÁLOGOS DE MAESTROS DELPHIN ---

  void _openIndicesInei(BuildContext context) {
    Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const DelphinCostosUnitariosScreen(initialDialog: 3),
      ),
    );
  }

  void _openUnidades(BuildContext context) {
    Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const DelphinCostosUnitariosScreen(initialDialog: 2),
      ),
    );
  }

  void _openClientes(BuildContext context) {
    final provider = context.read<PresupuestoProvider>();
    final presupuestos = provider.presupuestos;
    final clientes = <String, int>{};
    for (final p in presupuestos) {
      if (p.client.isNotEmpty) {
        clientes[p.client] = (clientes[p.client] ?? 0) + 1;
      }
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.people_alt, color: Color(0xFFE8A800)),
            SizedBox(width: 8),
            Text('Directorio de Clientes / Entidades'),
          ],
        ),
        content: SizedBox(
          width: 460,
          height: 350,
          child: clientes.isEmpty
              ? const Center(child: Text('No hay clientes registrados en los proyectos.'))
              : ListView(
                  children: clientes.entries.map((e) {
                    return ListTile(
                      dense: true,
                      leading: const CircleAvatar(
                        child: Icon(Icons.account_balance, size: 18),
                      ),
                      title: Text(e.key, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      trailing: Chip(
                        label: Text('${e.value} obras', style: const TextStyle(fontSize: 10)),
                        padding: EdgeInsets.zero,
                      ),
                    );
                  }).toList(),
                ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cerrar')),
        ],
      ),
    );
  }

  void _openTiposObra(BuildContext context) {
    final tipos = [
      'Edificaciones',
      'Agua potable y alcantarillado',
      'Obras Viales',
      'Infraestructura Educativa',
      'Obras Hidráulicas',
      'Defensas Ribereñas',
      'Proyecto Urbanismo',
      'Drenaje Pluvial',
    ];

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.home_work, color: Color(0xFF8E1B38)),
            SizedBox(width: 8),
            Text('Especialidades y Tipos de Obra'),
          ],
        ),
        content: SizedBox(
          width: 440,
          height: 350,
          child: ListView.builder(
            itemCount: tipos.length,
            itemBuilder: (_, index) {
              return ListTile(
                dense: true,
                leading: const Icon(Icons.check_circle_outline, color: Colors.teal),
                title: Text(tipos[index], style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              );
            },
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cerrar')),
        ],
      ),
    );
  }

  void _openParametros(BuildContext context) {
    final provider = context.read<PresupuestoProvider>();
    final active = provider.activePresupuesto;

    if (active == null) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.settings, color: Colors.blueGrey),
              SizedBox(width: 8),
              Text('Parámetros Generales de Costos'),
            ],
          ),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('• Moneda Principal: Soles (S/.) / PEN', style: TextStyle(fontSize: 12)),
              SizedBox(height: 6),
              Text('• Moneda Secundaria: Dólares Americanos (\$) / USD', style: TextStyle(fontSize: 12)),
              SizedBox(height: 6),
              Text('• Jornada Laboral Estándar: 8.0 horas/día', style: TextStyle(fontSize: 12)),
              SizedBox(height: 6),
              Text('• Impuesto General a las Ventas (IGV): 18.00%', style: TextStyle(fontSize: 12)),
              SizedBox(height: 6),
              Text('• Fórmula Polinómica: Normativa D.S. N° 011-79-VC (Máx 8 monomios)', style: TextStyle(fontSize: 12)),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Aceptar')),
          ],
        ),
      );
      return;
    }

    final jornadaCtrl = TextEditingController(text: active.jornada.toStringAsFixed(2));
    final tcCtrl = TextEditingController(text: active.tipoCambio.toStringAsFixed(3));
    final plazoCtrl = TextEditingController(text: active.plazoDias.toString());
    final igvCtrl = TextEditingController(text: active.piePresupuesto.porcentajeIGV.toStringAsFixed(2));
    bool aplicarIgv = active.piePresupuesto.aplicarIGV;
    String metodoAcu = active.metodoCalculoAcu;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.settings, color: Colors.blueGrey),
              SizedBox(width: 8),
              Expanded(child: Text('Parámetros del Proyecto Activo', style: TextStyle(fontSize: 16))),
            ],
          ),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${active.code} - ${active.name}',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A)),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: jornadaCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Jornada (h/día)',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: tcCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Tipo de Cambio',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: plazoCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Plazo Contractual (días)',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: igvCtrl,
                          enabled: aplicarIgv,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'IGV (%)',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: const Text('Aplicar I.G.V. al Pie del Presupuesto', style: TextStyle(fontSize: 12.5)),
                    value: aplicarIgv,
                    onChanged: (v) => setDialogState(() => aplicarIgv = v),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: metodoAcu,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Método de Cálculo ACU',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'Por Rendimiento de Cuadrilla',
                        child: Text('Por Rendimiento de Cuadrilla', style: TextStyle(fontSize: 12.5)),
                      ),
                      DropdownMenuItem(
                        value: 'Por Asignación de Recursos',
                        child: Text('Por Asignación de Recursos', style: TextStyle(fontSize: 12.5)),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) setDialogState(() => metodoAcu = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Moneda: ${active.currencySymbol} (${active.currencyName}) • Fórmula Polinómica: D.S. N° 011-79-VC (Máx 8 monomios)',
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            FilledButton(
              onPressed: () async {
                final j = double.tryParse(jornadaCtrl.text.replaceAll(',', '.')) ?? active.jornada;
                final tc = double.tryParse(tcCtrl.text.replaceAll(',', '.')) ?? active.tipoCambio;
                final plazo = int.tryParse(plazoCtrl.text) ?? active.plazoDias;
                final igv = double.tryParse(igvCtrl.text.replaceAll(',', '.')) ?? active.piePresupuesto.porcentajeIGV;

                final updated = active.copyWith(
                  jornada: j > 0 ? j : active.jornada,
                  tipoCambio: tc > 0 ? tc : active.tipoCambio,
                  plazoDias: plazo > 0 ? plazo : active.plazoDias,
                  metodoCalculoAcu: metodoAcu,
                  piePresupuesto: active.piePresupuesto.copyWith(
                    aplicarIGV: aplicarIgv,
                    porcentajeIGV: igv >= 0 ? igv : active.piePresupuesto.porcentajeIGV,
                  ),
                );
                await provider.updatePresupuestoMetadata(updated);
                await provider.procesarPresupuesto();
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Parámetros actualizados y presupuesto recalculado.'),
                      backgroundColor: Colors.teal,
                    ),
                  );
                }
              },
              child: const Text('Guardar y Recalcular'),
            ),
          ],
        ),
      ),
    );
  }

  void _openCostosUnitarios(BuildContext context) {
    Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const DelphinCostosUnitariosScreen(initialDialog: 0),
      ),
    );
  }

  void _openGruposCostos(BuildContext context) {
    Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const DelphinCostosUnitariosScreen(initialDialog: 1),
      ),
    );
  }

  void _openDiccionario(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Diccionario Técnico de Presupuestos'),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('• Metrado:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              Text('Cuantificación física de la partida según planos de obra.', style: TextStyle(fontSize: 11)),
              SizedBox(height: 8),
              Text('• Rendimiento:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              Text('Cantidad de obra ejecutada por la cuadrilla en una jornada de 8 horas.', style: TextStyle(fontSize: 11)),
              SizedBox(height: 8),
              Text('• Aporte Unitario:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              Text('Cantidad de insumo requerida por unidad de medida de la partida.', style: TextStyle(fontSize: 11)),
              SizedBox(height: 8),
              Text('• Costo Directo:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              Text('Suma de los parciales de todas las partidas ejecutadas en obra.', style: TextStyle(fontSize: 11)),
              SizedBox(height: 8),
              Text('• Factor K:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              Text('Coeficiente de reajuste automático de valorizaciones por fórmula polinómica.', style: TextStyle(fontSize: 11)),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cerrar')),
        ],
      ),
    );
  }

  void _openProveedores(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.storefront, color: Color(0xFFE8A800)),
            SizedBox(width: 8),
            Text('Directorio de Proveedores'),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('• Aceros Arequipa S.A. | RUC: 20100138137 | Acero Corrugado', style: TextStyle(fontSize: 12)),
            SizedBox(height: 8),
            Text('• UNACEM (Cemento Sol / Andino) | RUC: 20100132520 | Cemento', style: TextStyle(fontSize: 12)),
            SizedBox(height: 8),
            Text('• Maestro / Sodimac Constructor | RUC: 20295675405 | Ferretería', style: TextStyle(fontSize: 12)),
            SizedBox(height: 8),
            Text('• Ferreyros S.A. | RUC: 20100028692 | Maquinaria Caterpillar', style: TextStyle(fontSize: 12)),
            SizedBox(height: 8),
            Text('• Pavco Wavin | RUC: 20100154680 | Tuberías y Conexiones', style: TextStyle(fontSize: 12)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cerrar')),
        ],
      ),
    );
  }

  void _openEncabezados(BuildContext context) {
    final provider = context.read<PresupuestoProvider>();
    final active = provider.activePresupuesto;

    if (active == null) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Encabezados de Reporte'),
          content: const Text('Seleccione primero un proyecto activo para configurar su rótulo de entidad, cliente, ubicación y autor.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Aceptar')),
          ],
        ),
      );
      return;
    }

    final clientCtrl = TextEditingController(text: active.client);
    final locationCtrl = TextEditingController(text: active.location);
    final hechoPorCtrl = TextEditingController(text: active.hechoPor);
    final deptoCtrl = TextEditingController(text: active.departamento);
    final provCtrl = TextEditingController(text: active.provincia);
    final distCtrl = TextEditingController(text: active.distrito);
    String modalidad = active.modalidadEjecucion;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.subtitles, color: Colors.orange),
              SizedBox(width: 8),
              Expanded(child: Text('Encabezados y Rótulo de Reportes', style: TextStyle(fontSize: 15.5))),
            ],
          ),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: clientCtrl,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Cliente / Entidad Contratante (Encabezado PDF)',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: locationCtrl,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Ubicación de Obra (Rótulo)',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: deptoCtrl,
                          textCapitalization: TextCapitalization.characters,
                          decoration: const InputDecoration(
                            labelText: 'Departamento',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: provCtrl,
                          textCapitalization: TextCapitalization.characters,
                          decoration: const InputDecoration(
                            labelText: 'Provincia',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: distCtrl,
                          textCapitalization: TextCapitalization.characters,
                          decoration: const InputDecoration(
                            labelText: 'Distrito',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: hechoPorCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Elaborado por / Ingeniero Responsable',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: modalidad,
                    decoration: const InputDecoration(
                      labelText: 'Modalidad de Ejecución',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: const [
                      DropdownMenuItem(value: 'Por contrata', child: Text('Por contrata')),
                      DropdownMenuItem(value: 'Por administración directa', child: Text('Por administración directa')),
                    ],
                    onChanged: (v) {
                      if (v != null) setDialogState(() => modalidad = v);
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            FilledButton.icon(
              icon: const Icon(Icons.save, size: 16),
              label: const Text('Guardar Encabezado'),
              onPressed: () async {
                final updated = active.copyWith(
                  client: clientCtrl.text.trim(),
                  location: locationCtrl.text.trim(),
                  departamento: deptoCtrl.text.trim(),
                  provincia: provCtrl.text.trim(),
                  distrito: distCtrl.text.trim(),
                  hechoPor: hechoPorCtrl.text.trim().isNotEmpty ? hechoPorCtrl.text.trim() : active.hechoPor,
                  modalidadEjecucion: modalidad,
                );
                await provider.updatePresupuestoMetadata(updated);
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Encabezados de presupuesto y reportes actualizados.'),
                      backgroundColor: Colors.teal,
                    ),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void _openPlantillas(BuildContext context) {
    Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const DelphinCostosUnitariosScreen(initialDialog: 4),
      ),
    );
  }
}
