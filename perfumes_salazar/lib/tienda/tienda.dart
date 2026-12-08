import 'dart:convert';

import 'idioma.dart';
import '../backend/firebase/firebase_config.dart' show entornoLocal;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import '../custom_code/functions/catalogo.dart';
import '../custom_code/widgets/indicador_stock.dart';
import 'package:google_fonts/google_fonts.dart';
import '../custom_code/widgets/estado_pedido.dart';

part 'compra.dart';
part 'administracion.dart';

typedef Datos = Map<String, dynamic>;
typedef Ficha = QueryDocumentSnapshot<Datos>;
final db = FirebaseFirestore.instance;
User? get cliente => FirebaseAuth.instance.currentUser;
DocumentReference<Datos> get perfil => db.collection('users').doc(cliente!.uid);
int entero(dynamic valor) => valor is num ? valor.toInt() : 0;
int unidadesDisponibles(Datos? datos) =>
    (entero(datos?['stock']) - entero(datos?['reservado']))
        .clamp(0, 2147483647)
        .toInt();

bool aplicaProducto(Datos promocion, dynamic id) {
  final elegibles = promocion['producto_ids'];
  return elegibles == null || (elegibles is List && elegibles.contains(id));
}

const tinta = Color(0xff211c19);
const crema = Color(0xfff7f4ef);
const oro = Color(0xffb48942);
const linea = Color(0xffe8e2da);
const suave = Color(0xff746a60);

TextStyle editorial(double size, {Color color = tinta}) =>
    GoogleFonts.playfairDisplay(
        fontSize: size,
        height: 1.15,
        fontWeight: FontWeight.w600,
        color: color);
const marcaTexto = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.2,
    color: Color(0xff89662d));
ThemeData temaBoutique() {
  final forma = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
  const borde = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(14)),
      borderSide: BorderSide(color: linea));
  return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(seedColor: oro).copyWith(
          primary: tinta,
          onPrimary: Colors.white,
          surface: Colors.white,
          onSurface: tinta),
      scaffoldBackgroundColor: crema,
      dividerColor: linea,
      appBarTheme: const AppBarTheme(
          backgroundColor: crema,
          foregroundColor: tinta,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false),
      cardTheme: CardThemeData(
          color: Colors.white,
          shadowColor: Colors.transparent,
          elevation: 0,
          shape: forma,
          margin: const EdgeInsets.only(bottom: 12)),
      listTileTheme:
          const ListTileThemeData(iconColor: suave, tileColor: Colors.white),
      inputDecorationTheme: const InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: borde,
          enabledBorder: borde,
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(14)),
              borderSide: BorderSide(color: oro, width: 1.5)),
          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 15)),
      filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
              minimumSize: const Size(48, 49),
              backgroundColor: tinta,
              foregroundColor: Colors.white,
              shape: forma)),
      outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
              minimumSize: const Size(48, 48),
              shape: forma,
              side: const BorderSide(color: linea))),
      chipTheme: const ChipThemeData(
          backgroundColor: Colors.white,
          selectedColor: tinta,
          showCheckmark: false,
          shape: StadiumBorder(),
          side: BorderSide(color: linea)),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: Colors.white,
          elevation: 1,
          selectedItemColor: Color(0xff89662d),
          unselectedItemColor: suave,
          selectedLabelStyle: const TextStyle(fontSize: 11),
          unselectedLabelStyle: const TextStyle(fontSize: 10)));
}

Widget pastilla(
        BuildContext c, String texto, bool activo, VoidCallback elegir) =>
    ChoiceChip(
        label: Etiqueta(texto,
            style: TextStyle(
                color: activo ? Colors.white : tinta,
                fontWeight: FontWeight.w600)),
        selected: activo,
        onSelected: (_) => elegir());
Widget seccionTitulo(String titulo, [Widget? accion]) => Row(children: [
      Expanded(child: Etiqueta(titulo, style: editorial(23))),
      if (accion != null) accion
    ]);
Widget panel(List<Widget> contenido, {double padding = 16}) => Container(
    width: double.infinity,
    padding: EdgeInsets.all(padding),
    decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(18)),
    child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: contenido));
Color colorFrasco(Datos d) {
  const tonos = [
    Color(0xff526b84),
    Color(0xff945265),
    Color(0xffb88657),
    Color(0xff71918b),
    Color(0xff98758b)
  ];
  return tonos[(d['marca'] ?? d['nombre'] ?? '')
          .toString()
          .runes
          .fold(0, (int n, int v) => n + v) %
      tonos.length];
}

List<String> fotosProducto(Datos d) {
  final fotos = <String>{};
  void incluir(dynamic valor) {
    if (valor is List) {
      for (final item in valor) {
        incluir(item);
      }
      return;
    }
    if (valor is Map) {
      incluir(valor['url']);
      return;
    }
    if (valor is! String) return;
    final url = valor.trim().replaceFirst(
        'https://thumb.wikimedia.org/', 'https://upload.wikimedia.org/');
    if (Uri.tryParse(url)?.isScheme('https') == true) fotos.add(url);
  }

  incluir(d['imagen']);
  incluir(d['imagenes']);
  incluir(d['galeria']);
  return fotos.toList();
}

class Frasco extends StatelessWidget {
  const Frasco(this.tono, {super.key});
  final Color tono;
  @override
  Widget build(BuildContext c) => FittedBox(
      fit: BoxFit.contain,
      child: SizedBox(
          width: 100,
          height: 145,
          child: Column(children: [
            Container(
                width: 40,
                height: 22,
                decoration: BoxDecoration(
                    color: tinta, borderRadius: BorderRadius.circular(4))),
            Container(width: 22, height: 9, color: const Color(0xffb59a72)),
            Container(
                width: 88,
                height: 108,
                decoration: BoxDecoration(
                    color: tono,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white, width: 1.4)),
                alignment: Alignment.center,
                child: Text('PS', style: editorial(22, color: Colors.white70)))
          ])));
}

Widget lamina(Datos d, {String? url}) {
  final tono = colorFrasco(d);
  final dibujo =
      Padding(padding: const EdgeInsets.all(22), child: Frasco(tono));
  return ColoredBox(
      color: Color.lerp(tono, Colors.white, .85)!,
      child: url == null
          ? dibujo
          : LayoutBuilder(
              builder: (c, b) => Center(
                  child: Padding(
                      padding: EdgeInsets.all(b.maxHeight < 100 ? 4 : 12),
                      child: ClipRRect(
                          borderRadius: BorderRadius.circular(9),
                          child: Image.network(url,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => dibujo))))));
}

Widget foto(Datos d, double alto) => SizedBox(
    height: alto,
    child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: lamina(d, url: fotosProducto(d).firstOrNull)));

class BienvenidaBoutique extends StatelessWidget {
  const BienvenidaBoutique({super.key});
  @override
  Widget build(BuildContext c) => Scaffold(
      backgroundColor: tinta,
      body: SafeArea(
          child: LayoutBuilder(
              builder: (c, b) => SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
                  child: Center(
                      child: ConstrainedBox(
                          constraints: BoxConstraints(
                              maxWidth: 460,
                              minHeight: (b.maxHeight - 44)
                                  .clamp(0, double.infinity)
                                  .toDouble()),
                          child: IntrinsicHeight(
                              child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                const Spacer(flex: 2),
                                Center(
                                    child: Container(
                                        width: 94,
                                        height: 94,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                                color: oro, width: 1.5)),
                                        child: Text('PS',
                                            style: editorial(37, color: oro)))),
                                const SizedBox(height: 28),
                                Center(
                                    child: Text('Perfumes Salazar',
                                        textAlign: TextAlign.center,
                                        style: editorial(35,
                                            color: Colors.white))),
                                const SizedBox(height: 15),
                                Text(
                                    traducir(c,
                                        'Tu fragancia ideal, a un toque de distancia. Descubre, guarda y pide tus perfumes favoritos.'),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        color: Color(0xffddd5ca), height: 1.6)),
                                const SizedBox(height: 32),
                                const Spacer(flex: 2),
                                FilledButton(
                                    style: FilledButton.styleFrom(
                                        backgroundColor: oro,
                                        foregroundColor: tinta),
                                    onPressed: () => c.push('/iniciarSesion'),
                                    child: const Etiqueta('Iniciar sesión')),
                                const SizedBox(height: 12),
                                OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                        foregroundColor: Colors.white,
                                        side: const BorderSide(color: suave)),
                                    onPressed: () => c.push('/registro'),
                                    child: const Etiqueta('Crear cuenta')),
                                const SizedBox(height: 6),
                                TextButton(
                                    style: TextButton.styleFrom(
                                        foregroundColor: Colors.white70),
                                    onPressed: () => c.go('/inicio'),
                                    child: const Etiqueta(
                                        'Explorar como invitado'))
                              ]))))))));
}

class Resultados extends StatefulWidget {
  const Resultados(this.consulta, this.construir,
      {super.key, this.avisarSiEsCache = false});
  final bool avisarSiEsCache;
  final Query<Datos> consulta;
  final Widget Function(List<Ficha>) construir;
  @override
  State<Resultados> createState() => _ResultadosState();
}

class _ResultadosState extends State<Resultados> {
  late Stream<QuerySnapshot<Datos>> datos;
  Stream<QuerySnapshot<Datos>> escuchar() =>
      widget.consulta.snapshots(includeMetadataChanges: widget.avisarSiEsCache);

  Widget aviso(String mensaje) => Padding(
        padding: const EdgeInsets.all(12),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Etiqueta(mensaje),
          TextButton.icon(
            onPressed: () => setState(() => datos = escuchar()),
            icon: const Icon(Icons.refresh),
            label: const Etiqueta('Reintentar'),
          ),
        ]),
      );

  @override
  void initState() {
    super.initState();
    datos = escuchar();
  }

  @override
  void didUpdateWidget(Resultados old) {
    super.didUpdateWidget(old);
    if (old.consulta != widget.consulta ||
        old.avisarSiEsCache != widget.avisarSiEsCache) {
      datos = escuchar();
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<QuerySnapshot<Datos>>(
        stream: datos,
        builder: (_, snap) {
          if (snap.hasError) {
            return Center(
                child: aviso(
                    'No se pudieron consultar los datos. Comprueba tu conexión y los permisos.'));
          }
          if (!snap.hasData)
            return const Center(child: CircularProgressIndicator());
          if (widget.avisarSiEsCache && snap.requireData.metadata.isFromCache) {
            final mensaje = aviso(
                'No se pudo confirmar el catálogo en línea. Comprueba tu conexión.');
            if (snap.requireData.docs.isEmpty) return Center(child: mensaje);
            return Column(children: [
              mensaje,
              Expanded(child: widget.construir(snap.requireData.docs)),
            ]);
          }
          return widget.construir(snap.requireData.docs);
        },
      );
}

Future<void> ejecutar(
  BuildContext context,
  Future<void> Function() accion,
) async {
  try {
    await accion();
  } catch (error) {
    if (context.mounted)
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Etiqueta(
            error is StateError
                ? error.message
                : 'No se pudo completar la operación. Revisa tu conexión y vuelve a intentarlo.',
          ),
        ),
      );
  }
}

bool identificar(BuildContext context) {
  if (cliente != null) return true;
  context.push('/iniciarSesion');
  return false;
}

class Tienda extends StatefulWidget {
  const Tienda(this.seccion, {super.key});
  final String seccion;
  @override
  State<Tienda> createState() => _TiendaState();
}

class _TiendaState extends State<Tienda> {
  final busqueda = TextEditingController();
  String categoria = '', marca = '', orden = 'Nombre';
  bool disponibles = false;

  @override
  void dispose() {
    busqueda.dispose();
    super.dispose();
  }

  void limpiarFiltros() {
    setState(() {
      busqueda.clear();
      categoria = '';
      marca = '';
      disponibles = false;
      orden = 'Nombre';
    });
  }

  static const rutas = [
    '/inicio',
    '/catLogo',
    '/favoritos',
    '/carritoDeCompras',
    '/perfilDeUsuario',
  ];
  static const titulos = [
    'Inicio',
    'Catálogo',
    'Favoritos',
    'Carrito',
    'Perfil',
  ];
  static const iconos = [
    Icons.home_outlined,
    Icons.grid_view,
    Icons.favorite_outline,
    Icons.shopping_bag_outlined,
    Icons.person_outline,
  ];
  @override
  Widget build(BuildContext context) {
    final seccion = widget.seccion;
    final indice = titulos.indexOf(seccion);
    Widget cuerpo;
    if (seccion == 'Inicio' || seccion == 'Catálogo') {
      final codigo = GoRouterState.of(context).uri.queryParameters['promocion'];
      cuerpo = codigo == null
          ? catalogo(seccion == 'Inicio')
          : Resultados(
              db.collection('promociones').where('activa', isEqualTo: true),
              (lista) {
              final promo = lista
                  .where((p) => p.id == codigo && vigente(p.data()))
                  .firstOrNull;
              return promo == null
                  ? vacio('La promoción ha finalizado.')
                  : catalogo(false, promo);
            });
    } else if (cliente == null) {
      cuerpo = Center(
        child: FilledButton(
          onPressed: () => context.push('/iniciarSesion'),
          child: Etiqueta(
            'Iniciar sesión para acceder a ${seccion.toLowerCase()}',
          ),
        ),
      );
    } else {
      cuerpo = switch (seccion) {
        'Favoritos' => Resultados(
            perfil.collection('favoritos'),
            (favoritos) => favoritos.isEmpty
                ? vacio('Aún no has guardado perfumes.')
                : Resultados(
                    db.collection('products').where('activo', isEqualTo: true),
                    (productos) => tarjetas(
                      productos
                          .where((p) => favoritos.any((f) => f.id == p.id))
                          .toList(),
                    ),
                  ),
          ),
        'Carrito' ||
        'Confirmar pedido' =>
          Carrito(confirmar: seccion == 'Confirmar pedido'),
        'Mis pedidos' => const PedidosCliente(),
        'Administración' => const Administracion(),
        _ => const Perfil(),
      };
    }
    return Scaffold(
      backgroundColor: crema,
      appBar: seccion=='Administración' && cliente!=null ? null : AppBar(
        title: seccion == 'Inicio' && cliente != null
            ? StreamBuilder<DocumentSnapshot<Datos>>(
                stream: perfil.snapshots(),
                builder: (ctx, s) {
                  final n = (s.data?.data()?['display_name'] ??
                          cliente?.displayName ??
                          '')
                      .toString()
                      .trim()
                      .split(' ')
                      .first;
                  return Text(
                      n.isEmpty
                          ? traducir(context, 'Bienvenido')
                          : '${traducir(context, 'Hola')}, $n',
                      style: editorial(26));
                })
            : Etiqueta(
                seccion == 'Inicio'
                    ? 'Bienvenido'
                    : seccion == 'Perfil'
                        ? 'Mi perfil'
                        : seccion == 'Carrito'
                            ? 'Mi carrito'
                            : seccion,
                style: editorial(26)),
        actions: [
          if (seccion == 'Inicio' || seccion == 'Catálogo')
            IconButton(
                tooltip: traducir(context, 'Carrito'),
                onPressed: () => context.go('/carritoDeCompras'),
                icon: const Icon(Icons.shopping_bag_outlined)),
          const SizedBox(width: 8)
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: SizedBox.expand(child: cuerpo),
          ),
        ),
      ),
      bottomNavigationBar: indice < 0
          ? null
          : BottomNavigationBar(
              type: BottomNavigationBarType.fixed,
              currentIndex: seccion == 'Confirmar pedido'
                  ? 3
                  : indice < 0
                      ? 4
                      : indice,
              selectedItemColor: const Color(0xff795414),
              onTap: (i) => context.go(rutas[i]),
              items: [
                for (var i = 0; i < 5; i++)
                  BottomNavigationBarItem(
                    icon: Icon(iconos[i]),
                    label: traducir(context, titulos[i]),
                  ),
              ],
            ),
    );
  }

  Widget vacio(String texto) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Etiqueta(texto),
            TextButton(
              onPressed: () => context.go('/catLogo'),
              child: const Etiqueta('Explorar catálogo'),
            ),
          ],
        ),
      );
  void abrirCatalogo({String? grupo, bool buscar = false}) =>
      context.push(Uri(path: '/catLogo', queryParameters: {
        if (grupo != null && grupo.isNotEmpty) 'categoria': grupo,
        if (buscar) 'buscar': '1'
      }).toString());
  String? rutaInicial;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final uri = GoRouterState.of(context).uri;
    if (rutaInicial != uri.toString()) {
      rutaInicial = uri.toString();
      categoria = uri.queryParameters['categoria'] ?? '';
    }
  }

  Widget catalogo(bool inicio, [Ficha? promocionSeleccionada]) => Resultados(
      db.collection('products').where('activo', isEqualTo: true),
      (lista) => Resultados(
          db.collection('categorias').where('activa', isEqualTo: true),
          (cat) => Resultados(
                  db.collection('marcas').where('activa', isEqualTo: true),
                  (brands) {
                final cats = {
                  for (final e in cat)
                    if (e.data()['nombre'] is String)
                      e.data()['nombre'] as String
                }.toList()
                  ..sort();
                final marcas = {
                  for (final e in brands)
                    if (e.data()['nombre'] is String)
                      e.data()['nombre'] as String
                }.toList()
                  ..sort();
                final consulta = busqueda.text;
                final visibles = lista.where((p) {
                  final d = p.data();
                  return (promocionSeleccionada == null ||
                          aplicaProducto(promocionSeleccionada.data(), p.id)) &&
                      (categoria.isEmpty || d['categoria'] == categoria) &&
                      (marca.isEmpty || d['marca'] == marca) &&
                      (!disponibles || unidadesDisponibles(d) > 0) &&
                      coincidePerfume(consulta, '${d['nombre']}',
                          '${d['marca']}', '${d['aroma']} ${d['notas']}');
                }).toList();
                visibles.sort((a, b) => orden == 'Nombre'
                    ? '${a.data()['nombre']}'.compareTo('${b.data()['nombre']}')
                    : (orden == 'Menor precio' ? 1 : -1) *
                        entero(a.data()['precio'])
                            .compareTo(entero(b.data()['precio'])));
                Widget categorias() => SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(children: [
                      for (final g in ['', ...cats])
                        Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: pastilla(
                                context,
                                g.isEmpty ? 'Todos' : g,
                                g == categoria,
                                () => inicio
                                    ? abrirCatalogo(grupo: g)
                                    : setState(() => categoria = g)))
                    ]));
                final busquedaUI = TextField(
                    controller: busqueda,
                    readOnly: inicio,
                    autofocus: !inicio &&
                        GoRouterState.of(context)
                                .uri
                                .queryParameters['buscar'] ==
                            '1',
                    onTap: inicio ? () => abrirCatalogo(buscar: true) : null,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                        hintText: traducir(
                            context, 'Buscar por nombre, marca o aroma'),
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: consulta.isEmpty
                            ? null
                            : IconButton(
                                tooltip: traducir(context, 'Limpiar búsqueda'),
                                icon: const Icon(Icons.close),
                                onPressed: () => setState(busqueda.clear))));
                if (inicio) {
                  final destacados = [...lista]..sort((a, b) {
                      int prioridad(Ficha f) =>
                          (f.data()['destacado'] == true ? 2 : 0) +
                          (unidadesDisponibles(f.data()) > 0 ? 1 : 0);
                      final diff = prioridad(b) - prioridad(a);
                      return diff != 0 ? diff : a.id.compareTo(b.id);
                    });
                  return ListView(
                      padding: const EdgeInsets.fromLTRB(20, 2, 20, 24),
                      children: [
                        const Etiqueta('¿Qué aroma buscas hoy?',
                            style: TextStyle(color: suave)),
                        const SizedBox(height: 14),
                        busquedaUI,
                        const SizedBox(height: 20),
                        Promociones(
                            onSeleccionar: (p) => context.push(Uri(
                                    path: '/catLogo',
                                    queryParameters: {'promocion': p.id})
                                .toString())),
                        const SizedBox(height: 22),
                        seccionTitulo('Categorías'),
                        const SizedBox(height: 10),
                        categorias(),
                        const SizedBox(height: 16),
                        seccionTitulo(
                            'Destacados',
                            TextButton(
                                onPressed: () => abrirCatalogo(),
                                child: const Etiqueta('Ver todo'))),
                        const SizedBox(height: 9),
                        if (destacados.isEmpty)
                          const Etiqueta(
                              'No hay perfumes disponibles en esta lista.')
                        else
                          rejilla(destacados.take(4).toList())
                      ]);
                }
                return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                    children: [
                      Row(children: [
                        Expanded(child: busquedaUI),
                        const SizedBox(width: 10),
                        IconButton.filled(
                            tooltip: traducir(context, 'Filtros'),
                            icon: Icon(disponibles || marca.isNotEmpty
                                ? Icons.filter_alt
                                : Icons.tune_rounded),
                            onPressed: () => filtros(marcas))
                      ]),
                      const SizedBox(height: 12),
                      categorias(),
                      if (promocionSeleccionada != null)
                        Align(
                            alignment: Alignment.centerLeft,
                            child: InputChip(
                                label: Text(promocionSeleccionada.id),
                                onDeleted: () => context.go('/catLogo'))),
                      if (marca.isNotEmpty ||
                          disponibles ||
                          categoria.isNotEmpty ||
                          consulta.isNotEmpty ||
                          orden != 'Nombre')
                        Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                                onPressed: limpiarFiltros,
                                icon: const Icon(Icons.clear_all, size: 18),
                                label: const Etiqueta(
                                    'Limpiar búsqueda y filtros'))),
                      Row(children: [
                        Expanded(
                            child: Semantics(
                                liveRegion: true,
                                child: Text(
                                    '${visibles.length} ${traducir(context, visibles.length == 1 ? 'resultado' : 'resultados')}',
                                    style: const TextStyle(color: suave)))),
                        PopupMenuButton<String>(
                            tooltip: traducir(context, 'Ordenar'),
                            initialValue: orden,
                            onSelected: (v) => setState(() => orden = v),
                            itemBuilder: (_) => [
                                  for (final o in [
                                    'Nombre',
                                    'Menor precio',
                                    'Mayor precio'
                                  ])
                                    PopupMenuItem(value: o, child: Etiqueta(o))
                                ],
                            child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Etiqueta(orden,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w600)),
                                      const Icon(Icons.swap_vert, size: 18)
                                    ])))
                      ]),
                      const SizedBox(height: 5),
                      if (visibles.isEmpty)
                        panel([
                          Etiqueta(consulta.trim().isEmpty
                              ? 'No hay perfumes disponibles en esta lista.'
                              : 'No encontramos perfumes con ese nombre')
                        ])
                      else
                        rejilla(visibles)
                    ]);
              })),
      avisarSiEsCache: true);
  Future<void> filtros(List<String> marcas) async {
    var m = marcas.contains(marca) ? marca : '';
    var stock = disponibles;
    final aplicar = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (ctx) => StatefulBuilder(
            builder: (c, refresh) => SafeArea(
                child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          seccionTitulo('Filtros'),
                          const SizedBox(height: 18),
                          DropdownButtonFormField<String>(
                              value: m,
                              decoration: InputDecoration(
                                  labelText: traducir(c, 'Marca')),
                              items: [
                                for (final v in ['', ...marcas])
                                  DropdownMenuItem(
                                      value: v,
                                      child: Etiqueta(
                                          v.isEmpty ? 'Todas las marcas' : v))
                              ],
                              onChanged: (v) => refresh(() => m = v ?? '')),
                          const SizedBox(height: 12),
                          SwitchListTile(
                              title: const Etiqueta('En existencia'),
                              value: stock,
                              onChanged: (v) => refresh(() => stock = v)),
                          const SizedBox(height: 16),
                          FilledButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              child: const Etiqueta('Aplicar filtros'))
                        ])))));
    if (aplicar == true && mounted)
      setState(() {
        marca = m;
        disponibles = stock;
      });
  }

  Widget tarjetas(List<Ficha> lista) =>
      ListView(padding: const EdgeInsets.fromLTRB(16, 2, 16, 24), children: [
        Text(lista.length==1 ? traducir(context,'1 perfume guardado') : '${lista.length} ${traducir(context, 'perfumes guardados')}',
            style: const TextStyle(color: suave)),
        const SizedBox(height: 16),
        if (lista.isNotEmpty) rejilla(lista)
      ]);
  Widget rejilla(List<Ficha> lista) => LayoutBuilder(builder: (c, b) {
        final columnas = b.maxWidth < 275
            ? 1
            : (b.maxWidth < 550 ? 2 : (b.maxWidth < 810 ? 3 : 4));
        const gap = 12.0;
        final ancho = (b.maxWidth - gap * (columnas - 1)) / columnas;
        return Wrap(spacing: gap, runSpacing: gap, children: [
          for (final p in lista) SizedBox(width: ancho, child: tarjeta(p))
        ]);
      });
  Widget tarjeta(Ficha p) {
    final d = p.data();
    final stock = unidadesDisponibles(d);
    void abrir() => context.push(
        Uri(path: '/detalleDeProducto', queryParameters: {'productoRef': p.id})
            .toString());
    return Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
            onTap: abrir,
            child: Padding(
                padding: const EdgeInsets.all(9),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AspectRatio(
                          aspectRatio: 1.04,
                          child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: lamina(d,
                                  url: fotosProducto(d).firstOrNull))),
                      const SizedBox(height: 5),
                      Row(children: [
                        Expanded(
                            child: Text('${d['marca'] ?? ''}'.toUpperCase(),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: marcaTexto)),
                        Favorito(p.reference)
                      ]),
                      Text('${d['nombre'] ?? ''}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 16,
                              height: 1.15,
                              fontWeight: FontWeight.w600)),
                      if (stock <= 0)
                        const Padding(
                            padding: EdgeInsets.only(top: 5),
                            child: Etiqueta('Agotado',
                                style: TextStyle(
                                    color: Color(0xff99463b),
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold))),
                      Row(children: [
                        Expanded(
                            child: Text(formatoColones(entero(d['precio'])),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700))),
                        IconButton(
                            tooltip: traducir(context, 'Elegir presentación'),
                            onPressed: abrir,
                            icon: DecoratedBox(
                                decoration: BoxDecoration(
                                    color: tinta,
                                    borderRadius: BorderRadius.circular(10)),
                                child: const Padding(
                                    padding: EdgeInsets.all(5),
                                    child: Icon(Icons.add,
                                        color: Colors.white, size: 17))))
                      ])
                    ]))));
  }
}

class Favorito extends StatelessWidget {
  const Favorito(this.producto, {super.key});
  final DocumentReference<Datos> producto;
  @override
  Widget build(BuildContext context) {
    if (cliente == null)
      return IconButton(
        tooltip: traducir(context, 'Guardar en favoritos'),
        icon: const Icon(Icons.favorite_border),
        onPressed: () => identificar(context),
      );
    final ref = perfil.collection('favoritos').doc(producto.id);
    return StreamBuilder<DocumentSnapshot<Datos>>(
      stream: ref.snapshots(),
      builder: (_, snap) {
        final guardado = snap.data?.exists == true;
        return IconButton(
          tooltip: traducir(
            context,
            guardado ? 'Quitar de favoritos' : 'Guardar en favoritos',
          ),
          icon: Icon(
            guardado ? Icons.favorite : Icons.favorite_border,
            color: oro,
          ),
          onPressed: !snap.hasData
              ? null
              : () => ejecutar(context, () async {
                    if (guardado) {
                      await ref.delete();
                    } else {
                      await ref.set({
                        'producto_ref': producto,
                        'created_time': FieldValue.serverTimestamp(),
                      });
                    }
                  }),
        );
      },
    );
  }
}

class Detalle extends StatefulWidget {
  const Detalle(this.producto, {super.key});
  final DocumentReference<Datos> producto;
  @override
  State<Detalle> createState() => _EstadoDetallePerfume();
}

class _EstadoDetallePerfume extends State<Detalle> {
  String? seleccion;
  late Stream<DocumentSnapshot<Datos>> ficha;
  DocumentReference<Datos> get producto => widget.producto;

  @override
  void initState() {
    super.initState();
    ficha = producto.snapshots();
  }

  @override
  void didUpdateWidget(Detalle anterior) {
    super.didUpdateWidget(anterior);
    if (producto != anterior.producto) {
      seleccion = null;
      ficha = producto.snapshots();
    }
  }

  int cantidad = 1;
  bool agregando = false;
  Future<void> agregar(Ficha variante, int limite) async {
    if (agregando || !identificar(context)) return;
    setState(() => agregando = true);
    try {
      await ejecutar(context, () async {
        final anterior =
            await perfil.collection('carrito').doc(variante.id).get();
        if (cantidad + entero(anterior.data()?['cantidad']) > limite)
          throw StateError('Ya alcanzaste el máximo disponible.');
        await cambiarCantidad(variante.reference, cantidad);
        if (mounted)
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Etiqueta('Agregado al carrito.')));
      });
    } finally {
      if (mounted) setState(() => agregando = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      body: SafeArea(
          child: Center(
              child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 690),
                  child: StreamBuilder<DocumentSnapshot<Datos>>(
                      stream: ficha,
                      builder: (ctx, snap) {
                        if (snap.hasError ||
                            snap.hasData && snap.data?.data() == null)
                          return Center(
                              child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                const Etiqueta(
                                    'Este producto ya no está disponible.'),
                                TextButton(
                                    onPressed: () => context.go('/catLogo'),
                                    child: const Etiqueta('Volver'))
                              ]));
                        final d = snap.data?.data();
                        if (d == null)
                          return const Center(
                              child: CircularProgressIndicator());
                        return Resultados(
                            db
                                .collection('presentaciones')
                                .where('activa', isEqualTo: true), (vars) {
                          final opciones = vars
                              .where(
                                  (v) => v.data()['producto_id'] == producto.id)
                              .toList()
                            ..sort((a, b) => entero(a.data()['ml'])
                                .compareTo(entero(b.data()['ml'])));
                          final v = opciones
                                  .where((v) => v.id == seleccion)
                                  .firstOrNull ??
                              opciones.firstOrNull;
                          final stock = v == null
                              ? 0
                              : unidadesDisponibles(v.data())
                                  .clamp(0, unidadesDisponibles(d))
                                  .toInt();
                          final limite = stock.clamp(0, 99).toInt();
                          final n = cantidad
                              .clamp(1, limite < 1 ? 1 : limite)
                              .toInt();
                          final notas = d['notas'] is List
                              ? (d['notas'] as List)
                                  .map((e) => e.toString())
                                  .toList()
                              : '${d['notas'] ?? ''}'
                                  .split(RegExp('[,;·]'))
                                  .map((e) => e.trim())
                                  .where((e) => e.isNotEmpty)
                                  .toList();
                          return Column(children: [
                            Expanded(
                                child: ListView(children: [
                              Stack(children: [
                                GaleriaPerfume(
                                    datos: d, key: ValueKey(producto.path)),
                                Positioned(
                                    top: 12,
                                    left: 14,
                                    child: IconButton.filledTonal(
                                        style: IconButton.styleFrom(
                                            backgroundColor: Colors.white),
                                        tooltip: traducir(context, 'Volver'),
                                        icon: const Icon(Icons.arrow_back),
                                        onPressed: () => context.canPop()
                                            ? context.pop()
                                            : context.go('/catLogo'))),
                                Positioned(
                                    top: 12,
                                    right: 14,
                                    child: Material(
                                        color: Colors.white,
                                        shape: const CircleBorder(),
                                        child: Favorito(producto)))
                              ]),
                              Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(22, 20, 22, 26),
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                            '${d['marca'] ?? ''}'.toUpperCase(),
                                            style: marcaTexto),
                                        const SizedBox(height: 10),
                                        Wrap(
                                            alignment:
                                                WrapAlignment.spaceBetween,
                                            spacing: 16,
                                            runSpacing: 6,
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            children: [
                                              Text('${d['nombre'] ?? ''}',
                                                  style: editorial(29)),
                                              Text(
                                                  formatoColones(entero(
                                                      v?.data()['precio'] ??
                                                          d['precio'])),
                                                  style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      fontSize: 20))
                                            ]),
                                        const SizedBox(height: 6),
                                        Text(
                                            [
                                              if ('${d['aroma'] ?? ''}'
                                                  .isNotEmpty)
                                                d['aroma'],
                                              traducir(context,
                                                  '${d['categoria'] ?? 'Sin categoría'}')
                                            ].join(' · '),
                                            style:
                                                const TextStyle(color: suave)),
                                        const SizedBox(height: 10),
                                        IndicadorStock(stock: stock),
                                        const SizedBox(height: 18),
                                        const Etiqueta('Presentación',
                                            style: TextStyle(
                                                fontWeight: FontWeight.bold)),
                                        const SizedBox(height: 6),
                                        if (opciones.isEmpty)
                                          const Etiqueta(
                                              'Sin presentaciones disponibles.'),
                                        Wrap(
                                            spacing: 8,
                                            runSpacing: 8,
                                            children: [
                                              for (final o in opciones)
                                                pastilla(
                                                    context,
                                                    '${o.data()['ml']} ml',
                                                    v?.id == o.id,
                                                    () => setState(() {
                                                          seleccion = o.id;
                                                          cantidad = 1;
                                                        }))
                                            ]),
                                        if ('${d['descripcion'] ?? ''}'
                                            .isNotEmpty)
                                          Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      vertical: 14),
                                              child: Text('${d['descripcion']}',
                                                  style: const TextStyle(
                                                      height: 1.6,
                                                      color: suave))),
                                        if (notas.isNotEmpty) ...[
                                          const Etiqueta('Notas olfativas',
                                              style: TextStyle(
                                                  fontWeight: FontWeight.w600)),
                                          const SizedBox(height: 8),
                                          Wrap(
                                              spacing: 8,
                                              runSpacing: 8,
                                              children: [
                                                for (final nota in notas)
                                                  Container(
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                          horizontal: 13,
                                                          vertical: 9),
                                                      decoration: BoxDecoration(
                                                          color: Colors.white,
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(12),
                                                          border: Border.all(
                                                              color: linea)),
                                                      child: Text(nota))
                                              ])
                                        ],
                                      ]))
                            ])),
                            Container(
                                padding:
                                    const EdgeInsets.fromLTRB(12, 8, 12, 10),
                                decoration: const BoxDecoration(
                                    color: Colors.white,
                                    border:
                                        Border(top: BorderSide(color: linea))),
                                child: Row(children: [
                                  IconButton(
                                      tooltip: traducir(context, 'Disminuir'),
                                      onPressed: n <= 1 || agregando
                                          ? null
                                          : () =>
                                              setState(() => cantidad = n - 1),
                                      icon: const Icon(Icons.remove, size: 18)),
                                  Text('$n'),
                                  IconButton(
                                      tooltip: traducir(context, 'Aumentar'),
                                      onPressed: n >= limite || agregando
                                          ? null
                                          : () =>
                                              setState(() => cantidad = n + 1),
                                      icon: const Icon(Icons.add, size: 18)),
                                  const SizedBox(width: 8),
                                  Expanded(
                                      child: FilledButton.icon(
                                          onPressed: stock < 1 ||
                                                  v == null ||
                                                  agregando
                                              ? null
                                              : () {
                                                  cantidad = n;
                                                  agregar(v, limite);
                                                },
                                          icon: const Icon(
                                              Icons.shopping_bag_outlined,
                                              size: 18),
                                          label: const Etiqueta(
                                              'Agregar al carrito')))
                                ]))
                          ]);
                        });
                      })))));
}

class GaleriaPerfume extends StatefulWidget {
  const GaleriaPerfume({super.key, required this.datos});
  final Datos datos;
  @override
  State<GaleriaPerfume> createState() => _GaleriaPerfumeState();
}

class _GaleriaPerfumeState extends State<GaleriaPerfume> {
  final paginas = PageController();
  int pagina = 0;
  @override
  void dispose() {
    paginas.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) {
    final urls = fotosProducto(widget.datos);
    final total = urls.length + 1;
    final i = pagina.clamp(0, total - 1).toInt();
    final esDibujo = i == urls.length;
    void ir(int n) => paginas.animateToPage(n,
        duration: const Duration(milliseconds: 230), curve: Curves.easeOut);
    return SizedBox(
        height: (MediaQuery.sizeOf(c).height * .36).clamp(235, 365).toDouble(),
        child: Stack(fit: StackFit.expand, children: [
          PageView.builder(
              controller: paginas,
              itemCount: total,
              onPageChanged: (v) => setState(() => pagina = v),
              itemBuilder: (ctx, n) => Semantics(
                  label: n < urls.length
                      ? traducir(c, 'Fotografía del perfume')
                      : traducir(c, 'Ilustración de colección'),
                  child: lamina(widget.datos,
                      url: n < urls.length ? urls[n] : null))),
          Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .94),
                      borderRadius: BorderRadius.circular(24)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (total > 1)
                      IconButton(
                          tooltip: traducir(c, 'Anterior'),
                          onPressed: i > 0 ? () => ir(i - 1) : null,
                          icon: const Icon(Icons.chevron_left, size: 18)),
                    Text(
                        esDibujo
                            ? traducir(c, 'Ilustración de colección')
                            : '${traducir(c, 'Foto')} ${i + 1}/${urls.length}',
                        style: const TextStyle(fontSize: 12, color: suave)),
                    if (total > 1)
                      IconButton(
                          tooltip: traducir(c, 'Siguiente'),
                          onPressed: i + 1 < total ? () => ir(i + 1) : null,
                          icon: const Icon(Icons.chevron_right, size: 18))
                  ])))
        ]));
  }
}

class Promociones extends StatefulWidget {
  const Promociones({super.key, required this.onSeleccionar});
  final ValueChanged<Ficha> onSeleccionar;
  @override
  State<Promociones> createState() => _PromocionesState();
}

class _PromocionesState extends State<Promociones> {
  String? seleccionId;

  @override
  Widget build(BuildContext context) =>
      Resultados(db.collection('promociones').where('activa', isEqualTo: true),
          (docs) {
        final promos = docs.where((p) => vigente(p.data())).toList();
        Widget banner(Ficha? p) => Container(
            margin: const EdgeInsets.only(bottom: 4),
            padding: const EdgeInsets.fromLTRB(20, 22, 16, 18),
            decoration: BoxDecoration(
                color: tinta, borderRadius: BorderRadius.circular(20)),
            child: Row(children: [
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Etiqueta(p == null ? 'COLECCIÓN' : 'PROMOCIÓN DE TEMPORADA',
                        style: const TextStyle(
                            fontSize: 10,
                            letterSpacing: 1.5,
                            color: oro,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 9),
                    Text(
                        p == null
                            ? traducir(context, 'Colección de perfumes')
                            : traducir(context,
                                '${p.data()['porcentaje']} % de descuento'),
                        style: editorial(24, color: Colors.white)),
                    if (p != null &&
                        '${p.data()['descripcion'] ?? ''}'.isNotEmpty)
                      Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text('${p.data()['descripcion']}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white70))),
                    const SizedBox(height: 12),
                    FilledButton(
                        style: FilledButton.styleFrom(
                            backgroundColor: oro,
                            foregroundColor: tinta,
                            minimumSize: const Size(80, 42)),
                        onPressed: () => p == null
                            ? context.push('/catLogo')
                            : widget.onSeleccionar(p),
                        child: Etiqueta(
                            p == null ? 'Explorar catálogo' : 'Ver promoción'))
                  ])),
              const SizedBox(width: 12),
              const SizedBox(width: 54, height: 92, child: Frasco(oro))
            ]));
        if (promos.isEmpty) return banner(null);
      if (promos.length == 1) return banner(promos.first);
      final buscada = promos.indexWhere((p) => p.id == seleccionId);
      final indice = buscada < 0 ? 0 : buscada;
      void mover(int paso) {
        setState(() => seleccionId = promos[(indice + paso) % promos.length].id);
      }
      return Column(
        children: [
          banner(promos[indice]),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                tooltip: traducir(context, 'Anterior'),
                icon: const Icon(Icons.chevron_left),
                onPressed: () => mover(-1),
              ),
              Semantics(liveRegion: true, child: Text('${indice + 1} / ${promos.length}')),
              IconButton(
                tooltip: traducir(context, 'Siguiente'),
                icon: const Icon(Icons.chevron_right),
                onPressed: () => mover(1),
              ),
            ],
          ),
        ],
      );
      });
}

bool vigente(Datos d) {
  final inicio = d['inicio'], fin = d['fin'], ahora = DateTime.now();
  return d['activa'] == true &&
      inicio is Timestamp &&
      fin is Timestamp &&
      !inicio.toDate().isAfter(ahora) &&
      fin.toDate().isAfter(ahora);
}
