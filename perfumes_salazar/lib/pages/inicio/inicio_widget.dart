import '/tienda/idioma.dart';
import '/components/bottom_nav/bottom_nav_widget.dart';
import '/components/bottom_nav_child/bottom_nav_child_widget.dart';
import '/components/perfume_card/perfume_card_widget.dart';
import '/flutter_flow/flutter_flow_icon_button.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import '/index.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'inicio_model.dart';
export 'inicio_model.dart';

class InicioWidget extends StatefulWidget {
  const InicioWidget({super.key});

  static String routeName = 'Inicio';
  static String routePath = '/inicio';

  @override
  State<InicioWidget> createState() => _InicioWidgetState();
}

class _InicioWidgetState extends State<InicioWidget> {
  late InicioModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => InicioModel());
  }

  @override
  void dispose() {
    _model.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        key: scaffoldKey,
        backgroundColor: Color(0xFFF7F4EF),
        body: SafeArea(
          top: true,
          child: Column(
            mainAxisSize: MainAxisSize.max,
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 1,
                child: SingleChildScrollView(
                  primary: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.start,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.max,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Column(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      traducir(context, 'Bienvenido'),
                                      textAlign: TextAlign.start,
                                      style: GoogleFonts.playfairDisplay(
                                        color: Color(0xFF201C19),
                                        fontWeight: FontWeight.bold,
                                        fontSize: 26.0,
                                        height: 1.25,
                                      ),
                                    ),
                                    Text(
                                      traducir(context, '¿Qué aroma buscas hoy?'),
                                      textAlign: TextAlign.start,
                                      style: TextStyle(
                                        color: Color(0xFF6E645C),
                                        fontWeight: FontWeight.normal,
                                        fontSize: 14.0,
                                        height: 1.25,
                                      ),
                                    ),
                                  ].divide(SizedBox(height: 4.0)),
                                ),
                                FlutterFlowIconButton(
                                  borderRadius: 8.0,
                                  buttonSize: 40.0,
                                  fillColor: Colors.transparent,
                                  icon: Icon(
                                    Icons.person_outline_rounded,
                                    color:
                                        FlutterFlowTheme.of(context).tertiary,
                                    size: 24.0,
                                  ),
                                  onPressed: () async {
                                    context.goNamed(
                                        PerfilDeUsuarioWidget.routeName);
                                  },
                                ),
                              ],
                            ),
                            FFButtonWidget(
                              onPressed: () {
                                print('Button pressed ...');
                              },
                              text: traducir(context, '⌕   Buscar perfume, marca o aroma'),
                              options: FFButtonOptions(
                                height: 46.0,
                                padding: EdgeInsetsDirectional.fromSTEB(
                                    0.0, 0.0, 0.0, 0.0),
                                iconPadding: EdgeInsetsDirectional.fromSTEB(
                                    0.0, 0.0, 0.0, 0.0),
                                color: Colors.white,
                                textStyle: TextStyle(
                                  color: Color(0xFF655E57),
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14.0,
                                ),
                                elevation: 0.0,
                                borderSide: BorderSide(
                                  color: Color(0xFFE0D9D0),
                                  width: 1.0,
                                ),
                                borderRadius: BorderRadius.circular(10.0),
                              ),
                            ),
                            Container(
                              decoration: BoxDecoration(
                                color: Color(0xFF201C19),
                                borderRadius: BorderRadius.circular(18.0),
                              ),
                              alignment: AlignmentDirectional(-1.0, 0.0),
                              child: Padding(
                                padding: EdgeInsets.all(16.0),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      traducir(context, 'PROMOCIÓN DE TEMPORADA'),
                                      textAlign: TextAlign.start,
                                      style: TextStyle(
                                        color: Color(0xFFB58B45),
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11.0,
                                        height: 1.25,
                                      ),
                                    ),
                                    Text(
                                      traducir(context, '15 % de descuento · DUO15'),
                                      textAlign: TextAlign.start,
                                      style: GoogleFonts.playfairDisplay(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 23.0,
                                        height: 1.25,
                                      ),
                                    ),
                                    FFButtonWidget(
                                      onPressed: () async {
                                        context
                                            .goNamed(CatLogoWidget.routeName);
                                      },
                                      text: traducir(context, 'Ver promoción'),
                                      options: FFButtonOptions(
                                        width: 125.0,
                                        height: 34.0,
                                        padding: EdgeInsetsDirectional.fromSTEB(
                                            0.0, 0.0, 0.0, 0.0),
                                        iconPadding:
                                            EdgeInsetsDirectional.fromSTEB(
                                                0.0, 0.0, 0.0, 0.0),
                                        color: Color(0xFFB58B45),
                                        textStyle: TextStyle(
                                          color: Color(0xFF201C19),
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14.0,
                                        ),
                                        elevation: 0.0,
                                        borderSide: BorderSide(
                                          color: Color(0xFFB58B45),
                                          width: 1.0,
                                        ),
                                        borderRadius:
                                            BorderRadius.circular(10.0),
                                      ),
                                    ),
                                  ].divide(SizedBox(height: 8.0)),
                                ),
                              ),
                            ),
                            Text(
                              traducir(context, 'Categorías'),
                              textAlign: TextAlign.start,
                              style: GoogleFonts.playfairDisplay(
                                color: Color(0xFF201C19),
                                fontWeight: FontWeight.bold,
                                fontSize: 20.0,
                                height: 1.25,
                              ),
                            ),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.start,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    mainAxisAlignment: MainAxisAlignment.start,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      FFButtonWidget(
                                        onPressed: () {
                                          print('Button pressed ...');
                                        },
                                        text:
                                            traducir(context, 'Todos'),
                                        options: FFButtonOptions(
                                          width: 72.0,
                                          height: 34.0,
                                          padding:
                                              EdgeInsetsDirectional.fromSTEB(
                                                  0.0, 0.0, 0.0, 0.0),
                                          iconPadding:
                                              EdgeInsetsDirectional.fromSTEB(
                                                  0.0, 0.0, 0.0, 0.0),
                                          color: Color(0xFF201C19),
                                          textStyle: TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w600,
                                            fontSize: 14.0,
                                          ),
                                          elevation: 0.0,
                                          borderSide: BorderSide(
                                            color: Color(0xFF201C19),
                                            width: 1.0,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(18.0),
                                        ),
                                      ),
                                      FFButtonWidget(
                                        onPressed: () {
                                          print('Button pressed ...');
                                        },
                                        text:
                                            traducir(context, 'Hombre'),
                                        options: FFButtonOptions(
                                          width: 72.0,
                                          height: 34.0,
                                          padding:
                                              EdgeInsetsDirectional.fromSTEB(
                                                  0.0, 0.0, 0.0, 0.0),
                                          iconPadding:
                                              EdgeInsetsDirectional.fromSTEB(
                                                  0.0, 0.0, 0.0, 0.0),
                                          color: Colors.white,
                                          textStyle: TextStyle(
                                            color: Color(0xFF201C19),
                                            fontWeight: FontWeight.w600,
                                            fontSize: 14.0,
                                          ),
                                          elevation: 0.0,
                                          borderSide: BorderSide(
                                            color: Color(0xFFE4DED7),
                                            width: 1.0,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(18.0),
                                        ),
                                      ),
                                      FFButtonWidget(
                                        onPressed: () {
                                          print('Button pressed ...');
                                        },
                                        text:
                                            traducir(context, 'Mujer'),
                                        options: FFButtonOptions(
                                          width: 72.0,
                                          height: 34.0,
                                          padding:
                                              EdgeInsetsDirectional.fromSTEB(
                                                  0.0, 0.0, 0.0, 0.0),
                                          iconPadding:
                                              EdgeInsetsDirectional.fromSTEB(
                                                  0.0, 0.0, 0.0, 0.0),
                                          color: Colors.white,
                                          textStyle: TextStyle(
                                            color: Color(0xFF201C19),
                                            fontWeight: FontWeight.w600,
                                            fontSize: 14.0,
                                          ),
                                          elevation: 0.0,
                                          borderSide: BorderSide(
                                            color: Color(0xFFE4DED7),
                                            width: 1.0,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(18.0),
                                        ),
                                      ),
                                      FFButtonWidget(
                                        onPressed: () {
                                          print('Button pressed ...');
                                        },
                                        text:
                                            traducir(context, 'Unisex'),
                                        options: FFButtonOptions(
                                          width: 72.0,
                                          height: 34.0,
                                          padding:
                                              EdgeInsetsDirectional.fromSTEB(
                                                  0.0, 0.0, 0.0, 0.0),
                                          iconPadding:
                                              EdgeInsetsDirectional.fromSTEB(
                                                  0.0, 0.0, 0.0, 0.0),
                                          color: Colors.white,
                                          textStyle: TextStyle(
                                            color: Color(0xFF201C19),
                                            fontWeight: FontWeight.w600,
                                            fontSize: 14.0,
                                          ),
                                          elevation: 0.0,
                                          borderSide: BorderSide(
                                            color: Color(0xFFE4DED7),
                                            width: 1.0,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(18.0),
                                        ),
                                      ),
                                    ].divide(SizedBox(width: 16.0)),
                                  ),
                                ],
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.max,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Text(
                                  traducir(context, 'Destacados'),
                                  textAlign: TextAlign.start,
                                  style: GoogleFonts.playfairDisplay(
                                    color: Color(0xFF201C19),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 20.0,
                                    height: 1.25,
                                  ),
                                ),
                                Text(
                                  traducir(context, 'Ver todo'),
                                  textAlign: TextAlign.start,
                                  style: TextStyle(
                                    color: Color(0xFF916B29),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14.0,
                                    height: 1.25,
                                  ),
                                ),
                              ],
                            ),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.start,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    mainAxisAlignment: MainAxisAlignment.start,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      wrapWithModel(
                                        model: _model.perfumeCardModel1,
                                        updateCallback: () =>
                                            safeSetState(() {}),
                                        child: PerfumeCardWidget(
                                          brand: 'Calvin Klein',
                                          name: 'CK One',
                                          price: '₡25 500',
                                          imgDesc:
                                              'https://raw.githubusercontent.com/Daxel485/perfumes-salazar-app/main/docs/catalogo/fotos/ck-one.jpg',
                                          soldOut: 'Agotado',
                                          soldOutPresent: false,
                                        ),
                                      ),
                                      wrapWithModel(
                                        model: _model.perfumeCardModel2,
                                        updateCallback: () =>
                                            safeSetState(() {}),
                                        child: PerfumeCardWidget(
                                          brand: 'Davidoff',
                                          name: 'Cool Water',
                                          price: '₡23 500',
                                          imgDesc:
                                              'https://raw.githubusercontent.com/Daxel485/perfumes-salazar-app/main/docs/catalogo/fotos/cool-water.jpg',
                                          soldOut: 'Agotado',
                                          soldOutPresent: false,
                                        ),
                                      ),
                                      wrapWithModel(
                                        model: _model.perfumeCardModel3,
                                        updateCallback: () =>
                                            safeSetState(() {}),
                                        child: PerfumeCardWidget(
                                          brand: 'Guerlain',
                                          name: 'Shalimar',
                                          price: '₡58 500',
                                          imgDesc:
                                              'https://raw.githubusercontent.com/Daxel485/perfumes-salazar-app/main/docs/catalogo/fotos/shalimar.jpg',
                                          soldOut: 'Agotado',
                                          soldOutPresent: false,
                                        ),
                                      ),
                                    ].divide(SizedBox(width: 16.0)),
                                  ),
                                ],
                              ),
                            ),
                          ].divide(SizedBox(height: 15.0)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              wrapWithModel(
                model: _model.bottomNavModel,
                updateCallback: () => safeSetState(() {}),
                child: BottomNavWidget(
                  child: () => BottomNavChildWidget(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
