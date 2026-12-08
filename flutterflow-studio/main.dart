import 'package:google_fonts/google_fonts.dart';

import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'auth/firebase_auth/firebase_user_provider.dart';
import 'auth/firebase_auth/auth_util.dart';
import 'backend/firebase/firebase_config.dart';
import 'flutter_flow/flutter_flow_util.dart';
import 'flutter_flow/nav/nav.dart';
import 'flutter_flow/internationalization.dart' show FFLocalizationsDelegate;

import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

import 'auth/firebase_auth/google_auth.dart' show googleSignInFunc;
import 'index.dart';

// El marco de teléfono de la vista web puede cubrir el encabezado sin
// comunicar un margen superior. En un dispositivo se respeta el margen real.
Widget protegerEncabezadoMovil(BuildContext context, Widget? child) {
  final pantalla = MediaQuery.of(context);
  if (!kIsWeb ||
      Uri.base.host != 'tm-prod.dreamflow.cloud' ||
      pantalla.size.width >= 600 ||
      pantalla.orientation != Orientation.portrait ||
      pantalla.viewPadding.top > 0) {
    return child ?? const SizedBox.shrink();
  }
  const margenSuperior = 52.0;
  return MediaQuery(
    data: pantalla.copyWith(
      padding: pantalla.padding.copyWith(top: margenSuperior),
      viewPadding: pantalla.viewPadding.copyWith(top: margenSuperior),
    ),
    child: child ?? const SizedBox.shrink(),
  );
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  GoRouter.optionURLReflectsImperativeAPIs = true;
  usePathUrlStrategy();

  await initFirebase();
  final sesion = await FirebaseAuth.instance.authStateChanges().first;
  AppStateNotifier.instance.update(
    PerfumesSalazarFirebaseUser.fromFirebaseUser(sesion),
  );

  await FlutterFlowTheme.initialize();
  await FFLocalizations.initialize();
  await cargarIdioma();

  runApp(AplicacionSalazar());
}

class AplicacionSalazar extends StatefulWidget {
  // This widget is the root of your application.
  @override
  State<AplicacionSalazar> createState() => _EstadoAplicacionSalazar();

  static _EstadoAplicacionSalazar of(BuildContext context) =>
      context.findAncestorStateOfType<_EstadoAplicacionSalazar>()!;
}

class _EstadoAplicacionSalazar extends State<AplicacionSalazar> {
  ThemeMode _themeMode = ThemeMode.light;

  late AppStateNotifier _appStateNotifier;
  late GoRouter _router;
  String getRoute([RouteMatch? routeMatch]) {
    final RouteMatch lastMatch =
        routeMatch ?? _router.routerDelegate.currentConfiguration.last;
    final RouteMatchList matchList = lastMatch is ImperativeRouteMatch
        ? lastMatch.matches
        : _router.routerDelegate.currentConfiguration;
    return matchList.uri.path;
  }

  List<String> getRouteStack() => _router
      .routerDelegate
      .currentConfiguration
      .matches
      .map((e) => getRoute(e))
      .toList();
  late final StreamSubscription<BaseAuthUser> _userSub;
  late final StreamSubscription _tokenSub;

  final authUserSub = authenticatedUserStream.listen((_) {});

  @override
  void initState() {
    super.initState();

    _appStateNotifier = AppStateNotifier.instance;
    _router = crearRutasTienda(_appStateNotifier);
    _userSub = perfumesSalazarFirebaseUserStream().listen((user) {
      _appStateNotifier.update(user);
    });
    _tokenSub = jwtTokenStream.listen((_) {});
    Future.delayed(
      Duration(milliseconds: 1000),
      () => _appStateNotifier.stopShowingSplashImage(),
    );
  }

  @override
  void dispose() {
    authUserSub.cancel();
    _userSub.cancel();
    _tokenSub.cancel();

    super.dispose();
  }

  void setThemeMode(ThemeMode mode) => safeSetState(() {
    _themeMode = mode;
    FlutterFlowTheme.saveThemeMode(mode);
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: idiomaApp,
      builder: (_, idioma, __) => MaterialApp.router(
        locale: idioma,
        debugShowCheckedModeBanner: false,
        builder: protegerEncabezadoMovil,
        title: 'Perfumes Salazar',
        localizationsDelegates: [
          const FFLocalizationsDelegate(),
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('es'), Locale('en')],
        theme: temaBoutique(),
        routerConfig: _router,
      ),
    );
  }
}

typedef Datos = Map<String, dynamic>;
typedef Ficha = QueryDocumentSnapshot<Datos>;
final _salazarDb = FirebaseFirestore.instance;
User? get cliente => FirebaseAuth.instance.currentUser;
DocumentReference<Datos> get perfil =>
    _salazarDb.collection('users').doc(cliente!.uid);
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
      color: color,
    );
const marcaTexto = TextStyle(
  fontSize: 11,
  fontWeight: FontWeight.w700,
  letterSpacing: 1.2,
  color: Color(0xff89662d),
);
ThemeData temaBoutique() {
  final forma = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
  const borde = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(14)),
    borderSide: BorderSide(color: linea),
  );
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: ColorScheme.fromSeed(seedColor: oro).copyWith(
      primary: tinta,
      onPrimary: Colors.white,
      surface: Colors.white,
      onSurface: tinta,
    ),
    scaffoldBackgroundColor: crema,
    dividerColor: linea,
    appBarTheme: const AppBarTheme(
      backgroundColor: crema,
      foregroundColor: tinta,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      shadowColor: Colors.transparent,
      elevation: 0,
      shape: forma,
      margin: const EdgeInsets.only(bottom: 12),
    ),
    listTileTheme: const ListTileThemeData(
      iconColor: suave,
      tileColor: Colors.white,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: borde,
      enabledBorder: borde,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(14)),
        borderSide: BorderSide(color: oro, width: 1.5),
      ),
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 15),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 49),
        backgroundColor: tinta,
        foregroundColor: Colors.white,
        shape: forma,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: forma,
        side: const BorderSide(color: linea),
      ),
    ),
    chipTheme: const ChipThemeData(
      backgroundColor: Colors.white,
      selectedColor: tinta,
      showCheckmark: false,
      shape: StadiumBorder(),
      side: BorderSide(color: linea),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: Colors.white,
      elevation: 1,
      selectedItemColor: Color(0xff89662d),
      unselectedItemColor: suave,
      selectedLabelStyle: const TextStyle(fontSize: 11),
      unselectedLabelStyle: const TextStyle(fontSize: 10),
    ),
  );
}

Widget pastilla(
  BuildContext c,
  String texto,
  bool activo,
  VoidCallback elegir,
) => ChoiceChip(
  label: Etiqueta(
    texto,
    style: TextStyle(
      color: activo ? Colors.white : tinta,
      fontWeight: FontWeight.w600,
    ),
  ),
  selected: activo,
  onSelected: (_) => elegir(),
);
Widget seccionTitulo(String titulo, [Widget? accion]) => Row(
  children: [
    Expanded(child: Etiqueta(titulo, style: editorial(23))),
    if (accion != null) accion,
  ],
);
Widget panel(List<Widget> contenido, {double padding = 16}) => Container(
  width: double.infinity,
  padding: EdgeInsets.all(padding),
  decoration: BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(18),
  ),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: contenido,
  ),
);
Color colorFrasco(Datos d) {
  const tonos = [
    Color(0xff526b84),
    Color(0xff945265),
    Color(0xffb88657),
    Color(0xff71918b),
    Color(0xff98758b),
  ];
  return tonos[(d['marca'] ?? d['nombre'] ?? '').toString().runes.fold(
        0,
        (int n, int v) => n + v,
      ) %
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
      'https://thumb.wikimedia.org/',
      'https://upload.wikimedia.org/',
    );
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
      child: Column(
        children: [
          Container(
            width: 40,
            height: 22,
            decoration: BoxDecoration(
              color: tinta,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          Container(width: 22, height: 9, color: const Color(0xffb59a72)),
          Container(
            width: 88,
            height: 108,
            decoration: BoxDecoration(
              color: tono,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white, width: 1.4),
            ),
            alignment: Alignment.center,
            child: Text('PS', style: editorial(22, color: Colors.white70)),
          ),
        ],
      ),
    ),
  );
}

Widget lamina(Datos d, {String? url}) {
  final tono = colorFrasco(d);
  final dibujo = Padding(
    padding: const EdgeInsets.all(22),
    child: Frasco(tono),
  );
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
                  child: Image.network(
                    url,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => dibujo,
                  ),
                ),
              ),
            ),
          ),
  );
}

Widget foto(Datos d, double alto) => SizedBox(
  height: alto,
  child: ClipRRect(
    borderRadius: BorderRadius.circular(14),
    child: lamina(d, url: fotosProducto(d).firstOrNull),
  ),
);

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
                    .toDouble(),
              ),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Spacer(flex: 2),
                    Center(
                      child: Container(
                        width: 94,
                        height: 94,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: oro, width: 1.5),
                        ),
                        child: Text('PS', style: editorial(37, color: oro)),
                      ),
                    ),
                    const SizedBox(height: 28),
                    Center(
                      child: Text(
                        'Perfumes Salazar',
                        textAlign: TextAlign.center,
                        style: editorial(35, color: Colors.white),
                      ),
                    ),
                    const SizedBox(height: 15),
                    Text(
                      traducir(
                        c,
                        'Tu fragancia ideal, a un toque de distancia. Descubre, guarda y pide tus perfumes favoritos.',
                      ),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xffddd5ca),
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 32),
                    const Spacer(flex: 2),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: oro,
                        foregroundColor: tinta,
                      ),
                      onPressed: () => c.push('/iniciarSesion'),
                      child: const Etiqueta('Iniciar sesión'),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: suave),
                      ),
                      onPressed: () => c.push('/registro'),
                      child: const Etiqueta('Crear cuenta'),
                    ),
                    const SizedBox(height: 6),
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white70,
                      ),
                      onPressed: () => c.go('/inicio'),
                      child: const Etiqueta('Explorar como invitado'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class Resultados extends StatefulWidget {
  const Resultados(
    this.consulta,
    this.construir, {
    super.key,
    this.avisarSiEsCache = false,
  });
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
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Etiqueta(mensaje),
        TextButton.icon(
          onPressed: () => setState(() => datos = escuchar()),
          icon: const Icon(Icons.refresh),
          label: const Etiqueta('Reintentar'),
        ),
      ],
    ),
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
            'No se pudieron consultar los datos. Comprueba tu conexión y los permisos.',
          ),
        );
      }
      if (!snap.hasData)
        return const Center(child: CircularProgressIndicator());
      if (widget.avisarSiEsCache && snap.requireData.metadata.isFromCache) {
        final mensaje = aviso(
          'No se pudo confirmar el catálogo en línea. Comprueba tu conexión.',
        );
        if (snap.requireData.docs.isEmpty) return Center(child: mensaje);
        return Column(
          children: [
            mensaje,
            Expanded(child: widget.construir(snap.requireData.docs)),
          ],
        );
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
            error is StateError ? error.message : 'No se pudo completar la operación. Revisa tu conexión y vuelve a intentarlo.',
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

class _salazarTienda extends StatefulWidget {
  const _salazarTienda(this.seccion, {super.key});
  final String seccion;
  @override
  State<_salazarTienda> createState() => _TiendaState();
}

class _TiendaState extends State<_salazarTienda> {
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
              _salazarDb
                  .collection('promociones')
                  .where('activa', isEqualTo: true),
              (lista) {
                final promo = lista
                    .where((p) => p.id == codigo && vigente(p.data()))
                    .firstOrNull;
                return promo == null
                    ? vacio('La promoción ha finalizado.')
                    : catalogo(false, promo);
              },
            );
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
                  _salazarDb
                      .collection('products')
                      .where('activo', isEqualTo: true),
                  (productos) => tarjetas(
                    productos
                        .where((p) => favoritos.any((f) => f.id == p.id))
                        .toList(),
                  ),
                ),
        ),
        'Carrito' ||
        'Confirmar pedido' => Carrito(confirmar: seccion == 'Confirmar pedido'),
        'Mis pedidos' => const PedidosCliente(),
        'Administración' => const Administracion(),
        _ => const Perfil(),
      };
    }
    return Scaffold(
      backgroundColor: crema,
      appBar: seccion == 'Administración' && cliente != null
          ? null
          : AppBar(
              title: seccion == 'Inicio' && cliente != null
                  ? StreamBuilder<DocumentSnapshot<Datos>>(
                      stream: perfil.snapshots(),
                      builder: (ctx, s) {
                        final n =
                            (s.data?.data()?['display_name'] ??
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
                          style: editorial(26),
                        );
                      },
                    )
                  : Etiqueta(
                      seccion == 'Inicio'
                          ? 'Bienvenido'
                          : seccion == 'Perfil'
                          ? 'Mi perfil'
                          : seccion == 'Carrito'
                          ? 'Mi carrito'
                          : seccion,
                      style: editorial(26),
                    ),
              actions: [
                if (seccion == 'Inicio' || seccion == 'Catálogo')
                  IconButton(
                    tooltip: traducir(context, 'Carrito'),
                    onPressed: () => context.go('/carritoDeCompras'),
                    icon: const Icon(Icons.shopping_bag_outlined),
                  ),
                const SizedBox(width: 8),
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
  void abrirCatalogo({String? grupo, bool buscar = false}) => context.push(
    Uri(
      path: '/catLogo',
      queryParameters: {
        if (grupo != null && grupo.isNotEmpty) 'categoria': grupo,
        if (buscar) 'buscar': '1',
      },
    ).toString(),
  );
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
    _salazarDb.collection('products').where('activo', isEqualTo: true),
    (lista) => Resultados(
      _salazarDb.collection('categorias').where('activa', isEqualTo: true),
      (cat) => Resultados(
        _salazarDb.collection('marcas').where('activa', isEqualTo: true),
        (brands) {
          final cats = {
            for (final e in cat)
              if (e.data()['nombre'] is String) e.data()['nombre'] as String,
          }.toList()..sort();
          final marcas = {
            for (final e in brands)
              if (e.data()['nombre'] is String) e.data()['nombre'] as String,
          }.toList()..sort();
          final consulta = busqueda.text;
          final visibles = lista.where((p) {
            final d = p.data();
            return (promocionSeleccionada == null ||
                    aplicaProducto(promocionSeleccionada.data(), p.id)) &&
                (categoria.isEmpty || d['categoria'] == categoria) &&
                (marca.isEmpty || d['marca'] == marca) &&
                (!disponibles || unidadesDisponibles(d) > 0) &&
                coincidePerfume(
                  consulta,
                  '${d['nombre']}',
                  '${d['marca']}',
                  '${d['aroma']} ${d['notas']}',
                );
          }).toList();
          visibles.sort(
            (a, b) => orden == 'Nombre'
                ? '${a.data()['nombre']}'.compareTo('${b.data()['nombre']}')
                : (orden == 'Menor precio' ? 1 : -1) *
                      entero(a.data()['precio'])
                          .compareTo(entero(b.data()['precio'])),
          );
          Widget categorias() => SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final g in ['', ...cats])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: pastilla(
                      context,
                      g.isEmpty ? 'Todos' : g,
                      g == categoria,
                      () => inicio
                          ? abrirCatalogo(grupo: g)
                          : setState(() => categoria = g),
                    ),
                  ),
              ],
            ),
          );
          final busquedaUI = TextField(
            controller: busqueda,
            readOnly: inicio,
            autofocus:
                !inicio &&
                GoRouterState.of(context).uri.queryParameters['buscar'] == '1',
            onTap: inicio ? () => abrirCatalogo(buscar: true) : null,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: traducir(context, 'Buscar por nombre, marca o aroma'),
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: consulta.isEmpty
                  ? null
                  : IconButton(
                      tooltip: traducir(context, 'Limpiar búsqueda'),
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(busqueda.clear),
                    ),
            ),
          );
          if (inicio) {
            final destacados = [...lista]
              ..sort((a, b) {
                int prioridad(Ficha f) =>
                    (f.data()['destacado'] == true ? 2 : 0) +
                    (unidadesDisponibles(f.data()) > 0 ? 1 : 0);
                final diff = prioridad(b) - prioridad(a);
                return diff != 0 ? diff : a.id.compareTo(b.id);
              });
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 2, 20, 24),
              children: [
                const Etiqueta(
                  '¿Qué aroma buscas hoy?',
                  style: TextStyle(color: suave),
                ),
                const SizedBox(height: 14),
                busquedaUI,
                const SizedBox(height: 20),
                Promociones(
                  onSeleccionar: (p) => context.push(
                    Uri(
                      path: '/catLogo',
                      queryParameters: {'promocion': p.id},
                    ).toString(),
                  ),
                ),
                const SizedBox(height: 22),
                seccionTitulo('Categorías'),
                const SizedBox(height: 10),
                categorias(),
                const SizedBox(height: 16),
                seccionTitulo(
                  'Destacados',
                  TextButton(
                    onPressed: () => abrirCatalogo(),
                    child: const Etiqueta('Ver todo'),
                  ),
                ),
                const SizedBox(height: 9),
                if (destacados.isEmpty)
                  const Etiqueta('No hay perfumes disponibles en esta lista.')
                else
                  rejilla(destacados.take(4).toList()),
              ],
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
            children: [
              Row(
                children: [
                  Expanded(child: busquedaUI),
                  const SizedBox(width: 10),
                  IconButton.filled(
                    tooltip: traducir(context, 'Filtros'),
                    icon: Icon(
                      disponibles || marca.isNotEmpty
                          ? Icons.filter_alt
                          : Icons.tune_rounded,
                    ),
                    onPressed: () => filtros(marcas),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              categorias(),
              if (promocionSeleccionada != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: InputChip(
                    label: Text(promocionSeleccionada.id),
                    onDeleted: () => context.go('/catLogo'),
                  ),
                ),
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
                    label: const Etiqueta('Limpiar búsqueda y filtros'),
                  ),
                ),
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        '${visibles.length} ${traducir(context, visibles.length == 1 ? 'resultado' : 'resultados')}',
                        style: const TextStyle(color: suave),
                      ),
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: traducir(context, 'Ordenar'),
                    initialValue: orden,
                    onSelected: (v) => setState(() => orden = v),
                    itemBuilder: (_) => [
                      for (final o in [
                        'Nombre',
                        'Menor precio',
                        'Mayor precio',
                      ])
                        PopupMenuItem(value: o, child: Etiqueta(o)),
                    ],
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Etiqueta(
                            orden,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const Icon(Icons.swap_vert, size: 18),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              if (visibles.isEmpty)
                panel([
                  Etiqueta(
                    consulta.trim().isEmpty
                        ? 'No hay perfumes disponibles en esta lista.'
                        : 'No encontramos perfumes con ese nombre',
                  ),
                ])
              else
                rejilla(visibles),
            ],
          );
        },
      ),
    ),
    avisarSiEsCache: true,
  );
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
                  decoration: InputDecoration(labelText: traducir(c, 'Marca')),
                  items: [
                    for (final v in ['', ...marcas])
                      DropdownMenuItem(
                        value: v,
                        child: Etiqueta(v.isEmpty ? 'Todas las marcas' : v),
                      ),
                  ],
                  onChanged: (v) => refresh(() => m = v ?? ''),
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  title: const Etiqueta('En existencia'),
                  value: stock,
                  onChanged: (v) => refresh(() => stock = v),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Etiqueta('Aplicar filtros'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (aplicar == true && mounted)
      setState(() {
        marca = m;
        disponibles = stock;
      });
  }

  Widget tarjetas(List<Ficha> lista) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 2, 16, 24),
    children: [
      Text(
        lista.length == 1
            ? traducir(context, '1 perfume guardado')
            : '${lista.length} ${traducir(context, 'perfumes guardados')}',
        style: const TextStyle(color: suave),
      ),
      const SizedBox(height: 16),
      if (lista.isNotEmpty) rejilla(lista),
    ],
  );
  Widget rejilla(List<Ficha> lista) => LayoutBuilder(
    builder: (c, b) {
      final columnas = b.maxWidth < 275
          ? 1
          : (b.maxWidth < 550 ? 2 : (b.maxWidth < 810 ? 3 : 4));
      const gap = 12.0;
      final ancho = (b.maxWidth - gap * (columnas - 1)) / columnas;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final p in lista) SizedBox(width: ancho, child: tarjeta(p)),
        ],
      );
    },
  );
  Widget tarjeta(Ficha p) {
    final d = p.data();
    final stock = unidadesDisponibles(d);
    void abrir() => context.push(
      Uri(
        path: '/detalleDeProducto',
        queryParameters: {'productoRef': p.id},
      ).toString(),
    );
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
                  child: lamina(d, url: fotosProducto(d).firstOrNull),
                ),
              ),
              const SizedBox(height: 5),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${d['marca'] ?? ''}'.toUpperCase(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: marcaTexto,
                    ),
                  ),
                  Favorito(p.reference),
                ],
              ),
              Text(
                '${d['nombre'] ?? ''}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  height: 1.15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (stock <= 0)
                const Padding(
                  padding: EdgeInsets.only(top: 5),
                  child: Etiqueta(
                    'Agotado',
                    style: TextStyle(
                      color: Color(0xff99463b),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      formatoColones(entero(d['precio'])),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  IconButton(
                    tooltip: traducir(context, 'Elegir presentación'),
                    onPressed: abrir,
                    icon: DecoratedBox(
                      decoration: BoxDecoration(
                        color: tinta,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Padding(
                        padding: EdgeInsets.all(5),
                        child: Icon(Icons.add, color: Colors.white, size: 17),
                      ),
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

class _salazarDetalle extends StatefulWidget {
  const _salazarDetalle(this.producto, {super.key});
  final DocumentReference<Datos> producto;
  @override
  State<_salazarDetalle> createState() => _EstadoDetallePerfume();
}

class _EstadoDetallePerfume extends State<_salazarDetalle> {
  String? seleccion;
  late Stream<DocumentSnapshot<Datos>> ficha;
  DocumentReference<Datos> get producto => widget.producto;

  @override
  void initState() {
    super.initState();
    ficha = producto.snapshots();
  }

  @override
  void didUpdateWidget(_salazarDetalle anterior) {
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
        final anterior = await perfil
            .collection('carrito')
            .doc(variante.id)
            .get();
        if (cantidad + entero(anterior.data()?['cantidad']) > limite)
          throw StateError('Ya alcanzaste el máximo disponible.');
        await cambiarCantidad(variante.reference, cantidad);
        if (mounted)
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Etiqueta('Agregado al carrito.')),
          );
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
              if (snap.hasError || snap.hasData && snap.data?.data() == null)
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Etiqueta('Este producto ya no está disponible.'),
                      TextButton(
                        onPressed: () => context.go('/catLogo'),
                        child: const Etiqueta('Volver'),
                      ),
                    ],
                  ),
                );
              final d = snap.data?.data();
              if (d == null)
                return const Center(child: CircularProgressIndicator());
              return Resultados(
                _salazarDb
                    .collection('presentaciones')
                    .where('activa', isEqualTo: true),
                (vars) {
                  final opciones =
                      vars
                          .where((v) => v.data()['producto_id'] == producto.id)
                          .toList()
                        ..sort(
                          (a, b) =>
                              entero(a.data()['ml'])
                                  .compareTo(entero(b.data()['ml'])),
                        );
                  final v =
                      opciones.where((v) => v.id == seleccion).firstOrNull ??
                      opciones.firstOrNull;
                  final stock = v == null
                      ? 0
                      : unidadesDisponibles(v.data())
                            .clamp(0, unidadesDisponibles(d))
                            .toInt();
                  final limite = stock.clamp(0, 99).toInt();
                  final n = cantidad.clamp(1, limite < 1 ? 1 : limite).toInt();
                  final notas = d['notas'] is List
                      ? (d['notas'] as List).map((e) => e.toString()).toList()
                      : '${d['notas'] ?? ''}'
                            .split(RegExp('[,;·]'))
                            .map((e) => e.trim())
                            .where((e) => e.isNotEmpty)
                            .toList();
                  return Column(
                    children: [
                      Expanded(
                        child: ListView(
                          children: [
                            Stack(
                              children: [
                                GaleriaPerfume(
                                  datos: d,
                                  key: ValueKey(producto.path),
                                ),
                                Positioned(
                                  top: 12,
                                  left: 14,
                                  child: IconButton.filledTonal(
                                    style: IconButton.styleFrom(
                                      backgroundColor: Colors.white,
                                    ),
                                    tooltip: traducir(context, 'Volver'),
                                    icon: const Icon(Icons.arrow_back),
                                    onPressed: () => context.canPop()
                                        ? context.pop()
                                        : context.go('/catLogo'),
                                  ),
                                ),
                                Positioned(
                                  top: 12,
                                  right: 14,
                                  child: Material(
                                    color: Colors.white,
                                    shape: const CircleBorder(),
                                    child: Favorito(producto),
                                  ),
                                ),
                              ],
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                22,
                                20,
                                22,
                                26,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${d['marca'] ?? ''}'.toUpperCase(),
                                    style: marcaTexto,
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    alignment: WrapAlignment.spaceBetween,
                                    spacing: 16,
                                    runSpacing: 6,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        '${d['nombre'] ?? ''}',
                                        style: editorial(29),
                                      ),
                                      Text(
                                        formatoColones(
                                          entero(
                                            v?.data()['precio'] ?? d['precio'],
                                          ),
                                        ),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 20,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    [
                                      if ('${d['aroma'] ?? ''}'.isNotEmpty)
                                        d['aroma'],
                                      traducir(
                                        context,
                                        '${d['categoria'] ?? 'Sin categoría'}',
                                      ),
                                    ].join(' · '),
                                    style: const TextStyle(color: suave),
                                  ),
                                  const SizedBox(height: 10),
                                  IndicadorStock(stock: stock),
                                  const SizedBox(height: 18),
                                  const Etiqueta(
                                    'Presentación',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  if (opciones.isEmpty)
                                    const Etiqueta(
                                      'Sin presentaciones disponibles.',
                                    ),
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
                                          }),
                                        ),
                                    ],
                                  ),
                                  if ('${d['descripcion'] ?? ''}'.isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 14,
                                      ),
                                      child: Text(
                                        '${d['descripcion']}',
                                        style: const TextStyle(
                                          height: 1.6,
                                          color: suave,
                                        ),
                                      ),
                                    ),
                                  if (notas.isNotEmpty) ...[
                                    const Etiqueta(
                                      'Notas olfativas',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        for (final nota in notas)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 13,
                                              vertical: 9,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              border: Border.all(color: linea),
                                            ),
                                            child: Text(nota),
                                          ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          border: Border(top: BorderSide(color: linea)),
                        ),
                        child: Row(
                          children: [
                            IconButton(
                              tooltip: traducir(context, 'Disminuir'),
                              onPressed: n <= 1 || agregando
                                  ? null
                                  : () => setState(() => cantidad = n - 1),
                              icon: const Icon(Icons.remove, size: 18),
                            ),
                            Text('$n'),
                            IconButton(
                              tooltip: traducir(context, 'Aumentar'),
                              onPressed: n >= limite || agregando
                                  ? null
                                  : () => setState(() => cantidad = n + 1),
                              icon: const Icon(Icons.add, size: 18),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: stock < 1 || v == null || agregando
                                    ? null
                                    : () {
                                        cantidad = n;
                                        agregar(v, limite);
                                      },
                                icon: const Icon(
                                  Icons.shopping_bag_outlined,
                                  size: 18,
                                ),
                                label: const Etiqueta('Agregar al carrito'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    ),
  );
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
    void ir(int n) => paginas.animateToPage(
      n,
      duration: const Duration(milliseconds: 230),
      curve: Curves.easeOut,
    );
    return SizedBox(
      height: (MediaQuery.sizeOf(c).height * .36).clamp(235, 365).toDouble(),
      child: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            controller: paginas,
            itemCount: total,
            onPageChanged: (v) => setState(() => pagina = v),
            itemBuilder: (ctx, n) => Semantics(
              label: n < urls.length
                  ? traducir(c, 'Fotografía del perfume')
                  : traducir(c, 'Ilustración de colección'),
              child: lamina(
                widget.datos,
                url: n < urls.length ? urls[n] : null,
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .94),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (total > 1)
                    IconButton(
                      tooltip: traducir(c, 'Anterior'),
                      onPressed: i > 0 ? () => ir(i - 1) : null,
                      icon: const Icon(Icons.chevron_left, size: 18),
                    ),
                  Text(
                    esDibujo
                        ? traducir(c, 'Ilustración de colección')
                        : '${traducir(c, 'Foto')} ${i + 1}/${urls.length}',
                    style: const TextStyle(fontSize: 12, color: suave),
                  ),
                  if (total > 1)
                    IconButton(
                      tooltip: traducir(c, 'Siguiente'),
                      onPressed: i + 1 < total ? () => ir(i + 1) : null,
                      icon: const Icon(Icons.chevron_right, size: 18),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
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
  Widget build(BuildContext context) => Resultados(
    _salazarDb.collection('promociones').where('activa', isEqualTo: true),
    (docs) {
      final promos = docs.where((p) => vigente(p.data())).toList();
      Widget banner(Ficha? p) => Container(
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.fromLTRB(20, 22, 16, 18),
        decoration: BoxDecoration(
          color: tinta,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Etiqueta(
                    p == null ? 'COLECCIÓN' : 'PROMOCIÓN DE TEMPORADA',
                    style: const TextStyle(
                      fontSize: 10,
                      letterSpacing: 1.5,
                      color: oro,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(
                    p == null
                        ? traducir(context, 'Colección de perfumes')
                        : traducir(
                            context,
                            '${p.data()['porcentaje']} % de descuento',
                          ),
                    style: editorial(24, color: Colors.white),
                  ),
                  if (p != null &&
                      '${p.data()['descripcion'] ?? ''}'.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        '${p.data()['descripcion']}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ),
                  const SizedBox(height: 12),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: oro,
                      foregroundColor: tinta,
                      minimumSize: const Size(80, 42),
                    ),
                    onPressed: () =>
                        p == null ? context.push('/catLogo') : widget.onSeleccionar(p),
                    child: Etiqueta(
                      p == null ? 'Explorar catálogo' : 'Ver promoción',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            const SizedBox(width: 54, height: 92, child: Frasco(oro)),
          ],
        ),
      );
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
    },
  );
}

bool vigente(Datos d) {
  final inicio = d['inicio'], fin = d['fin'], ahora = DateTime.now();
  return d['activa'] == true &&
      inicio is Timestamp &&
      fin is Timestamp &&
      !inicio.toDate().isAfter(ahora) &&
      fin.toDate().isAfter(ahora);
}

Future<void> cambiarCantidad(
  DocumentReference<Datos> variante,
  int incremento,
) async {
  final linea = perfil.collection('carrito').doc(variante.id);
  await _salazarDb.runTransaction((tx) async {
    final v = (await tx.get(variante)).data();
    final anterior = (await tx.get(linea)).data();
    final cantidad = entero(anterior?['cantidad']) + incremento;
    if (cantidad <= 0) {
      tx.delete(linea);
      return;
    }
    if (v == null ||
        v['activa'] != true ||
        !cantidadDisponible(cantidad, unidadesDisponibles(v)) ||
        cantidad > 99)
      throw StateError('No hay suficientes unidades disponibles.');
    tx.set(linea, {'presentacion_ref': variante, 'cantidad': cantidad});
  });
}

Future<Datos> llamar(String funcion, Datos datos) async {
  final token = await cliente!.getIdToken();
  final project = Firebase.app().options.projectId;
  final url = entornoLocal
      ? Uri.http('127.0.0.1:5001', '/$project/us-central1/$funcion')
      : Uri.https('us-central1-$project.cloudfunctions.net', '/$funcion');
  final respuesta = await http
      .post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'data': datos}),
      )
      .timeout(const Duration(seconds: 30));
  if (respuesta.statusCode != 200) {
    String mensaje =
        'El servicio de pedidos no está disponible. Tu carrito se conserva.';
    try {
      mensaje = jsonDecode(respuesta.body)['error']['message'] as String;
    } catch (_) {}
    throw StateError(mensaje);
  }
  return Map<String, dynamic>.from(jsonDecode(respuesta.body)['result'] as Map);
}

Widget opcionPedido(
  String texto,
  IconData icono,
  bool seleccionado,
  VoidCallback? tocar,
) => Container(
  margin: const EdgeInsets.symmetric(vertical: 4),
  decoration: BoxDecoration(
    border: Border.all(color: seleccionado ? oro : linea),
    borderRadius: BorderRadius.circular(15),
  ),
  child: ListTile(
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
    leading: Icon(
      seleccionado ? Icons.radio_button_checked : Icons.radio_button_off,
      color: seleccionado ? oro : suave,
    ),
    title: Etiqueta(texto),
    trailing: Icon(icono, size: 19),
    onTap: tocar,
  ),
);

class Carrito extends StatefulWidget {
  const Carrito({required this.confirmar, super.key});
  final bool confirmar;
  @override
  State<Carrito> createState() => _CarritoState();
}

class _CarritoState extends State<Carrito> {
  final cupon = TextEditingController();
  bool enviando = false;
  String? firmaSolicitud, solicitudPendiente;
  String codigo = '', errorCupon = '';
  String? entrega, pago;
  final direccion = TextEditingController();
  bool direccionEditada = false, inicializado = false;
  Datos? recibo;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (inicializado) return;
    inicializado = true;
    codigo = GoRouterState.of(context).uri.queryParameters['cupon'] ?? '';
    cupon.text = codigo;
    if (widget.confirmar)
      ejecutar(context, () async {
        final datos = (await perfil.get()).data();
        if (mounted && !direccionEditada)
          direccion.text = datos?['direccion'] as String? ?? '';
      });
  }

  Future<void> quitar(Ficha linea) async {
    if (await confirmarAccion(context, '¿Quitar este artículo del carrito?')) {
      await linea.reference.delete();
    }
  }

  @override
  void dispose() {
    direccion.dispose();
    cupon.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pedido = recibo;
    if (pedido != null)
      return ListView(
        padding: const EdgeInsets.fromLTRB(22, 35, 22, 22),
        children: [
          const CircleAvatar(
            radius: 34,
            backgroundColor: Color(0xffe4f0e7),
            child: Icon(
              Icons.check_rounded,
              size: 36,
              color: Color(0xff326b53),
            ),
          ),
          const SizedBox(height: 20),
          Center(child: Etiqueta('Pedido enviado', style: editorial(30))),
          const SizedBox(height: 8),
          Center(
            child: SelectableText('#${pedido['pedidoId']}', style: marcaTexto),
          ),
          const SizedBox(height: 22),
          panel([
            for (final linea in pedido['resumen'])
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(linea),
              ),
            const Divider(),
            Etiqueta(
              pedido['entrega'] == 'domicilio'
                  ? 'Envío a domicilio'
                  : 'Retiro en tienda',
            ),
            if (pedido['entrega'] == 'domicilio')
              Text('${pedido['direccion']}'),
            Etiqueta(pedido['pago'] == 'sinpe' ? 'SINPE Móvil' : 'Efectivo'),
            const Divider(),
            Etiqueta('Subtotal: ${formatoColones(pedido['subtotal'])}'),
            Etiqueta('Descuento: ${formatoColones(pedido['descuento'])}'),
            Text(
              'Total: ${formatoColones(pedido['total'])}',
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
          ]),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => context.go('/misPedidos'),
            child: const Etiqueta('Ver mis pedidos'),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () => context.go('/catLogo'),
            child: const Etiqueta('Seguir comprando'),
          ),
        ],
      );
    return Resultados(perfil.collection('carrito'), (lineas) {
      if (lineas.isEmpty)
        return Center(
          child: TextButton(
            onPressed: () => context.go('/catLogo'),
            child: const Etiqueta('Carrito vacío · Explorar catálogo'),
          ),
        );
      return Resultados(
        _salazarDb
            .collection('presentaciones')
            .where('activa', isEqualTo: true),
        (variantes) => Resultados(
          _salazarDb.collection('products').where('activo', isEqualTo: true),
          (productos) => Resultados(
            _salazarDb
                .collection('promociones')
                .where('activa', isEqualTo: true),
            (promos) {
              final vs = {for (final v in variantes) v.id: v.data()};
              final ps = {for (final p in productos) p.id: p.data()};
              final promo = promos
                  .where((p) => p.id == codigo && vigente(p.data()))
                  .firstOrNull;
              final subtotal = lineas.fold<int>(
                0,
                (t, l) =>
                    t +
                    calcularSubtotal(
                      entero(vs[l.id]?['precio']),
                      entero(l.data()['cantidad']),
                    ),
              );
              int subtotalElegible(Ficha? oferta) => oferta == null
                  ? 0
                  : lineas.fold<int>(0, (total, l) {
                      final v = vs[l.id];
                      if (v == null ||
                          !aplicaProducto(oferta.data(), v['producto_id']))
                        return total;
                      return total +
                          calcularSubtotal(
                            entero(v['precio']),
                            entero(l.data()['cantidad']),
                          );
                    });
              final baseDescuento = subtotalElegible(promo);
              final descuento = calcularDescuento(
                baseDescuento,
                entero(promo?.data()['porcentaje']),
              );
              final disponibles = lineas.every(
                (l) =>
                    ps.containsKey(vs[l.id]?['producto_id']) &&
                    cantidadDisponible(
                      entero(l.data()['cantidad']),
                      unidadesDisponibles(vs[l.id]),
                    ),
              );
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (widget.confirmar) ...[
                    seccionTitulo('Datos de contacto'),
                    const SizedBox(height: 10),
                    StreamBuilder<DocumentSnapshot<Datos>>(
                      stream: perfil.snapshots(),
                      builder: (c, s) {
                        final d = s.data?.data() ?? {};
                        return panel([
                          Text(
                            '${d['display_name'] ?? ''}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            [
                              d['phone_number'],
                              cliente?.email,
                            ].whereType<String>().join(' · '),
                          ),
                        ]);
                      },
                    ),
                    const SizedBox(height: 18),
                  ],
                  for (final l in lineas)
                    Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                        leading: SizedBox(
                          width: 50,
                          height: 58,
                          child: foto(ps[vs[l.id]?['producto_id']] ?? {}, 58),
                        ),
                        title: Etiqueta(
                          '${ps[vs[l.id]?['producto_id']]?['nombre'] ?? 'Producto no disponible'} · ${vs[l.id]?['ml'] ?? '—'} ml',
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Etiqueta(
                              'Precio: ${formatoColones(entero(vs[l.id]?['precio']))}',
                            ),
                            Etiqueta('Cantidad: ${l.data()['cantidad']}'),
                            Text(
                              'Subtotal: ${formatoColones(calcularSubtotal(entero(vs[l.id]?['precio']), entero(l.data()['cantidad'])))}',
                            ),
                            if (!widget.confirmar)
                              Wrap(
                                children: [
                                  IconButton(
                                    tooltip: traducir(context, 'Disminuir'),
                                    icon: const Icon(Icons.remove),
                                    onPressed: () => ejecutar(
                                      context,
                                      () async {
                                        if (entero(l.data()['cantidad']) == 1) {
                                          await quitar(l);
                                        } else {
                                          await cambiarCantidad(
                                            _salazarDb
                                                .collection('presentaciones')
                                                .doc(l.id),
                                            -1,
                                          );
                                        }
                                      },
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: traducir(context, 'Aumentar'),
                                    icon: const Icon(Icons.add),
                                    onPressed: () => ejecutar(
                                      context,
                                      () => cambiarCantidad(
                                        _salazarDb
                                            .collection('presentaciones')
                                            .doc(l.id),
                                        1,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: traducir(context, 'Quitar'),
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: () =>
                                        ejecutar(context, () => quitar(l)),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                  if (!disponibles)
                    const Etiqueta(
                      'Revisa los artículos agotados antes de confirmar.',
                    ),
                  ...[
                    TextField(
                      controller: cupon,
                      decoration: InputDecoration(
                        labelText: traducir(context, 'Código de promoción'),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        final nuevo = cupon.text.trim().toUpperCase();
                        final oferta = promos
                            .where((p) => p.id == nuevo && vigente(p.data()))
                            .firstOrNull;
                        setState(() {
                          if (nuevo.isEmpty) {
                            codigo = '';
                            errorCupon = '';
                          } else if (oferta == null ||
                              subtotalElegible(oferta) == 0) {
                            errorCupon = oferta == null
                                ? 'Código no válido'
                                : 'El código no aplica a estos productos.';
                          } else {
                            codigo = nuevo;
                            errorCupon = '';
                          }
                        });
                      },
                      child: const Etiqueta('Aplicar código'),
                    ),
                    if (codigo.isNotEmpty)
                      Text("${traducir(context, 'Código aplicado')}: $codigo"),
                    if (errorCupon.isNotEmpty) Etiqueta(errorCupon),
                    if (codigo.isNotEmpty && baseDescuento == 0)
                      const Etiqueta('Revisa o quita el cupón aplicado.'),
                  ],
                  if (widget.confirmar) ...[
                    seccionTitulo('Entrega'),
                    const SizedBox(height: 6),
                    for (final v in ['domicilio', 'retiro'])
                      opcionPedido(
                        v == 'domicilio'
                            ? 'Envío a domicilio'
                            : 'Retiro en tienda',
                        Icons.local_shipping_outlined,
                        entrega == v,
                        enviando ? null : () => setState(() => entrega = v),
                      ),
                    if (entrega == 'domicilio')
                      TextField(
                        controller: direccion,
                        maxLength: 500,
                        decoration: InputDecoration(
                          labelText: traducir(context, 'Dirección de entrega'),
                        ),
                        onChanged: (_) => direccionEditada = true,
                      ),
                    const SizedBox(height: 16),
                    seccionTitulo('Método de pago'),
                    const SizedBox(height: 6),
                    for (final v in ['sinpe', 'efectivo'])
                      opcionPedido(
                        v == 'sinpe' ? 'SINPE Móvil' : 'Efectivo',
                        v == 'sinpe'
                            ? Icons.smartphone
                            : Icons.payments_outlined,
                        pago == v,
                        enviando ? null : () => setState(() => pago = v),
                      ),
                  ],
                  const SizedBox(height: 14),
                  panel([
                    Etiqueta('Subtotal: ${formatoColones(subtotal)}'),
                    const SizedBox(height: 8),
                    Etiqueta('Descuento: ${formatoColones(descuento)}'),
                    Etiqueta(
                      'Total: ${formatoColones(subtotal - descuento)}',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ]),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed:
                        !disponibles ||
                            enviando ||
                            (codigo.isNotEmpty && baseDescuento == 0)
                        ? null
                        : () => ejecutar(context, () async {
                            if (!widget.confirmar) {
                              context.push(
                                Uri(
                                  path: '/confirmarPedido',
                                  queryParameters: codigo.isEmpty
                                      ? null
                                      : {'cupon': codigo},
                                ).toString(),
                              );
                              return;
                            }
                            if (enviando) return;
                            if (entrega == null || pago == null)
                              throw StateError(
                                'Elige la entrega y la forma de pago.',
                              );
                            final destino = entrega == 'domicilio'
                                ? direccion.text.trim()
                                : '';
                            if (entrega == 'domicilio' && destino.isEmpty)
                              throw StateError(
                                'Agrega una dirección de entrega.',
                              );
                            final resumen = [
                              for (final l in lineas)
                                '${ps[vs[l.id]?['producto_id']]?['nombre']} · ${vs[l.id]?['ml']} ml × ${l.data()['cantidad']}',
                            ];
                            setState(() => enviando = true);
                            try {
                              final firma = jsonEncode([
                                cliente!.uid,
                                codigo,
                                entrega,
                                pago,
                                destino,
                                subtotal - descuento,
                                for (final l in lineas)
                                  [l.id, l.data()['cantidad']],
                              ]);
                              if (firma != firmaSolicitud) {
                                firmaSolicitud = firma;
                                solicitudPendiente = _salazarDb
                                    .collection('pedidos')
                                    .doc()
                                    .id;
                              }
                              final solicitud = solicitudPendiente!;
                              final resultado = await llamar('crearPedido', {
                                'versionCompra': 2,
                                'entrega': entrega,
                                'pago': pago,
                                'direccion': destino,
                                'solicitudId': solicitud,
                                'items': [
                                  for (final l in lineas)
                                    {
                                      'presentacionId': l.id,
                                      'cantidad': l.data()['cantidad'],
                                    },
                                ],
                                if (codigo.isNotEmpty) 'codigo': codigo,
                                'desdeCarrito': true,
                                'totalEsperado': subtotal - descuento,
                              });
                              if (mounted)
                                setState(
                                  () => recibo = {
                                    ...resultado,
                                    'resumen': resumen,
                                    'subtotal': subtotal,
                                    'descuento': descuento,
                                    'entrega': entrega,
                                    'pago': pago == 'sinpe'
                                        ? 'SINPE Móvil'
                                        : 'Efectivo',
                                    'direccion': destino,
                                  },
                                );
                            } finally {
                              if (mounted) setState(() => enviando = false);
                            }
                          }),
                    child: Etiqueta(
                      enviando
                          ? 'Enviando…'
                          : widget.confirmar
                          ? 'Enviar solicitud de pedido'
                          : 'Revisar pedido',
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      );
    });
  }
}

String fechaPedido(dynamic value) {
  if (value is! Timestamp) return 'Fecha sin registrar';
  final fecha = value.toDate().toLocal();
  String dos(int n) => n.toString().padLeft(2, '0');
  return '${dos(fecha.day)}/${dos(fecha.month)}/${fecha.year} ${dos(fecha.hour)}:${dos(fecha.minute)}';
}

class PedidosCliente extends StatefulWidget {
  const PedidosCliente({super.key});
  @override
  State<PedidosCliente> createState() => _PedidosClienteState();
}

class _PedidosClienteState extends State<PedidosCliente> {
  String filtro = 'Todos';
  @override
  Widget build(BuildContext c) => Resultados(
    _salazarDb.collection('pedidos').where('user_ref', isEqualTo: perfil),
    (lista) {
      final pedidos = [...lista]
        ..sort(
          (a, b) =>
              entero(
                (b.data()['created_time'] as Timestamp?)
                    ?.millisecondsSinceEpoch,
              ).compareTo(
                entero(
                  (a.data()['created_time'] as Timestamp?)
                      ?.millisecondsSinceEpoch,
                ),
              ),
        );
      final visibles = pedidos.where(
        (p) =>
            filtro == 'Todos' ||
            (filtro == 'Entregados'
                ? p.data()['estado'] == 'entregado'
                : !['entregado', 'cancelado'].contains(p.data()['estado'])),
      );
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final f in ['Todos', 'En proceso', 'Entregados'])
                pastilla(c, f, f == filtro, () => setState(() => filtro = f)),
            ],
          ),
          const SizedBox(height: 16),
          if (visibles.isEmpty)
            panel([const Etiqueta('Todavía no hay pedidos.')]),
          for (final p in visibles)
            Card(
              child: ListTile(
                contentPadding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                leading: const Icon(Icons.inventory_2_outlined, color: oro),
                title: Text(
                  '#${p.id}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  [
                    fechaPedido(p.data()['created_time']),
                    traducir(
                      c,
                      '${p.data()['estado'] ?? ''}'.replaceAll('_', ' '),
                    ),
                    formatoColones(entero(p.data()['total'])),
                  ].join(' · '),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  c,
                  MaterialPageRoute(
                    builder: (_) => DetallePedidoCliente(p.reference),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}

class DetallePedidoCliente extends StatelessWidget {
  const DetallePedidoCliente(this.ref, {super.key});
  final DocumentReference<Datos> ref;
  @override
  Widget build(BuildContext c) => Scaffold(
    appBar: AppBar(title: Etiqueta('Pedido', style: editorial(24))),
    body: StreamBuilder<DocumentSnapshot<Datos>>(
      stream: ref.snapshots(),
      builder: (ctx, snap) {
        if (snap.hasError)
          return const Center(child: Etiqueta('No se pudo cargar el pedido.'));
        if (!snap.hasData)
          return const Center(child: CircularProgressIndicator());
        final d = snap.data!.data();
        if (d == null || d['user_ref'] != perfil)
          return const Center(child: Etiqueta('No se pudo cargar el pedido.'));
        final pasos = d['estado'] == 'cancelado'
            ? ['pendiente', 'cancelado']
            : ['pendiente', 'confirmado', 'en_preparacion', 'entregado'];
        final fechas = d['seguimiento'] is Map ? d['seguimiento'] as Map : {};
        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            SelectableText('#${ref.id}', style: marcaTexto),
            const SizedBox(height: 14),
            panel([
              seccionTitulo('Estado del pedido'),
              const SizedBox(height: 12),
              for (final e in pasos)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    fechas[e] != null || e == d['estado']
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    color: fechas[e] != null || e == d['estado']
                        ? const Color(0xff397266)
                        : linea,
                  ),
                  title: Etiqueta(e.replaceAll('_', ' ')),
                  subtitle: fechas[e] != null
                      ? Text(fechaPedido(fechas[e]))
                      : null,
                ),
            ]),
            const SizedBox(height: 12),
            panel([
              seccionTitulo('Productos'),
              const SizedBox(height: 10),
              for (final item in d['items'] ?? [])
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('${item['nombre']} · ${item['ml']} ml'),
                  subtitle: Etiqueta('Cantidad: ${item['cantidad']}'),
                  trailing: Text(
                    formatoColones(
                      entero(item['precio_unitario']) *
                          entero(item['cantidad']),
                    ),
                  ),
                ),
              if (d['entrega'] != null)
                Etiqueta(
                  d['entrega'] == 'domicilio'
                      ? 'Envío a domicilio'
                      : 'Retiro en tienda',
                ),
              if (d['pago'] != null)
                Etiqueta(d['pago'] == 'sinpe' ? 'SINPE Móvil' : 'Efectivo'),
              if (d['entrega'] == 'domicilio' && d['direccion'] != null)
                Text('${d['direccion']}'),
              const Divider(),
              Etiqueta('Descuento: ${formatoColones(entero(d['descuento']))}'),
              const SizedBox(height: 8),
              Text(
                'Total: ${formatoColones(entero(d['total']))}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ]),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              icon: const Icon(Icons.chat_outlined),
              label: const Etiqueta('Contactar a la tienda por WhatsApp'),
              onPressed: () => ejecutar(c, () async {
                final numero = const String.fromEnvironment(
                  'WHATSAPP_COMERCIO',
                  defaultValue: '50689852121',
                ).replaceAll(RegExp(r'[^0-9]'), '');
                if (!await launchUrl(
                  Uri.https('wa.me', '/$numero', {
                    'text':
                        'Consulta sobre mi pedido de Perfumes Salazar: ${ref.id}.',
                  }),
                  mode: LaunchMode.externalApplication,
                ))
                  throw StateError('No se pudo abrir WhatsApp.');
              }),
            ),
            if (d['estado'] == 'pendiente')
              TextButton(
                onPressed: () => ejecutar(c, () async {
                  if (await confirmarAccion(
                    c,
                    '¿Cancelar este pedido y devolver las unidades al inventario?',
                  ))
                    await llamar('cancelarPedido', {'pedidoId': ref.id});
                }),
                child: const Etiqueta('Cancelar pedido'),
              ),
          ],
        );
      },
    ),
  );
}

class Pedidos extends StatelessWidget {
  const Pedidos({
    super.key,
    this.admin = false,
    this.pedidoId,
    this.filtroAdmin,
  });
  final String? pedidoId, filtroAdmin;
  final bool admin;
  @override
  Widget build(BuildContext context) {
    final todos = _salazarDb.collection('pedidos');
    return Resultados(admin ? todos : todos.where('user_ref', isEqualTo: perfil), (
      lista,
    ) {
      lista =
          lista.where((p) {
            if (pedidoId != null) return p.id == pedidoId;
            final estado = p.data()['estado'];
            return switch (filtroAdmin) {
              'Pendientes' => estado == 'pendiente',
              'Confirmados' =>
                estado == 'confirmado' || estado == 'en_preparacion',
              'Historial' => estado == 'entregado' || estado == 'cancelado',
              _ => true,
            };
          }).toList()..sort((a, b) {
            final pa = a.data()['estado'] == 'pendiente',
                pb = b.data()['estado'] == 'pendiente';
            if (admin && pa != pb) return pa ? -1 : 1;
            return entero(
              (b.data()['created_time'] as Timestamp?)?.millisecondsSinceEpoch,
            ).compareTo(
              entero(
                (a.data()['created_time'] as Timestamp?)
                    ?.millisecondsSinceEpoch,
              ),
            );
          });
      if (lista.isEmpty)
        return const Center(child: Etiqueta('Todavía no hay pedidos.'));
      return ListView(
        padding: const EdgeInsets.all(14),
        children: [
          for (final p in lista)
            Card(
              child: ExpansionTile(
                initiallyExpanded: pedidoId != null,
                title: Etiqueta(
                  'Pedido ${p.id.substring(0, p.id.length.clamp(0, 8))}',
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    EstadoPedido(estado: '${p.data()['estado']}'),
                    Etiqueta(fechaPedido(p.data()['created_time'])),
                    Text('Total: ${formatoColones(entero(p.data()['total']))}'),
                    if (admin)
                      Text(
                        '${traducir(context, 'Cliente')}: ${p.data()['cliente_nombre'] ?? (p.data()['user_ref'] as DocumentReference?)?.id ?? '—'}',
                      ),
                  ],
                ),
                children: [
                  if (p.data()['entrega'] != null)
                    Text(
                      '${traducir(context, 'Entrega')}: ${traducir(context, p.data()['entrega'] == 'domicilio' ? 'Envío a domicilio' : 'Retiro en tienda')} · ${traducir(context, 'Pago')}: ${traducir(context, p.data()['pago'] == 'sinpe' ? 'SINPE Móvil' : 'Efectivo')}',
                    ),
                  if ((p.data()['direccion'] ?? '') != '')
                    Text(
                      '${traducir(context, 'Dirección')}: ${p.data()['direccion']}',
                    ),
                  for (final estado in [
                    'pendiente',
                    'confirmado',
                    'en_preparacion',
                    'entregado',
                    'cancelado',
                  ])
                    if (p.data()['seguimiento']?[estado] is Timestamp)
                      Text(
                        '${traducir(context, estado.replaceAll('_', ' '))} · ${fechaPedido(p.data()['seguimiento'][estado])}',
                      ),
                  for (final item in p.data()['items'] ?? [])
                    ListTile(
                      title: Etiqueta('${item['nombre']} · ${item['ml']} ml'),
                      subtitle: Etiqueta(
                        'Cantidad: ${item['cantidad']} · Precio: ${formatoColones(entero(item['precio_unitario']))}',
                      ),
                    ),
                  Etiqueta(
                    'Total: ${formatoColones(entero(p.data()['total']))}',
                  ),
                  if (!admin && p.data()['estado'] == 'pendiente')
                    TextButton(
                      onPressed: () => ejecutar(context, () async {
                        if (await confirmarAccion(
                          context,
                          '¿Cancelar este pedido y devolver las unidades al inventario?',
                        ))
                          await llamar('cancelarPedido', {'pedidoId': p.id});
                      }),
                      child: const Etiqueta('Cancelar pedido'),
                    ),
                  if (admin && siguiente.containsKey(p.data()['estado']))
                    FilledButton(
                      onPressed: () => ejecutar(context, () async {
                        await llamar('avanzarPedido', {
                          'pedidoId': p.id,
                          'estado': siguiente[p.data()['estado']],
                        });
                      }),
                      child: Etiqueta(
                        'Marcar como ${siguiente[p.data()['estado']]?.replaceAll('_', ' ')}',
                      ),
                    ),
                  TextButton(
                    onPressed: () => ejecutar(context, () async {
                      final numero = const String.fromEnvironment(
                        'WHATSAPP_COMERCIO',
                        defaultValue: '50689852121',
                      ).replaceAll(RegExp(r'[^0-9]'), '');
                      final url = Uri.https('wa.me', '/$numero', {
                        'text':
                            'Consulta sobre mi pedido de Perfumes Salazar: ${p.id}.',
                      });
                      if (!await launchUrl(
                        url,
                        mode: LaunchMode.externalApplication,
                      )) {
                        if (!await launchUrl(
                          url,
                          mode: LaunchMode.platformDefault,
                        ))
                          throw StateError('No se pudo abrir WhatsApp.');
                      }
                    }),
                    child: const Etiqueta('Contactar a la tienda por WhatsApp'),
                  ),
                ],
              ),
            ),
        ],
      );
    });
  }

  static const siguiente = {
    'pendiente': 'confirmado',
    'confirmado': 'en_preparacion',
    'en_preparacion': 'entregado',
  };
}

Future<bool> confirmarAccion(BuildContext context, String mensaje) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Etiqueta(mensaje),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Etiqueta('Volver'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Etiqueta('Confirmar'),
          ),
        ],
      ),
    ) ??
    false;

class Perfil extends StatelessWidget {
  const Perfil({super.key});
  @override
  Widget build(BuildContext context) => StreamBuilder<DocumentSnapshot<Datos>>(
    stream: perfil.snapshots(),
    builder: (_, snap) {
      final data = snap.data?.data() ?? {};
      return ListView(
        padding: const EdgeInsets.all(20),
        children: [
          panel([
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: tinta,
                  foregroundColor: oro,
                  radius: 27,
                  child: Text(
                    (data['display_name'] ?? cliente?.displayName ?? 'PS')
                        .toString()
                        .trim()
                        .split(RegExp(r'\s+'))
                        .where((v) => v.isNotEmpty)
                        .take(2)
                        .map((v) => v.characters.first.toUpperCase())
                        .join(),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${data['display_name'] ?? cliente?.displayName ?? ''}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        [cliente?.email, data['phone_number']]
                            .whereType<String>()
                            .where((s) => s.isNotEmpty)
                            .join(' · '),
                        style: const TextStyle(color: suave),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ]),
          const SizedBox(height: 16),
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: const Etiqueta('Editar información personal'),
            onTap: () => ejecutar(context, () async {
              final nuevo = await formulario(context, 'Mi perfil', {
                'display_name': 'Nombre',
                'phone_number': 'Teléfono',
                'direccion': 'Dirección de entrega',
              }, data);
              if (nuevo != null)
                await perfil.set({
                  ...nuevo,
                  'uid': cliente!.uid,
                }, SetOptions(merge: true));
            }),
          ),
          ListTile(
            leading: const Icon(Icons.receipt_long_outlined),
            title: const Etiqueta('Mis pedidos'),
            onTap: () => context.push('/misPedidos'),
          ),
          ListTile(
            leading: const Icon(Icons.favorite_outline),
            title: const Etiqueta('Favoritos'),
            onTap: () => context.go('/favoritos'),
          ),
          ListTile(
            leading: const Icon(Icons.location_on_outlined),
            title: const Etiqueta('Dirección de entrega'),
            subtitle: Text('${data['direccion'] ?? ''}'),
            onTap: () => ejecutar(context, () async {
              final valor = await formulario(context, 'Dirección de entrega', {
                'direccion': 'Dirección de entrega',
              }, data);
              if (valor != null)
                await perfil.set(valor, SetOptions(merge: true));
            }),
          ),
          ListTile(
            leading: const Icon(Icons.translate),
            title: const Etiqueta('Idioma de la aplicación'),
            trailing: DropdownButton<String>(
              value: idiomaApp.value.languageCode,
              items: const [
                DropdownMenuItem(value: 'es', child: Text('Español')),
                DropdownMenuItem(value: 'en', child: Text('English')),
              ],
              onChanged: (v) => ejecutar(context, () => cambiarIdioma(v!)),
            ),
          ),
          if (data['role'] == 'admin')
            ListTile(
              title: const Etiqueta('Panel de administración'),
              onTap: () => context.push('/panelDeAdministraciN'),
            ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Etiqueta('Cerrar sesión'),
            onTap: () => ejecutar(context, () async {
              await FirebaseAuth.instance.signOut();
              if (context.mounted) context.go('/bienvenida');
            }),
          ),
        ],
      );
    },
  );
}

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
    'Más',
  ];
  static const iconos = [
    Icons.dashboard_outlined,
    Icons.inventory_2_outlined,
    Icons.receipt_long_outlined,
    Icons.local_offer_outlined,
    Icons.more_horiz,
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
              label: const Etiqueta('Reintentar'),
            ),
          );
        if (!snap.hasData && snap.connectionState == ConnectionState.waiting)
          return const Center(child: CircularProgressIndicator());
        if (snap.data?.data()?['role'] != 'admin')
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Etiqueta('Acceso reservado al personal administrador.'),
                TextButton(
                  onPressed: () => context.go('/perfilDeUsuario'),
                  child: const Etiqueta('Mi perfil'),
                ),
              ],
            ),
          );
        final nombre =
            (snap.data?.data()?['display_name'] ?? cliente?.displayName ?? '')
                .toString()
                .trim()
                .split(RegExp(r'\s+'))
                .first;
        return Column(
          children: [
            Expanded(
              child: switch (indice) {
                0 => _Resumen(nombre: nombre, verPedidos: () => abrir(2)),
                1 => const _Gestion('products', 'Productos'),
                2 => const _PedidosPanel(),
                3 => const _Gestion('promociones', 'Promociones'),
                _ =>
                  auxiliar.isEmpty
                      ? ListView(
                          padding: const EdgeInsets.all(20),
                          children: [
                            Text(
                              traducir(context, 'Más'),
                              style: editorial(32),
                            ),
                            for (final s in ['Categorías', 'Marcas'])
                              Card(
                                color: Colors.white,
                                child: ListTile(
                                  title: Etiqueta(s),
                                  trailing: const Icon(Icons.chevron_right),
                                  onTap: () => setState(() => auxiliar = s),
                                ),
                              ),
                            ListTile(
                              leading: const Icon(Icons.person_outline),
                              title: const Etiqueta('Mi perfil'),
                              onTap: () => context.go('/perfilDeUsuario'),
                            ),
                          ],
                        )
                      : Column(
                          children: [
                            Align(
                              alignment: Alignment.centerLeft,
                              child: BackButton(
                                onPressed: () => setState(() => auxiliar = ''),
                              ),
                            ),
                            Expanded(
                              child: _Gestion(
                                auxiliar == 'Marcas' ? 'marcas' : 'categorias',
                                auxiliar,
                                key: ValueKey(auxiliar),
                              ),
                            ),
                          ],
                        ),
              },
            ),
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
                    label: traducir(context, paginas[i]),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _Resumen extends StatelessWidget {
  const _Resumen({required this.nombre, required this.verPedidos});
  final String nombre;
  final VoidCallback verPedidos;
  Widget metrica(
    BuildContext c,
    String nombre,
    int valor,
    IconData icono,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withAlpha(25),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icono, color: color, size: 20),
          ),
          const SizedBox(height: 9),
          Text(
            '$valor',
            style: const TextStyle(
              color: tinta,
              fontSize: 26,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            traducir(c, nombre),
            style: const TextStyle(color: suave, fontSize: 13),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Resultados(
    _salazarDb.collection('products'),
    (productos) => Resultados(
      _salazarDb.collection('pedidos'),
      (pedidos) => Resultados(_salazarDb.collection('promociones'), (promos) {
        final recientes = [...pedidos]
          ..sort(
            (a, b) =>
                entero(
                  (b.data()['created_time'] as Timestamp?)
                      ?.millisecondsSinceEpoch,
                ).compareTo(
                  entero(
                    (a.data()['created_time'] as Timestamp?)
                        ?.millisecondsSinceEpoch,
                  ),
                ),
          );
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          children: [
            Text(
              traducir(context, 'Administración').toUpperCase(),
              style: const TextStyle(
                fontSize: 11,
                letterSpacing: 2,
                color: Color(0xff87642b),
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              nombre.isEmpty
                  ? traducir(context, 'Panel')
                  : '${traducir(context, 'Hola')}, $nombre',
              style: editorial(34),
            ),
            const SizedBox(height: 20),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: metrica(
                    context,
                    'Pedidos pendientes',
                    pedidos
                        .where((p) => p.data()['estado'] == 'pendiente')
                        .length,
                    Icons.schedule,
                    const Color(0xff995c0d),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: metrica(
                    context,
                    'Productos activos',
                    productos.where((p) => p.data()['activo'] == true).length,
                    Icons.inventory_2_outlined,
                    const Color(0xff3b6398),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: metrica(
                    context,
                    'Productos agotados',
                    productos
                        .where((p) => unidadesDisponibles(p.data()) == 0)
                        .length,
                    Icons.warning_amber_rounded,
                    const Color(0xffa54c44),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: metrica(
                    context,
                    'Promociones activas',
                    promos
                        .where((p) => etapaPromocion(p.data()) == 'Activas')
                        .length,
                    Icons.local_offer_outlined,
                    const Color(0xff42724e),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xff8a641e),
                      minimumSize: const Size(0, 48),
                    ),
                    onPressed: () => ejecutar(
                      context,
                      () => const _Gestion(
                        'products',
                        'Productos',
                      ).editar(context, null),
                    ),
                    child: const Etiqueta('Nuevo producto'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      minimumSize: const Size(0, 48),
                    ),
                    onPressed: () => ejecutar(
                      context,
                      () => const _Gestion(
                        'promociones',
                        'Promociones',
                      ).editar(context, null),
                    ),
                    child: const Etiqueta('Nueva promo'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Text(
                    traducir(context, 'Últimos pedidos'),
                    style: editorial(23),
                  ),
                ),
                TextButton(
                  onPressed: verPedidos,
                  child: const Etiqueta('Ver todos'),
                ),
              ],
            ),
            if (recientes.isEmpty)
              const ListTile(title: Etiqueta('Todavía no hay pedidos.')),
            for (final pedido in recientes.take(4))
              Card(
                color: Colors.white,
                child: ListTile(
                  title: Text(
                    '#${pedido.id.substring(0, pedido.id.length.clamp(0, 8))}',
                  ),
                  subtitle: Text(
                    '${pedido.data()['cliente_nombre'] ?? '—'} · ${formatoColones(entero(pedido.data()['total']))}',
                  ),
                  trailing: EstadoPedido(
                    width: 120,
                    estado: '${pedido.data()['estado']}',
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => Scaffold(
                        appBar: AppBar(title: const Etiqueta('Pedido')),
                        body: SafeArea(
                          child: Pedidos(admin: true, pedidoId: pedido.id),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      }),
    ),
  );
}

class _PedidosPanel extends StatefulWidget {
  const _PedidosPanel();
  @override
  State<_PedidosPanel> createState() => _PedidosPanelState();
}

class _PedidosPanelState extends State<_PedidosPanel> {
  String filtro = 'Pendientes';
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
        child: Text(traducir(context, 'Pedidos'), style: editorial(32)),
      ),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            for (final s in ['Pendientes', 'Confirmados', 'Historial'])
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  selectedColor: tinta,
                  checkmarkColor: Colors.white,
                  label: Text(
                    traducir(context, s),
                    style: TextStyle(color: filtro == s ? Colors.white : tinta),
                  ),
                  selected: filtro == s,
                  onSelected: (_) => setState(() => filtro = s),
                ),
              ),
          ],
        ),
      ),
      Expanded(child: Pedidos(admin: true, filtroAdmin: filtro)),
    ],
  );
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(traducir(c, g.nombre), style: editorial(30)),
              ),
              IconButton.filled(
                style: IconButton.styleFrom(backgroundColor: tinta),
                tooltip: traducir(c, 'Agregar'),
                onPressed: () => ejecutar(c, () => g.editar(c, null)),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
        ),
        if (producto)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => texto = v.trim().toLowerCase()),
              decoration: InputDecoration(
                isDense: true,
                filled: true,
                fillColor: Colors.white,
                prefixIcon: const Icon(Icons.search),
                hintText: traducir(c, 'Buscar por nombre o marca'),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        if (opciones.isNotEmpty)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                for (final s in opciones)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      selectedColor: tinta,
                      checkmarkColor: Colors.white,
                      label: Text(
                        traducir(c, s),
                        style: TextStyle(
                          color: seleccion == s ? Colors.white : tinta,
                        ),
                      ),
                      selected: seleccion == s,
                      onSelected: (_) => setState(() => filtro = s),
                    ),
                  ),
              ],
            ),
          ),
        Expanded(
          child: Resultados(_salazarDb.collection(g.grupo), (docs) {
            final filtrados =
                docs.where((doc) {
                  final d = doc.data();
                  if (producto &&
                      !('${d['nombre'] ?? ''} ${d['marca'] ?? ''}'
                          .toLowerCase()
                          .contains(texto)))
                    return false;
                  if (promo) return etapaPromocion(d) == seleccion;
                  return switch (seleccion) {
                    'Disponibles' =>
                      d['activo'] == true && unidadesDisponibles(d) > 0,
                    'Agotados' => unidadesDisponibles(d) == 0,
                    'Ocultos' => d['activo'] != true,
                    _ => true,
                  };
                }).toList()..sort(
                  (a, b) => (a.data()['nombre'] ?? a.id).toString().compareTo(
                    (b.data()['nombre'] ?? b.id).toString(),
                  ),
                );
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
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                        ),
                        leading: producto
                            ? SizedBox(width: 48, child: foto(d, 54))
                            : null,
                        title: Text(
                          '${d['nombre'] ?? doc.id}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          producto
                              ? '${d['marca'] ?? ''} · ${d['categoria'] ?? ''}\n${formatoColones(entero(d['precio']))} · ${traducir(c, 'Stock')}: ${unidadesDisponibles(d)}'
                              : promo
                              ? '${d['porcentaje'] ?? 0}% · ${traducir(c, etapaPromocion(d))}'
                              : traducir(
                                  c,
                                  d[g.activo] == true ? 'Visible' : 'Oculto',
                                ),
                        ),
                        isThreeLine: producto,
                        onTap: () => ejecutar(c, () => g.editar(c, doc)),
                        trailing: Switch(
                          value: d[g.activo] == true,
                          onChanged: (v) => ejecutar(
                            c,
                            () => doc.reference.update({g.activo: v}),
                          ),
                        ),
                      ),
                      if (producto)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () =>
                                ejecutar(c, () => g.variantes(c, doc)),
                            icon: const Icon(Icons.tune, size: 17),
                            label: const Etiqueta('Gestionar presentaciones'),
                          ),
                        ),
                    ],
                  ),
                );
              },
            );
          }),
        ),
      ],
    );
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
      inicial['imagenes'] = fotosProducto({'imagenes': inicial['imagenes']})
          .join('\n');
    final valores = await formulario(context, nombre, campos, inicial);
    if (valores == null) return;
    final datos = <String, dynamic>{...valores, if (doc == null) activo: true};
    if (grupo == 'products')
      datos['imagenes'] = (valores['imagenes'] ?? '')
          .split(RegExp(r'\s+'))
          .where((v) => v.isNotEmpty)
          .toSet()
          .toList();
    final col = _salazarDb.collection(grupo);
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
      final catalogo = await _salazarDb.collection('products').get();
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
                onPressed: seleccion.isEmpty
                    ? null
                    : () => Navigator.pop(ctx, true),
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
    await _salazarDb.runTransaction((tx) async {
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
            _salazarDb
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
    final valores = await formulario(context, 'Presentación', {
      'ml': 'Volumen (ml)',
      'precio': 'Precio en colones',
      'stock': 'Cantidad',
    }, v?.data() ?? {});
    if (valores == null) return;
    final ref = v?.reference ?? _salazarDb.collection('presentaciones').doc();
    final stock = int.parse(valores['stock']!),
        precio = int.parse(valores['precio']!);
    await _salazarDb.runTransaction((tx) async {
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
      tx.set(ref, {
        'producto_id': p.id,
        'activa': true,
        'stock': stock,
        'precio': precio,
        'ml': int.parse(valores['ml']!),
      }, SetOptions(merge: true));
      tx.update(p.reference, {
        'stock': entero(producto['stock']) + stock - entero(previa?['stock']),
        'precio': precio,
      });
    });
  }
}

class _salazarAcceso extends StatefulWidget {
  const _salazarAcceso(this.modo, {super.key});
  final String modo;
  @override
  State<_salazarAcceso> createState() => _AccesoState();
}

class _AccesoState extends State<_salazarAcceso> {
  final form = GlobalKey<FormState>();
  final correo = TextEditingController(), clave = TextEditingController();
  bool ocupado = false, ocultar = true;
  final nombre = TextEditingController(), telefono = TextEditingController();
  User? perfilPendiente;
  bool acepta = false;
  String mensaje = '';
  @override
  void dispose() {
    nombre.dispose();
    telefono.dispose();
    correo.dispose();
    clave.dispose();
    super.dispose();
  }

  Future<void> enviar({bool google = false}) async {
    if (ocupado || (!google && !form.currentState!.validate())) return;
    setState(() {
      ocupado = true;
      mensaje = '';
    });
    try {
      final auth = FirebaseAuth.instance;
      await auth.setLanguageCode(idiomaApp.value.languageCode);
      if (widget.modo == 'Recuperar contraseña' && !google) {
        await auth.sendPasswordResetEmail(email: correo.text.trim());
        if (mounted)
          setState(
            () => mensaje = 'Si tienes una cuenta, recibirás un enlace para restablecer tu contraseña.',
          );
        return;
      }
      final registro = widget.modo == 'Crear cuenta';
      if (kIsWeb && perfilPendiente == null) {
        await auth.setPersistence(Persistence.LOCAL);
      }
      User? usuario = perfilPendiente;
      if (usuario == null) {
        final cred = google
            ? await googleSignInFunc()
            : registro
            ? await auth.createUserWithEmailAndPassword(
                email: correo.text.trim(),
                password: clave.text,
              )
            : await auth.signInWithEmailAndPassword(
                email: correo.text.trim(),
                password: clave.text,
              );
        usuario = cred?.user;
        if (usuario == null) return;
      }
      final user = usuario;
      if (registro && !google) perfilPendiente = user;
      final ref = FirebaseFirestore.instance.collection('users').doc(user.uid);
      final listo = await FirebaseFirestore.instance.runTransaction((tx) async {
        final existente = await tx.get(ref);
        if (existente.exists) return true;
        if ((!registro || google) && perfilPendiente == null) return false;
        tx.set(ref, {
          'uid': user.uid,
          'email': user.email,
          'display_name': nombre.text.trim(),
          'phone_number': telefono.text.trim(),
          'role': 'cliente',
          'created_time': FieldValue.serverTimestamp(),
        });
        return true;
      });
      if (!listo && mounted) {
        setState(() {
          perfilPendiente = user;
          if (nombre.text.isEmpty) nombre.text = user.displayName ?? '';
        });
        return;
      }
      if (mounted) context.go('/inicio');
    } on FirebaseAuthException catch (e) {
      if (mounted)
        setState(
          () => mensaje = switch (e.code) {
            'email-already-in-use' => 'Este correo ya tiene una cuenta',
            'weak-password' => 'La contraseña es demasiado corta.',
            'popup-closed-by-user' => 'Se cerró el acceso con Google.',
            'network-request-failed' => 'Revisa tu conexión a Internet.',
            _ => 'No se pudo iniciar la operación. Revisa los datos e inténtalo de nuevo.',
          },
        );
    } catch (_) {
      if (mounted)
        setState(
          () => mensaje = 'No se pudo cargar el perfil. Comprueba la conexión y los permisos.',
        );
    } finally {
      if (mounted) setState(() => ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final registro = widget.modo == 'Crear cuenta',
        recuperar = widget.modo == 'Recuperar contraseña';
    final completar = perfilPendiente != null;
    return Scaffold(
      backgroundColor: crema,
      appBar: AppBar(
        leading: IconButton(
          tooltip: traducir(context, 'Volver'),
          icon: const Icon(Icons.arrow_back),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/bienvenida'),
        ),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Form(
              key: form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  Etiqueta(
                    completar
                        ? 'Completar perfil'
                        : widget.modo == 'Iniciar sesión'
                        ? 'Bienvenido de nuevo'
                        : widget.modo,
                    style: editorial(30),
                  ),
                  if (!recuperar)
                    Etiqueta(
                      registro || completar
                          ? 'Regístrate para guardar favoritos y enviar tus solicitudes de pedido.'
                          : 'Inicia sesión para ver tus favoritos, tu carrito y tus pedidos.',
                      style: const TextStyle(color: suave, height: 1.45),
                    ),
                  if (registro || completar) ...[
                    TextFormField(
                      controller: nombre,
                      textCapitalization: TextCapitalization.words,
                      autofillHints: const [AutofillHints.name],
                      decoration: InputDecoration(
                        labelText: traducir(context, 'Nombre'),
                      ),
                      validator: (v) => (v ?? '').trim().isEmpty
                          ? traducir(context, 'Ingresa tu nombre.')
                          : null,
                    ),
                    TextFormField(
                      controller: telefono,
                      keyboardType: TextInputType.phone,
                      autofillHints: const [AutofillHints.telephoneNumber],
                      decoration: InputDecoration(
                        labelText: traducir(context, 'Teléfono'),
                      ),
                      validator: (v) =>
                          RegExp(r'^\+?[0-9]{8,15}$').hasMatch(
                            (v ?? '').replaceAll(RegExp(r'[\s()-]'), ''),
                          )
                          ? null
                          : traducir(context, 'Ingresa un teléfono válido.'),
                    ),
                  ],
                  if (!completar)
                    TextFormField(
                      controller: correo,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      decoration: InputDecoration(
                        labelText: traducir(context, 'Correo electrónico'),
                      ),
                      validator: (v) =>
                          RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                              .hasMatch((v ?? '').trim())
                          ? null
                          : traducir(context, 'Ingresa un correo válido.'),
                    ),
                  if (!recuperar && !completar)
                    TextFormField(
                      controller: clave,
                      obscureText: ocultar,
                      decoration: InputDecoration(
                        labelText: traducir(context, 'Contraseña'),
                        suffixIcon: IconButton(
                          icon: Icon(
                            ocultar ? Icons.visibility : Icons.visibility_off,
                          ),
                          onPressed: () => setState(() => ocultar = !ocultar),
                        ),
                      ),
                      validator: (v) => (v ?? '').length < (registro ? 8 : 1)
                          ? traducir(
                              context,
                              registro
                                  ? 'Usa al menos 8 caracteres.'
                                  : 'Revisa la contraseña.',
                            )
                          : null,
                    ),
                  if (registro && !completar)
                    TextFormField(
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: traducir(context, 'Confirmar contraseña'),
                      ),
                      validator: (v) => v == clave.text
                          ? null
                          : traducir(context, 'Las contraseñas no coinciden.'),
                    ),
                  if (registro || completar)
                    FormField<bool>(
                      initialValue: acepta,
                      validator: (_) => acepta
                          ? null
                          : traducir(
                              context,
                              'Acepta los términos para crear tu cuenta.',
                            ),
                      builder: (field) => Column(
                        children: [
                          CheckboxListTile(
                            value: acepta,
                            controlAffinity: ListTileControlAffinity.leading,
                            title: const Etiqueta('Acepto los términos de uso'),
                            subtitle: const Etiqueta(
                              'La tienda utiliza mis datos de contacto para atender mis solicitudes de pedido.',
                            ),
                            onChanged: ocupado
                                ? null
                                : (v) {
                                    setState(() => acepta = v == true);
                                    field.didChange(acepta);
                                  },
                          ),
                          if (field.hasError)
                            Text(
                              field.errorText!,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                        ],
                      ),
                    ),
                  if (mensaje.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Etiqueta(mensaje),
                    ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: ocupado ? null : () => enviar(),
                    child: Etiqueta(
                      completar
                          ? 'Guardar perfil'
                          : recuperar
                          ? 'Enviar enlace'
                          : widget.modo,
                    ),
                  ),
                  if (!recuperar && !registro && !completar)
                    OutlinedButton(
                      onPressed: ocupado ? null : () => enviar(google: true),
                      child: const Etiqueta('Continuar con Google'),
                    ),
                  if (!recuperar && !registro && !completar)
                    TextButton(
                      onPressed: () => context.push('/recuperarContrasena'),
                      child: const Etiqueta('Olvidé mi contraseña'),
                    ),
                  if (!completar)
                    TextButton(
                      onPressed: () => context.go(
                        registro || recuperar ? '/iniciarSesion' : '/registro',
                      ),
                      child: Etiqueta(
                        registro || recuperar
                            ? 'Iniciar sesión'
                            : 'Crear cuenta',
                      ),
                    ),
                  TextButton(
                    onPressed: ocupado
                        ? null
                        : () async {
                            if (completar)
                              await FirebaseAuth.instance.signOut();
                            if (context.mounted) context.go('/catLogo');
                          },
                    child: const Etiqueta('Explorar como invitado'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final idiomaApp = ValueNotifier<Locale>(const Locale('es'));
Future<void> cargarIdioma() async {
  final preferencias = await SharedPreferences.getInstance();
  if (preferencias.getString('idioma') == 'en')
    idiomaApp.value = const Locale('en');
}

Future<void> cambiarIdioma(String codigo) async {
  final preferencias = await SharedPreferences.getInstance();
  await preferencias.setString('idioma', codigo);
  idiomaApp.value = codigo == 'en' ? const Locale('en') : const Locale('es');
}

const _ingles = <String, String>{
  "Fotos adicionales (una URL HTTPS por línea)":
      "Additional photos (one HTTPS URL per line)",
  "Tu fragancia ideal, a un toque de distancia. Descubre, guarda y pide tus perfumes favoritos.": "Your ideal fragrance, a tap away. Discover, save and order your favorite perfumes.",
  "Bienvenido de nuevo": "Welcome back",
  "Bienvenido": "Welcome",
  "Hola": "Hello",
  "¿Qué aroma buscas hoy?": "What fragrance are you looking for today?",
  "Destacados": "Featured",
  "Ver todo": "View all",
  "COLECCIÓN": "COLLECTION",
  "PROMOCIÓN DE TEMPORADA": "SEASONAL OFFER",
  "Ver promoción": "View offer",
  "Filtros": "Filters",
  "Aplicar filtros": "Apply filters",
  "Ordenar": "Sort",
  "Limpiar búsqueda": "Clear search",
  "Anterior": "Previous",
  "Siguiente": "Next",
  "Ilustración de colección": "Collection illustration",
  "Fotografía del perfume": "Perfume photograph",
  "Foto": "Photo",
  "1 perfume guardado": "1 saved perfume",
  "Panel": "Dashboard",
  "Más": "More",
  "Promociones activas": "Active promotions",
  "Nuevo producto": "New product",
  "Nueva promo": "New promotion",
  "Últimos pedidos": "Recent orders",
  "Pendientes": "Pending",
  "Confirmados": "Confirmed",
  "Historial": "History",
  "Buscar por nombre o marca": "Search by name or brand",
  "Ocultos": "Hidden",
  "Sin resultados": "No results",
  "Activas": "Active",
  "Programadas": "Scheduled",
  "Finalizadas": "Finished",
  "Inactivas": "Inactive",
  "Agotados": "Out of stock",
  "perfumes guardados": "saved perfumes",
  "Elegir presentación": "Choose size",
  "Notas olfativas": "Fragrance notes",
  "Entregados": "Delivered",
  "En proceso": "In progress",
  "Estado del pedido": "Order status",
  "No se pudo cargar el pedido.": "Unable to load the order.",
  "Datos de contacto": "Contact information",
  "Mi carrito": "My cart",
  "Regístrate para guardar favoritos y enviar tus solicitudes de pedido.":
      "Create an account to save favorites and place orders.",
  "Inicia sesión para ver tus favoritos, tu carrito y tus pedidos.":
      "Sign in to see your favorites, cart and orders.",
  "Pedido": "Order",
  "Agrega una dirección de entrega.": "Enter a delivery address.",
  "Agregar": "Add",
  "El inventario cambió. Abre la presentación de nuevo.":
      "Stock changed. Open the size selection again.",
  "Elige la entrega y la forma de pago.":
      "Choose a delivery and payment method.",
  "Ese código ya existe.": "That code is already in use.",
  "La cantidad física no puede ser inferior a las unidades reservadas.":
      "Stock cannot be lower than the reserved quantity.",
  "La fecha final debe ser posterior a la inicial.":
      "The end date must be after the start date.",
  "La promoción ha finalizado.": "This promotion has ended.",
  "No hay suficientes unidades disponibles.":
      "There are not enough units available.",
  "No se pudo abrir WhatsApp.": "WhatsApp could not be opened.",
  "Usa letras, números, guion o guion bajo.":
      "Use letters, numbers, dashes or underscores.",
  "Ya alcanzaste el máximo disponible.":
      "You have reached the available quantity.",
  "Guardar selección": "Save selection",
  "Productos de la promoción": "Products in this promotion",
  "Fecha sin registrar": "Date unavailable",
  "Completar perfil": "Complete profile",
  "Guardar perfil": "Save profile",
  "Ingresa tu nombre.": "Enter your name.",
  "Ingresa un teléfono válido.": "Enter a valid phone number.",
  "Acepto los términos de uso": "I accept the terms of use",
  "La tienda utiliza mis datos de contacto para atender mis solicitudes de pedido.":
      "The store uses my contact details to handle my order requests.",
  "Acepta los términos para crear tu cuenta.":
      "Accept the terms to create your account.",
  "Este correo ya tiene una cuenta": "This email already has an account",
  "Código aplicado": "Applied code",
  "Número de pedido": "Order number",
  "Entrega": "Delivery",
  "Pago": "Payment",
  "Dirección": "Address",
  "Dirección de entrega": "Delivery address",
  "Método de pago": "Payment method",
  "Efectivo": "Cash",
  "Retiro en tienda": "Store pickup",
  "Envío a domicilio": "Home delivery",
  "Cliente": "Customer",
  "Promoción": "Promotion",
  "Revisa o quita el cupón aplicado.": "Review or remove the applied coupon.",
  "Pedido enviado": "Order sent",
  "Seguir comprando": "Continue shopping",
  "Ver mis pedidos": "View my orders",
  "pendiente": "pending",
  "confirmado": "confirmed",
  "en preparacion": "preparing",
  "entregado": "delivered",
  "cancelado": "cancelled",
  "¿Quitar este artículo del carrito?": "Remove this item from your cart?",
  "Cupón vencido o no aplicable.": "Expired or inapplicable coupon.",
  "Inicio": "Home",
  "Catálogo": "Catalog",
  "Favoritos": "Favorites",
  "Carrito": "Cart",
  "Perfil": "Profile",
  "Administración": "Administration",
  "Confirmar pedido": "Confirm order",
  "Mis pedidos": "My orders",
  "Iniciar sesión": "Sign in",
  "Crear cuenta": "Create account",
  "Recuperar contraseña": "Reset password",
  "Colección de perfumes": "Perfume collection",
  "Buscar por nombre, marca o aroma": "Search by name, brand or scent",
  "Todos": "All",
  "Todas las marcas": "All brands",
  "En existencia": "In stock",
  "Menor precio": "Lowest price",
  "Mayor precio": "Highest price",
  "Nombre": "Name",
  "No encontramos perfumes con ese nombre":
      "We couldn't find any perfumes with that name.",
  "Reintentar": "Retry",
  "No se pudo confirmar el catálogo en línea. Comprueba tu conexión.":
      "Could not refresh the catalog online. Check your connection.",
  "Limpiar búsqueda y filtros": "Clear search and filters",
  "resultado": "result",
  "resultados": "results",
  "Sin categoría": "No category",
  "Explorar catálogo": "Explore catalog",
  "Aún no has guardado perfumes.": "You haven’t saved any perfumes yet.",
  "No hay perfumes disponibles en esta lista.":
      "No perfumes are available in this list.",
  "Guardar en favoritos": "Save to favorites",
  "Quitar de favoritos": "Remove from favorites",
  "Detalle del perfume": "Perfume details",
  "Este producto ya no está disponible.":
      "This product is no longer available.",
  "Sin presentaciones disponibles.": "No sizes available.",
  "Agregar al carrito": "Add to cart",
  "Agregado al carrito.": "Added to cart.",
  "Precio": "Price",
  "Cantidad": "Quantity",
  "Descuento": "Discount",
  "Total": "Total",
  "Subtotal": "Subtotal",
  "Código": "Code",
  "Productos": "Products",
  "Categorías": "Categories",
  "Marcas": "Brands",
  "Promociones": "Promotions",
  "Resumen": "Overview",
  "Pedidos": "Orders",
  "Productos activos": "Active products",
  "Productos agotados": "Out-of-stock products",
  "Pedidos pendientes": "Pending orders",
  "Total entregado": "Delivered order value",
  "Correo electrónico": "Email address",
  "Contraseña": "Password",
  "Confirmar contraseña": "Confirm password",
  "Revisa la contraseña.": "Check the password.",
  "Usa al menos 8 caracteres.": "Use at least 8 characters.",
  "Ingresa un correo válido.": "Enter a valid email address.",
  "Las contraseñas no coinciden.": "The passwords do not match.",
  "Enviar enlace": "Send link",
  "Continuar con Google": "Continue with Google",
  "Olvidé mi contraseña": "Forgot my password",
  "Explorar como invitado": "Browse as a guest",
  "Ese correo ya tiene una cuenta.": "This email already has an account.",
  "La contraseña es demasiado corta.": "The password is too short.",
  "Se cerró el acceso con Google.": "Google sign-in was closed.",
  "Revisa tu conexión a Internet.": "Check your internet connection.",
  "No se pudo iniciar la operación. Revisa los datos e inténtalo de nuevo.":
      "Could not complete the request. Check your details and try again.",
  "Si tienes una cuenta, recibirás un enlace para restablecer tu contraseña.":
      "If you have an account, you will receive a password reset link.",
  "No se pudo cargar el perfil. Comprueba la conexión y los permisos.":
      "Could not load your profile. Check your connection and permissions.",
  "Carrito vacío · Explorar catálogo": "Your cart is empty · Explore catalog",
  "Disminuir": "Decrease",
  "Aumentar": "Increase",
  "Quitar": "Remove",
  "Revisa los artículos agotados antes de confirmar.":
      "Review unavailable items before confirming.",
  "Código de promoción": "Promo code",
  "Aplicar código": "Apply code",
  "El código no está vigente.": "This code is not valid.",
  "Solicitud enviada.": "Order request sent.",
  "Enviando…": "Sending…",
  "Enviar solicitud de pedido": "Submit order request",
  "Revisar pedido": "Review order",
  "Todavía no hay pedidos.": "No orders yet.",
  "Cancelar pedido": "Cancel order",
  "Compartir consulta por WhatsApp": "Share inquiry on WhatsApp",
  "Contactar a la tienda por WhatsApp": "Contact the store on WhatsApp",
  "¿Cancelar este pedido y devolver las unidades al inventario?":
      "Cancel this order and return its items to stock?",
  "Volver": "Back",
  "Confirmar": "Confirm",
  "Editar información personal": "Edit personal information",
  "Mi perfil": "My profile",
  "Teléfono": "Phone number",
  "Panel de administración": "Admin dashboard",
  "Cerrar sesión": "Sign out",
  "Idioma de la aplicación": "App language",
  "No se pudieron consultar los datos. Comprueba tu conexión y los permisos.":
      "Could not load the data. Check your connection and access permissions.",
  "No se pudo completar la operación. Revisa tu conexión y vuelve a intentarlo.":
      "Could not complete the request. Check your connection and try again.",
  "Cancelar": "Cancel",
  "Guardar": "Save",
  "Cerrar": "Close",
  "Acceso reservado al personal administrador.":
      "Administrator access required.",
  "Visible": "Visible",
  "Oculto": "Hidden",
  "Gestionar presentaciones": "Manage sizes",
  "Agregar presentación": "Add size",
  "Presentación": "Size",
  "Familia olfativa": "Fragrance family",
  "Descripción": "Description",
  "Notas": "Notes",
  "URL de la imagen": "Image URL",
  "Marca": "Brand",
  "Categoría": "Category",
  "Porcentaje": "Percentage",
  "Desde (AAAA-MM-DD)": "Start date (YYYY-MM-DD)",
  "Hasta (fecha exclusiva)": "End date (exclusive)",
  "Volumen (ml)": "Volume (ml)",
  "Precio en colones": "Price in colones",
  "Completa este campo.": "Complete this field.",
  "Ingresa un entero válido.": "Enter a valid whole number.",
  "Usa una dirección HTTPS.": "Use an HTTPS address.",
  "Usa el formato AAAA-MM-DD.": "Use the YYYY-MM-DD format.",
  "Pendiente": "Pending",
  "Confirmado": "Confirmed",
  "En preparación": "Preparing",
  "Entregado": "Delivered",
  "Cancelado": "Cancelled",
  "Agotado": "Out of stock",
  "Disponibles": "Available",
  "Sin notas registradas": "No notes listed",
  "Estado sin registrar": "Unknown status",
  "Hombre": "Men",
  "Mujer": "Women",
  "Unisex": "Unisex",
  "LA ESENCIA DE LA ELEGANCIA": "THE ESSENCE OF ELEGANCE",
  "Descubre fragancias exclusivas diseñadas para cautivar tus sentidos.":
      "Discover exclusive fragrances designed to captivate your senses.",
  "INICIAR SESIÓN": "SIGN IN",
  "CREAR CUENTA": "CREATE ACCOUNT",
  "EXPLORAR COMO INVITADO": "BROWSE AS A GUEST",
  "O": "OR",
};
String traducir(BuildContext contexto, String texto) {
  if (Localizations.localeOf(contexto).languageCode != 'en') return texto;
  final valor = _ingles[texto];
  if (valor != null) return valor;
  if (texto.startsWith('Iniciar sesión para acceder a '))
    return 'Sign in to continue';
  if (texto.startsWith('Pedido '))
    return texto.replaceFirst('Pedido ', 'Order ');
  if (texto.startsWith('Agregar · '))
    return 'Add · ${_ingles[texto.substring(10)] ?? texto.substring(10)}';
  if (texto.startsWith('Marcar como '))
    return 'Mark as ${{'confirmado': 'confirmed', 'en preparacion': 'preparing', 'entregado': 'delivered'}[texto.substring(12)] ?? texto.substring(12)}';
  if (texto.endsWith(' % de descuento'))
    return texto.replaceFirst(' % de descuento', '% off');
  return texto
      .replaceAll('Precio: ', 'Price: ')
      .replaceAll('Cantidad: ', 'Quantity: ')
      .replaceAll('Descuento: ', 'Discount: ')
      .replaceAll('Código: ', 'Code: ')
      .replaceAll('Disponibles: ', 'Available: ');
}

class Etiqueta extends StatelessWidget {
  const Etiqueta(this.texto, {super.key, this.style});
  final String texto;
  final TextStyle? style;
  @override
  Widget build(BuildContext context) =>
      Text(traducir(context, texto), style: style);
}

String formatoColones(int monto) {
  final formato = NumberFormat.decimalPattern('es_CR');
  return '₡${formato.format(monto)}';
}

bool coincidePerfume(
  String consulta,
  String nombre,
  String marca,
  String aroma,
) {
  String normalizar(String texto) {
    const origen = 'áéíóúü';
    const destino = 'aeiouu';
    var resultado = texto.toLowerCase();
    for (var i = 0; i < origen.length; i++) {
      resultado = resultado.replaceAll(origen[i], destino[i]);
    }
    return resultado.trim();
  }

  final palabras = normalizar(consulta).split(RegExp(r'\s+'));
  final texto = normalizar('$nombre $marca $aroma');
  return palabras.every(texto.contains);
}

bool cantidadDisponible(int cantidad, int stock) {
  return cantidad > 0 && cantidad <= stock;
}

int calcularSubtotal(int precioUnitario, int cantidad) {
  if (precioUnitario < 0 || cantidad < 1) return 0;
  return precioUnitario * cantidad;
}

int calcularDescuento(int subtotal, int porcentaje) {
  if (subtotal < 1 || porcentaje < 1 || porcentaje > 100) return 0;
  return (subtotal * porcentaje + 50) ~/ 100;
}

class IndicadorStock extends StatefulWidget {
  const IndicadorStock({
    super.key,
    this.width,
    this.height,
    required this.stock,
  });

  final double? width;
  final double? height;
  final int stock;

  @override
  State<IndicadorStock> createState() => _IndicadorStockState();
}

class _IndicadorStockState extends State<IndicadorStock> {
  @override
  Widget build(BuildContext context) {
    final disponible = widget.stock > 0;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: disponible ? const Color(0xffe4f0e7) : const Color(0xfff8e8e4),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Etiqueta(
          disponible ? 'Disponibles: ${widget.stock}' : 'Agotado',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: disponible
                ? const Color(0xff326b53)
                : const Color(0xff993f30),
          ),
        ),
      ),
    );
  }
}

class EstadoPedido extends StatefulWidget {
  const EstadoPedido({
    super.key,
    this.width,
    this.height,
    required this.estado,
  });

  final double? width;
  final double? height;
  final String estado;

  @override
  State<EstadoPedido> createState() => _EstadoPedidoState();
}

class _EstadoPedidoState extends State<EstadoPedido> {
  @override
  Widget build(BuildContext context) {
    final (etiqueta, icono) = switch (widget.estado) {
      'pendiente' => ('Pendiente', Icons.schedule),
      'confirmado' => ('Confirmado', Icons.check_circle_outline),
      'en_preparacion' => ('En preparación', Icons.inventory_2_outlined),
      'entregado' => ('Entregado', Icons.done_all),
      'cancelado' => ('Cancelado', Icons.cancel_outlined),
      _ => ('Estado sin registrar', Icons.info_outline),
    };
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: Center(
        child: Chip(avatar: Icon(icono), label: Etiqueta(etiqueta)),
      ),
    );
  }
}

class NotasOlfativas extends StatefulWidget {
  const NotasOlfativas({
    super.key,
    this.width,
    this.height,
    required this.notas,
  });

  final double? width;
  final double? height;
  final String notas;

  @override
  State<NotasOlfativas> createState() => _NotasOlfativasState();
}

class _NotasOlfativasState extends State<NotasOlfativas> {
  @override
  Widget build(BuildContext context) {
    final etiquetas = widget.notas
        .split(RegExp(r'[,;\n]'))
        .map((nota) => nota.trim())
        .where((nota) => nota.isNotEmpty)
        .toSet();
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: SingleChildScrollView(
        child: etiquetas.isEmpty
            ? const Etiqueta('Sin notas registradas')
            : Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final nota in etiquetas)
                    Chip(
                      avatar: const Icon(Icons.spa_outlined),
                      label: Text(nota),
                    ),
                ],
              ),
      ),
    );
  }
}

const bool entornoLocal = false;
GoRouter crearRutasTienda(AppStateNotifier appStateNotifier) => GoRouter(
  initialLocation: '/',
  debugLogDiagnostics: true,
  refreshListenable: appStateNotifier,
  navigatorKey: appNavigatorKey,
  errorBuilder: (context, state) => appStateNotifier.loggedIn
      ? const _salazarTienda('Inicio')
      : const BienvenidaBoutique(),
  routes: [
    FFRoute(
      name: '_initialize',
      path: '/',
      builder: (context, _) => appStateNotifier.loggedIn
          ? const _salazarTienda('Inicio')
          : const BienvenidaBoutique(),
    ),
    FFRoute(
      name: BienvenidaWidget.routeName,
      path: BienvenidaWidget.routePath,
      builder: (context, params) => const BienvenidaBoutique(),
    ),
    FFRoute(
      name: InicioWidget.routeName,
      path: InicioWidget.routePath,
      builder: (context, params) => const _salazarTienda('Inicio'),
    ),
    FFRoute(
      name: CatLogoWidget.routeName,
      path: CatLogoWidget.routePath,
      builder: (context, params) => const _salazarTienda('Catálogo'),
    ),
    FFRoute(
      name: DetalleDeProductoWidget.routeName,
      path: DetalleDeProductoWidget.routePath,
      builder: (context, params) {
        final ref = params.getParam(
          'productoRef',
          ParamType.DocumentReference,
          collectionNamePath: ['products'],
        ) as DocumentReference?;
        return ref == null || ref.parent.path != 'products'
            ? const _salazarTienda('Catálogo')
            : _salazarDetalle(_salazarDb.collection('products').doc(ref.id));
      },
    ),
    FFRoute(
      name: FavoritosWidget.routeName,
      path: FavoritosWidget.routePath,
      builder: (context, params) => const _salazarTienda('Favoritos'),
    ),
    FFRoute(
      name: CarritoDeComprasWidget.routeName,
      path: CarritoDeComprasWidget.routePath,
      builder: (context, params) => const _salazarTienda('Carrito'),
    ),
    FFRoute(
      name: ConfirmarPedidoWidget.routeName,
      path: ConfirmarPedidoWidget.routePath,
      builder: (context, params) => const _salazarTienda('Confirmar pedido'),
    ),
    FFRoute(
      name: MisPedidosWidget.routeName,
      path: MisPedidosWidget.routePath,
      builder: (context, params) => const _salazarTienda('Mis pedidos'),
    ),
    FFRoute(
      name: PerfilDeUsuarioWidget.routeName,
      path: PerfilDeUsuarioWidget.routePath,
      builder: (context, params) => const _salazarTienda('Perfil'),
    ),
    FFRoute(
      name: PanelDeAdministraciNWidget.routeName,
      path: PanelDeAdministraciNWidget.routePath,
      builder: (context, params) => const _salazarTienda('Administración'),
    ),
    FFRoute(
      name: IniciarSesionWidget.routeName,
      path: IniciarSesionWidget.routePath,
      builder: (context, params) => const _salazarAcceso('Iniciar sesión'),
    ),
    FFRoute(
      name: RegistroWidget.routeName,
      path: RegistroWidget.routePath,
      builder: (context, params) => const _salazarAcceso('Crear cuenta'),
    ),
    FFRoute(
      name: 'RecuperarContrasena',
      path: '/recuperarContrasena',
      builder: (context, params) =>
          const _salazarAcceso('Recuperar contraseña'),
    ),
    FFRoute(
      name: 'emailAddress',
      path: '/emailAddress',
      builder: (context, params) =>
          const _salazarAcceso('Recuperar contraseña'),
    ),
    FFRoute(
      name: CatLogoCopyWidget.routeName,
      path: CatLogoCopyWidget.routePath,
      builder: (context, params) => const _salazarTienda('Catálogo'),
    ),
  ].map((r) => r.toRoute(appStateNotifier)).toList(),
);
