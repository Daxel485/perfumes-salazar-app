part of 'tienda.dart';

Future<Map<String, String>?> formulario(
  BuildContext context,
  String titulo,
  Map<String, String> campos,
  Datos inicial,
) {
  final valores = {for (final k in campos.keys) k: '${inicial[k] ?? ''}'};
  final clave = GlobalKey<FormState>();
  return showDialog<Map<String, String>>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Etiqueta(titulo),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Form(
            key: clave,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final c in campos.entries)
                  TextFormField(
                    initialValue: valores[c.key],
                    minLines: c.key == 'imagenes' ? 2 : 1,
                    maxLines: c.key == 'imagenes' ? 6 : 1,
                    decoration: InputDecoration(
                      labelText: traducir(context, c.value),
                    ),
                    onChanged: (v) => valores[c.key] = v.trim(),
                    validator: (v) {
                      final t = v?.trim() ?? '';
                      if (t.isEmpty &&
                          ![
                            'phone_number',
                            'imagenes',
                            'imagen',
                            'notas',
                            'direccion',
                            'descripcion_promo',
                          ].contains(c.key))
                        return traducir(context, 'Completa este campo.');
                      if ([
                        'stock',
                        'precio',
                        'ml',
                        'porcentaje',
                      ].contains(c.key)) {
                        final n = int.tryParse(t);
                        if (n == null ||
                            n < (c.key == 'stock' ? 0 : 1) ||
                            (c.key == 'porcentaje' && n > 100))
                          return traducir(context, 'Ingresa un entero válido.');
                      }
                      if (c.key == 'imagenes' &&
                          t
                              .split(RegExp(r'\s+'))
                              .where((v) => v.isNotEmpty)
                              .any((v) {
                            final u = Uri.tryParse(v);
                            return u == null ||
                                u.scheme != 'https' ||
                                u.host.isEmpty;
                          }))
                        return traducir(context, 'Usa una dirección HTTPS.');
                      if (c.key == 'imagen' &&
                          t.isNotEmpty &&
                          Uri.tryParse(t)?.scheme != 'https')
                        return traducir(context, 'Usa una dirección HTTPS.');
                      if (c.key == 'direccion' && t.length > 500)
                        return 'Máximo 500 caracteres.';
                      if (['inicio', 'fin'].contains(c.key) &&
                          DateTime.tryParse(t) == null)
                        return traducir(context, 'Usa el formato AAAA-MM-DD.');
                      return null;
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Etiqueta('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            if (clave.currentState!.validate()) Navigator.pop(ctx, valores);
          },
          child: const Etiqueta('Guardar'),
        ),
      ],
    ),
  );
}

class Administracion extends StatefulWidget {
  const Administracion({super.key});
  @override
  State<Administracion> createState() => _AdministracionState();
}

class _AdministracionState extends State<Administracion> {
  int indice = 0;
  String auxiliar = '';
  static const paginas = [
    'Panel',
    'Productos',
    'Pedidos',
    'Promociones',
    'Más'
  ];
  static const iconos = [
    Icons.dashboard_outlined,
    Icons.inventory_2_outlined,
    Icons.receipt_long_outlined,
    Icons.local_offer_outlined,
    Icons.more_horiz
  ];
  void abrir(int i) => setState(() {
        indice = i;
        auxiliar = '';
      });
  @override
  Widget build(BuildContext context) {
    if (cliente == null) return const Center(child: Etiqueta('Iniciar sesión'));
    return StreamBuilder<DocumentSnapshot<Datos>>(
      stream: perfil.snapshots(),
      builder: (_, snap) {
        if (snap.hasError)
          return Center(
              child: TextButton.icon(
                  onPressed: () => setState(() {}),
                  icon: const Icon(Icons.refresh),
                  label: const Etiqueta('Reintentar')));
        if (!snap.hasData && snap.connectionState == ConnectionState.waiting)
          return const Center(child: CircularProgressIndicator());
        if (snap.data?.data()?['role'] != 'admin')
          return Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Etiqueta('Acceso reservado al personal administrador.'),
            TextButton(
                onPressed: () => context.go('/perfilDeUsuario'),
                child: const Etiqueta('Mi perfil'))
          ]));
        final nombre =
            (snap.data?.data()?['display_name'] ?? cliente?.displayName ?? '')
                .toString()
                .trim()
                .split(RegExp(r'\s+'))
                .first;
        return Column(children: [
          Expanded(
              child: switch (indice) {
            0 => _Resumen(nombre: nombre, verPedidos: () => abrir(2)),
            1 => const _Gestion('products', 'Productos'),
            2 => const _PedidosPanel(),
            3 => const _Gestion('promociones', 'Promociones'),
            _ => auxiliar.isEmpty
                ? ListView(padding: const EdgeInsets.all(20), children: [
                    Text(traducir(context, 'Más'), style: editorial(32)),
                    for (final s in ['Categorías', 'Marcas'])
                      Card(
                          color: Colors.white,
                          child: ListTile(
                              title: Etiqueta(s),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => setState(() => auxiliar = s))),
                    ListTile(
                        leading: const Icon(Icons.person_outline),
                        title: const Etiqueta('Mi perfil'),
                        onTap: () => context.go('/perfilDeUsuario')),
                  ])
                : Column(children: [
                    Align(
                        alignment: Alignment.centerLeft,
                        child: BackButton(
                            onPressed: () => setState(() => auxiliar = ''))),
                    Expanded(
                        child: _Gestion(
                            auxiliar == 'Marcas' ? 'marcas' : 'categorias',
                            auxiliar,
                            key: ValueKey(auxiliar)))
                  ]),
          }),
          BottomNavigationBar(
              type: BottomNavigationBarType.fixed,
              backgroundColor: const Color(0xff191816),
              selectedItemColor: const Color(0xffe7c788),
              unselectedItemColor: Colors.white70,
              selectedFontSize: 11,
              unselectedFontSize: 10,
              currentIndex: indice,
              onTap: abrir,
              items: [
                for (var i = 0; i < paginas.length; i++)
                  BottomNavigationBarItem(
                      icon: Icon(iconos[i]),
                      label: traducir(context, paginas[i]))
              ]),
        ]);
      },
    );
  }
}

class _Resumen extends StatelessWidget {
  const _Resumen({required this.nombre, required this.verPedidos});
  final String nombre;
  final VoidCallback verPedidos;
  Widget metrica(
      BuildContext c, String nombre, int valor, IconData icono, Color color) {
    return Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                  color: color.withAlpha(25),
                  borderRadius: BorderRadius.circular(10)),
              child: Icon(icono, color: color, size: 20)),
          const SizedBox(height: 9),
          Text('$valor',
              style: const TextStyle(
                  color: tinta, fontSize: 26, fontWeight: FontWeight.w700)),
          Text(traducir(c, nombre),
              style: const TextStyle(color: suave, fontSize: 13)),
        ]));
  }

  @override
  Widget build(BuildContext context) => Resultados(
      db.collection('products'),
      (productos) => Resultados(
          db.collection('pedidos'),
          (pedidos) => Resultados(db.collection('promociones'), (promos) {
                final recientes = [...pedidos]..sort((a, b) => entero(
                        (b.data()['created_time'] as Timestamp?)
                            ?.millisecondsSinceEpoch)
                    .compareTo(entero((a.data()['created_time'] as Timestamp?)
                        ?.millisecondsSinceEpoch)));
                return ListView(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                    children: [
                      Text(traducir(context, 'Administración').toUpperCase(),
                          style: const TextStyle(
                              fontSize: 11,
                              letterSpacing: 2,
                              color: Color(0xff87642b),
                              fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      Text(
                          nombre.isEmpty
                              ? traducir(context, 'Panel')
                              : '${traducir(context, 'Hola')}, $nombre',
                          style: editorial(34)),
                      const SizedBox(height: 20),
                      Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                                child: metrica(
                                    context,
                                    'Pedidos pendientes',
                                    pedidos
                                        .where((p) =>
                                            p.data()['estado'] == 'pendiente')
                                        .length,
                                    Icons.schedule,
                                    const Color(0xff995c0d))),
                            const SizedBox(width: 12),
                            Expanded(
                                child: metrica(
                                    context,
                                    'Productos activos',
                                    productos
                                        .where(
                                            (p) => p.data()['activo'] == true)
                                        .length,
                                    Icons.inventory_2_outlined,
                                    const Color(0xff3b6398)))
                          ]),
                      const SizedBox(height: 12),
                      Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                                child: metrica(
                                    context,
                                    'Productos agotados',
                                    productos
                                        .where((p) =>
                                            unidadesDisponibles(p.data()) == 0)
                                        .length,
                                    Icons.warning_amber_rounded,
                                    const Color(0xffa54c44))),
                            const SizedBox(width: 12),
                            Expanded(
                                child: metrica(
                                    context,
                                    'Promociones activas',
                                    promos
                                        .where((p) =>
                                            etapaPromocion(p.data()) ==
                                            'Activas')
                                        .length,
                                    Icons.local_offer_outlined,
                                    const Color(0xff42724e)))
                          ]),
                      const SizedBox(height: 20),
                      Row(children: [
                        Expanded(
                            child: FilledButton(
                                style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xff8a641e),
                                    minimumSize: const Size(0, 48)),
                                onPressed: () => ejecutar(
                                    context,
                                    () =>
                                        const _Gestion('products', 'Productos')
                                            .editar(context, null)),
                                child: const Etiqueta('Nuevo producto'))),
                        const SizedBox(width: 10),
                        Expanded(
                            child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    minimumSize: const Size(0, 48)),
                                onPressed: () => ejecutar(
                                    context,
                                    () => const _Gestion(
                                            'promociones', 'Promociones')
                                        .editar(context, null)),
                                child: const Etiqueta('Nueva promo')))
                      ]),
                      const SizedBox(height: 18),
                      Row(children: [
                        Expanded(
                            child: Text(traducir(context, 'Últimos pedidos'),
                                style: editorial(23))),
                        TextButton(
                            onPressed: verPedidos,
                            child: const Etiqueta('Ver todos'))
                      ]),
                      if (recientes.isEmpty)
                        const ListTile(
                            title: Etiqueta('Todavía no hay pedidos.')),
                      for (final pedido in recientes.take(4))
                        Card(
                            color: Colors.white,
                            child: ListTile(
                                title: Text(
                                    '#${pedido.id.substring(0, pedido.id.length.clamp(0, 8))}'),
                                subtitle: Text(
                                    '${pedido.data()['cliente_nombre'] ?? '—'} · ${formatoColones(entero(pedido.data()['total']))}'),
                                trailing: EstadoPedido(
                                    estado: '${pedido.data()['estado']}'),
                                onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                        builder: (_) => Scaffold(
                                            appBar: AppBar(
                                                title:
                                                    const Etiqueta('Pedido')),
                                            body: SafeArea(
                                                child: Pedidos(
                                                    admin: true,
                                                    pedidoId: pedido.id))))))),
                    ]);
              })));
}

class _PedidosPanel extends StatefulWidget {
  const _PedidosPanel();
  @override
  State<_PedidosPanel> createState() => _PedidosPanelState();
}

class _PedidosPanelState extends State<_PedidosPanel> {
  String filtro = 'Pendientes';
  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
            child: Text(traducir(context, 'Pedidos'), style: editorial(32))),
        SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(children: [
              for (final s in ['Pendientes', 'Confirmados', 'Historial'])
                Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                        selectedColor: tinta,
                        checkmarkColor: Colors.white,
                        label: Text(traducir(context, s),
                            style: TextStyle(
                                color: filtro == s ? Colors.white : tinta)),
                        selected: filtro == s,
                        onSelected: (_) => setState(() => filtro = s)))
            ])),
        Expanded(child: Pedidos(admin: true, filtroAdmin: filtro)),
      ]);
}

String etapaPromocion(Datos datos) {
  final ahora = DateTime.now(), fin = datos['fin'], inicio = datos['inicio'];
  if (fin is Timestamp && !fin.toDate().isAfter(ahora)) return 'Finalizadas';
  if (datos['activa'] != true) return 'Inactivas';
  if (inicio is Timestamp && inicio.toDate().isAfter(ahora))
    return 'Programadas';
  return 'Activas';
}

class _ListaGestion extends StatefulWidget {
  const _ListaGestion(this.gestion);
  final _Gestion gestion;
  @override
  State<_ListaGestion> createState() => _ListaGestionState();
}

class _ListaGestionState extends State<_ListaGestion> {
  String texto = '', filtro = '';
  @override
  Widget build(BuildContext c) {
    final g = widget.gestion,
        producto = g.grupo == 'products',
        promo = g.grupo == 'promociones';
    final opciones = producto
        ? ['Todos', 'Disponibles', 'Agotados', 'Ocultos']
        : promo
            ? ['Activas', 'Programadas', 'Finalizadas', 'Inactivas']
            : <String>[];
    final seleccion = opciones.contains(filtro) ? filtro : opciones.firstOrNull;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 16, 8),
          child: Row(children: [
            Expanded(child: Text(traducir(c, g.nombre), style: editorial(30))),
            IconButton.filled(
                style: IconButton.styleFrom(backgroundColor: tinta),
                tooltip: traducir(c, 'Agregar'),
                onPressed: () => ejecutar(c, () => g.editar(c, null)),
                icon: const Icon(Icons.add))
          ])),
      if (producto)
        Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
                onChanged: (v) =>
                    setState(() => texto = v.trim().toLowerCase()),
                decoration: InputDecoration(
                    isDense: true,
                    filled: true,
                    fillColor: Colors.white,
                    prefixIcon: const Icon(Icons.search),
                    hintText: traducir(c, 'Buscar por nombre o marca'),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14))))),
      if (opciones.isNotEmpty)
        SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(children: [
              for (final s in opciones)
                Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                        selectedColor: tinta,
                        checkmarkColor: Colors.white,
                        label: Text(traducir(c, s),
                            style: TextStyle(
                                color: seleccion == s ? Colors.white : tinta)),
                        selected: seleccion == s,
                        onSelected: (_) => setState(() => filtro = s)))
            ])),
      Expanded(
          child: Resultados(db.collection(g.grupo), (docs) {
        final filtrados = docs.where((doc) {
          final d = doc.data();
          if (producto &&
              !('${d['nombre'] ?? ''} ${d['marca'] ?? ''}'
                  .toLowerCase()
                  .contains(texto))) return false;
          if (promo) return etapaPromocion(d) == seleccion;
          return switch (seleccion) {
            'Disponibles' => d['activo'] == true && unidadesDisponibles(d) > 0,
            'Agotados' => unidadesDisponibles(d) == 0,
            'Ocultos' => d['activo'] != true,
            _ => true
          };
        }).toList()
          ..sort((a, b) => (a.data()['nombre'] ?? a.id)
              .toString()
              .compareTo((b.data()['nombre'] ?? b.id).toString()));
        if (filtrados.isEmpty)
          return const Center(child: Etiqueta('Sin resultados'));
        return ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 14),
            itemCount: filtrados.length,
            itemBuilder: (_, i) {
              final doc = filtrados[i], d = doc.data();
              return Card(
                  color: Colors.white,
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ListTile(
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 12),
                            leading: producto
                                ? SizedBox(width: 48, child: foto(d, 54))
                                : null,
                            title: Text('${d['nombre'] ?? doc.id}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600)),
                            subtitle: Text(producto
                                ? '${d['marca'] ?? ''} · ${d['categoria'] ?? ''}\n${formatoColones(entero(d['precio']))} · ${traducir(c, 'Stock')}: ${unidadesDisponibles(d)}'
                                : promo
                                    ? '${d['porcentaje'] ?? 0}% · ${traducir(c, etapaPromocion(d))}'
                                    : traducir(
                                        c,
                                        d[g.activo] == true
                                            ? 'Visible'
                                            : 'Oculto')),
                            isThreeLine: producto,
                            onTap: () => ejecutar(c, () => g.editar(c, doc)),
                            trailing: Switch(
                                value: d[g.activo] == true,
                                onChanged: (v) => ejecutar(
                                    c,
                                    () =>
                                        doc.reference.update({g.activo: v})))),
                        if (producto)
                          Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                  onPressed: () =>
                                      ejecutar(c, () => g.variantes(c, doc)),
                                  icon: const Icon(Icons.tune, size: 17),
                                  label: const Etiqueta(
                                      'Gestionar presentaciones'))),
                      ]));
            });
      })),
    ]);
  }
}

class _Gestion extends StatelessWidget {
  const _Gestion(this.grupo, this.nombre, {super.key});
  final String grupo, nombre;
  String get activo => grupo == 'products' ? 'activo' : 'activa';
  @override
  Widget build(BuildContext context) => _ListaGestion(this);
  Future<void> editar(BuildContext context, Ficha? doc) async {
    final inicial = {...?doc?.data()};
    final campos = switch (grupo) {
      'products' => {
          'nombre': 'Nombre',
          'marca': 'Marca',
          'categoria': 'Categoría',
          'aroma': 'Familia olfativa',
          'notas': 'Notas',
          'descripcion': 'Descripción',
          'imagen': 'URL de la imagen',
          'imagenes': 'Fotos adicionales (una URL HTTPS por línea)',
        },
      'promociones' => {
          if (doc == null) 'codigo': 'Código',
          'porcentaje': 'Porcentaje',
          'inicio': 'Desde (AAAA-MM-DD)',
          'fin': 'Hasta (fecha exclusiva)',
          'descripcion_promo': 'Descripción de la promoción',
        },
      _ => {'nombre': 'Nombre'},
    };
    for (final k in ['inicio', 'fin']) {
      final t = inicial[k];
      if (t is Timestamp)
        inicial[k] = t.toDate().toIso8601String().substring(0, 10);
    }
    inicial['descripcion_promo'] = inicial['descripcion'] ?? '';
    if (grupo == 'products')
      inicial['imagenes'] =
          fotosProducto({'imagenes': inicial['imagenes']}).join('\n');
    final valores = await formulario(context, nombre, campos, inicial);
    if (valores == null) return;
    final datos = <String, dynamic>{...valores, if (doc == null) activo: true};
    if (grupo == 'products')
      datos['imagenes'] = (valores['imagenes'] ?? '')
          .split(RegExp(r'\s+'))
          .where((v) => v.isNotEmpty)
          .toSet()
          .toList();
    final col = db.collection(grupo);
    var ref = doc?.reference ?? col.doc();
    if (grupo == 'products' && doc == null)
      datos.addAll({'stock': 0, 'precio': 0, 'activo': false});
    if (grupo == 'promociones') {
      final codigo = (valores['codigo'] ?? doc!.id).toUpperCase();
      if (!RegExp(r'^[A-Z0-9_-]{1,80}$').hasMatch(codigo))
        throw StateError('Usa letras, números, guion o guion bajo.');
      final inicio = DateTime.parse(valores['inicio']!),
          fin = DateTime.parse(valores['fin']!);
      if (!fin.isAfter(inicio))
        throw StateError('La fecha final debe ser posterior a la inicial.');
      if (!context.mounted) return;
      final catalogo = await db.collection('products').get();
      if (!context.mounted) return;
      final seleccion = Set<String>.from(
        inicial['producto_ids'] ?? catalogo.docs.map((p) => p.id),
      );
      final guardar = await showDialog<bool>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (_, refrescar) => AlertDialog(
            title: const Etiqueta('Productos de la promoción'),
            content: SizedBox(
              width: 360,
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final p in catalogo.docs)
                    CheckboxListTile(
                      title: Text('${p.data()['nombre'] ?? p.id}'),
                      value: seleccion.contains(p.id),
                      onChanged: (v) => refrescar(() {
                        if (v == true) {
                          seleccion.add(p.id);
                        } else {
                          seleccion.remove(p.id);
                        }
                      }),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Etiqueta('Cancelar'),
              ),
              FilledButton(
                onPressed:
                    seleccion.isEmpty ? null : () => Navigator.pop(ctx, true),
                child: const Etiqueta('Guardar selección'),
              ),
            ],
          ),
        ),
      );
      if (guardar != true) return;
      datos['descripcion'] = datos.remove('descripcion_promo');
      datos['producto_ids'] = seleccion.toList()..sort();
      ref = col.doc(codigo);
      datos.addAll({
        'codigo': codigo,
        'porcentaje': int.parse(valores['porcentaje']!),
        'inicio': Timestamp.fromDate(inicio),
        'fin': Timestamp.fromDate(fin),
      });
    }
    await db.runTransaction((tx) async {
      if (doc == null && (await tx.get(ref)).exists)
        throw StateError('Ese código ya existe.');
      tx.set(ref, datos, SetOptions(merge: true));
    });
  }

  Future<void> variantes(BuildContext context, Ficha producto) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Etiqueta('${producto.data()['nombre']}'),
        content: SizedBox(
          width: 400,
          child: Resultados(
            db
                .collection('presentaciones')
                .where('producto_id', isEqualTo: producto.id),
            (docs) => SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final v in docs)
                    ListTile(
                      title: Etiqueta(
                        '${v.data()['ml']} ml · ${formatoColones(entero(v.data()['precio']))}',
                      ),
                      subtitle: Etiqueta('Cantidad: ${v.data()['stock']}'),
                      onTap: () =>
                          ejecutar(ctx, () => editarVariante(ctx, producto, v)),
                    ),
                  TextButton(
                    onPressed: () => ejecutar(
                      ctx,
                      () => editarVariante(ctx, producto, null),
                    ),
                    child: const Etiqueta('Agregar presentación'),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Etiqueta('Cerrar'),
          ),
        ],
      ),
    );
  }

  Future<void> editarVariante(BuildContext context, Ficha p, Ficha? v) async {
    final valores = await formulario(
        context,
        'Presentación',
        {
          'ml': 'Volumen (ml)',
          'precio': 'Precio en colones',
          'stock': 'Cantidad',
        },
        v?.data() ?? {});
    if (valores == null) return;
    final ref = v?.reference ?? db.collection('presentaciones').doc();
    final stock = int.parse(valores['stock']!),
        precio = int.parse(valores['precio']!);
    await db.runTransaction((tx) async {
      final producto = (await tx.get(p.reference)).data()!;
      final previa = (await tx.get(ref)).data();
      if (previa != null && previa['stock'] != v?.data()['stock'])
        throw StateError(
          'El inventario cambió. Abre la presentación de nuevo.',
        );
      if (stock < entero(previa?['reservado']))
        throw StateError(
          'La cantidad física no puede ser inferior a las unidades reservadas.',
        );
      tx.set(
          ref,
          {
            'producto_id': p.id,
            'activa': true,
            'stock': stock,
            'precio': precio,
            'ml': int.parse(valores['ml']!),
          },
          SetOptions(merge: true));
      tx.update(p.reference, {
        'stock': entero(producto['stock']) + stock - entero(previa?['stock']),
        'precio': precio,
      });
    });
  }
}
