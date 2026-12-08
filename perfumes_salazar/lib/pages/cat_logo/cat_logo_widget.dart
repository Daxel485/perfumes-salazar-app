import '/tienda/idioma.dart';
import '/components/bottom_nav/bottom_nav_widget.dart';
import '/components/bottom_nav_child2/bottom_nav_child2_widget.dart';
import '/components/product_card/product_card_widget.dart';
import '/components/text_field/text_field_widget.dart';
import '/flutter_flow/flutter_flow_icon_button.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import '/custom_code/functions/catalogo.dart' as functions;
import '/index.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'cat_logo_model.dart';
export 'cat_logo_model.dart';

class CatLogoWidget extends StatefulWidget {
  const CatLogoWidget({super.key});

  static String routeName = 'CatLogo';
  static String routePath = '/catLogo';

  @override
  State<CatLogoWidget> createState() => _CatLogoWidgetState();
}

class _CatLogoWidgetState extends State<CatLogoWidget> {
  late CatLogoModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => CatLogoModel());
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
              Container(
                decoration: BoxDecoration(
                  color: Color(0xFFF7F4EF),
                  shape: BoxShape.rectangle,
                ),
                child: Padding(
                  padding:
                      EdgeInsetsDirectional.fromSTEB(16.0, 12.0, 16.0, 4.0),
                  child: Container(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.start,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.max,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            FlutterFlowIconButton(
                              borderRadius: 8.0,
                              buttonSize: 40.0,
                              fillColor: Colors.transparent,
                              icon: Icon(
                                Icons.menu_rounded,
                                color: Color(0xFF211C19),
                                size: 24.0,
                              ),
                              onPressed: () {
                                print('IconButton pressed ...');
                              },
                            ),
                            Text(
                              traducir(context, 'Catálogo'),
                              style: FlutterFlowTheme.of(context)
                                  .headlineSmall
                                  .override(
                                    font: GoogleFonts.playfairDisplay(
                                      fontWeight: FontWeight.w600,
                                      fontStyle: FlutterFlowTheme.of(context)
                                          .headlineSmall
                                          .fontStyle,
                                    ),
                                    color: Color(0xFF211C19),
                                    fontSize: 26.0,
                                    letterSpacing: 0.0,
                                    fontWeight: FontWeight.w600,
                                    fontStyle: FlutterFlowTheme.of(context)
                                        .headlineSmall
                                        .fontStyle,
                                    lineHeight: 1.3,
                                  ),
                            ),
                            FlutterFlowIconButton(
                              borderRadius: 8.0,
                              buttonSize: 40.0,
                              fillColor: Colors.transparent,
                              icon: Icon(
                                Icons.shopping_cart_rounded,
                                color: Color(0xFF211C19),
                                size: 24.0,
                              ),
                              onPressed: () async {
                                context
                                    .goNamed(CarritoDeComprasWidget.routeName);
                              },
                            ),
                          ],
                        ),
                        wrapWithModel(
                          model: _model.textFieldModel,
                          updateCallback: () => safeSetState(() {}),
                          child: TextFieldWidget(
                            label: '',
                            labelPresent: false,
                            helper: '',
                            helperPresent: false,
                            leadingIcon: Icon(
                              Icons.search,
                              color: FlutterFlowTheme.of(context).primaryText,
                              size: 24.0,
                            ),
                            leadingIconPresent: true,
                            trailingIconPresent: false,
                            hint: 'Buscar por nombre, marca o aroma...',
                            value: '',
                            onChange: '',
                            onSubmit: '',
                            variant: 'outlined',
                            error: false,
                            alEscribir: (texto) async {
                              _model.busqueda = texto;
                              safeSetState(() {});
                            },
                          ),
                        ),
                      ].divide(SizedBox(height: 16.0)),
                    ),
                  ),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: Color(0xFFF7F4EF),
                  shape: BoxShape.rectangle,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: EdgeInsets.all(16.0),
                      child: Container(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.start,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.start,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  FFButtonWidget(
                                    onPressed: () {
                                      print('Button pressed ...');
                                    },
                                    text: traducir(context, 'Todos'),
                                    options: FFButtonOptions(
                                      width: 72.0,
                                      height: 34.0,
                                      padding: EdgeInsetsDirectional.fromSTEB(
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
                                      borderRadius: BorderRadius.circular(18.0),
                                    ),
                                  ),
                                  FFButtonWidget(
                                    onPressed: () {
                                      print('Button pressed ...');
                                    },
                                    text: traducir(context, 'Colonias'),
                                    options: FFButtonOptions(
                                      width: 72.0,
                                      height: 34.0,
                                      padding: EdgeInsetsDirectional.fromSTEB(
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
                                      borderRadius: BorderRadius.circular(18.0),
                                    ),
                                  ),
                                  FFButtonWidget(
                                    onPressed: () {
                                      print('Button pressed ...');
                                    },
                                    text: traducir(context, 'Hombre'),
                                    options: FFButtonOptions(
                                      width: 72.0,
                                      height: 34.0,
                                      padding: EdgeInsetsDirectional.fromSTEB(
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
                                      borderRadius: BorderRadius.circular(18.0),
                                    ),
                                  ),
                                  FFButtonWidget(
                                    onPressed: () {
                                      print('Button pressed ...');
                                    },
                                    text: traducir(context, 'Mujer'),
                                    options: FFButtonOptions(
                                      width: 72.0,
                                      height: 34.0,
                                      padding: EdgeInsetsDirectional.fromSTEB(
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
                                      borderRadius: BorderRadius.circular(18.0),
                                    ),
                                  ),
                                  FFButtonWidget(
                                    onPressed: () {
                                      print('Button pressed ...');
                                    },
                                    text: traducir(context, 'Unisex'),
                                    options: FFButtonOptions(
                                      width: 72.0,
                                      height: 34.0,
                                      padding: EdgeInsetsDirectional.fromSTEB(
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
                                      borderRadius: BorderRadius.circular(18.0),
                                    ),
                                  ),
                                ].divide(SizedBox(width: 8.0)),
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.max,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Text(
                                  traducir(context, 'Fragancias'),
                                  style: FlutterFlowTheme.of(context)
                                      .labelSmall
                                      .override(
                                        font: GoogleFonts.josefinSans(
                                          fontWeight: FontWeight.w500,
                                          fontStyle:
                                              FlutterFlowTheme.of(context)
                                                  .labelSmall
                                                  .fontStyle,
                                        ),
                                        color: Color(0xFF695D54),
                                        fontSize: 13.0,
                                        letterSpacing: 0.0,
                                        fontWeight: FontWeight.w500,
                                        fontStyle: FlutterFlowTheme.of(context)
                                            .labelSmall
                                            .fontStyle,
                                        lineHeight: 1.2,
                                      ),
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.max,
                                  mainAxisAlignment: MainAxisAlignment.start,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.swap_vert_rounded,
                                      color: FlutterFlowTheme.of(context)
                                          .secondary,
                                      size: 16.0,
                                    ),
                                    Text(
                                      traducir(context, 'Nombre'),
                                      style: FlutterFlowTheme.of(context)
                                          .labelSmall
                                          .override(
                                            font: GoogleFonts.josefinSans(
                                              fontWeight: FontWeight.w500,
                                              fontStyle:
                                                  FlutterFlowTheme.of(context)
                                                      .labelSmall
                                                      .fontStyle,
                                            ),
                                            color: Color(0xFF695D54),
                                            fontSize: 13.0,
                                            letterSpacing: 0.0,
                                            fontWeight: FontWeight.w500,
                                            fontStyle:
                                                FlutterFlowTheme.of(context)
                                                    .labelSmall
                                                    .fontStyle,
                                            lineHeight: 1.2,
                                          ),
                                    ),
                                  ].divide(SizedBox(width: 4.0)),
                                ),
                              ],
                            ),
                          ].divide(SizedBox(height: 16.0)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 1,
                child: Container(
                  child: SingleChildScrollView(
                    primary: false,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.start,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: EdgeInsets.all(16.0),
                          child: Container(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.start,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Wrap(
                                  spacing: 12.0,
                                  runSpacing: 12.0,
                                  alignment: WrapAlignment.center,
                                  crossAxisAlignment: WrapCrossAlignment.start,
                                  direction: Axis.horizontal,
                                  runAlignment: WrapAlignment.start,
                                  verticalDirection: VerticalDirection.down,
                                  clipBehavior: Clip.none,
                                  children: [
                                    if (functions.coincidePerfume(
                                        _model.busqueda,
                                        'Acqua di Giò pour Homme',
                                        'Giorgio Armani',
                                        'Acuático cítrico'))
                                      wrapWithModel(
                                        model: _model.productCardModel1,
                                        updateCallback: () =>
                                            safeSetState(() {}),
                                        child: ProductCardWidget(
                                          brand: 'Giorgio Armani',
                                          imageDesc:
                                              'https://raw.githubusercontent.com/Daxel485/perfumes-salazar-app/main/docs/catalogo/fotos/acqua-di-gio.jpg',
                                          name: 'Acqua di Giò pour Homme',
                                          outOfStock: 'Out Of Stock',
                                          outOfStockPresent: false,
                                          price: '41.500',
                                          target: 'Target',
                                        ),
                                      ),
                                    if (functions.coincidePerfume(
                                        _model.busqueda,
                                        'Black Opium',
                                        'Yves Saint Laurent',
                                        'Oriental vainilla'))
                                      wrapWithModel(
                                        model: _model.productCardModel2,
                                        updateCallback: () =>
                                            safeSetState(() {}),
                                        child: ProductCardWidget(
                                          brand: 'Agotado · YSL',
                                          imageDesc:
                                              'https://thumb.wikimedia.org/wikipedia/commons/thumb/e/e8/Black_opium.jpg/500px-Black_opium.jpg',
                                          name: 'Black Opium',
                                          outOfStock: 'Out Of Stock',
                                          outOfStockPresent: true,
                                          price: '73.500',
                                          target: 'Target',
                                        ),
                                      ),
                                    if (functions.coincidePerfume(
                                        _model.busqueda,
                                        'Chanel N°5',
                                        'Chanel',
                                        'Floral aldehídico'))
                                      wrapWithModel(
                                        model: _model.productCardModel3,
                                        updateCallback: () =>
                                            safeSetState(() {}),
                                        child: ProductCardWidget(
                                          brand: 'Chanel',
                                          imageDesc:
                                              'https://thumb.wikimedia.org/wikipedia/commons/thumb/7/7c/CHANEL_N%C2%B05.jpg/500px-CHANEL_N%C2%B05.jpg',
                                          name: 'Chanel N°5',
                                          outOfStock: 'Out Of Stock',
                                          outOfStockPresent: false,
                                          price: '79.500',
                                          target: 'Target',
                                        ),
                                      ),
                                    if (functions.coincidePerfume(
                                        _model.busqueda,
                                        'CK One',
                                        'Calvin Klein',
                                        'Cítrico fresco'))
                                      wrapWithModel(
                                        model: _model.productCardModel4,
                                        updateCallback: () =>
                                            safeSetState(() {}),
                                        child: ProductCardWidget(
                                          brand: 'Calvin Klein',
                                          imageDesc:
                                              'https://raw.githubusercontent.com/Daxel485/perfumes-salazar-app/main/docs/catalogo/fotos/ck-one.jpg',
                                          name: 'CK One',
                                          outOfStock: 'Out Of Stock',
                                          outOfStockPresent: false,
                                          price: '25.500',
                                          target: 'Target',
                                        ),
                                      ),
                                    if (functions.coincidePerfume(
                                        _model.busqueda,
                                        'Coco Mademoiselle',
                                        'Chanel',
                                        'Floral ambarado'))
                                      wrapWithModel(
                                        model: _model.productCardModel5,
                                        updateCallback: () =>
                                            safeSetState(() {}),
                                        child: ProductCardWidget(
                                          brand: 'Chanel',
                                          imageDesc:
                                              'https://raw.githubusercontent.com/Daxel485/perfumes-salazar-app/main/docs/catalogo/fotos/coco-mademoiselle.jpg',
                                          name: 'Coco Mademoiselle',
                                          outOfStock: 'Out Of Stock',
                                          outOfStockPresent: false,
                                          price: '67.500',
                                          target: 'Target',
                                        ),
                                      ),
                                    if (functions.coincidePerfume(
                                        _model.busqueda,
                                        'Cool Water',
                                        'Davidoff',
                                        'Aromático acuático'))
                                      wrapWithModel(
                                        model: _model.productCardModel6,
                                        updateCallback: () =>
                                            safeSetState(() {}),
                                        child: ProductCardWidget(
                                          brand: 'Davidoff',
                                          imageDesc:
                                              'https://raw.githubusercontent.com/Daxel485/perfumes-salazar-app/main/docs/catalogo/fotos/cool-water.jpg',
                                          name: 'Cool Water',
                                          outOfStock: 'Out Of Stock',
                                          outOfStockPresent: false,
                                          price: '23.500',
                                          target: 'Target',
                                        ),
                                      ),
                                    if (functions.coincidePerfume(
                                        _model.busqueda,
                                        'Original Eau de Cologne',
                                        '4711',
                                        'Cítrico aromático'))
                                      wrapWithModel(
                                        model: _model.productCardModel7,
                                        updateCallback: () =>
                                            safeSetState(() {}),
                                        child: ProductCardWidget(
                                          brand: '4711',
                                          imageDesc:
                                              'https://raw.githubusercontent.com/Daxel485/perfumes-salazar-app/main/docs/catalogo/fotos/4711.jpg',
                                          name: 'Original Eau de Cologne',
                                          outOfStock: 'Out Of Stock',
                                          outOfStockPresent: false,
                                          price: '16.500',
                                          target: 'Target',
                                        ),
                                      ),
                                    if (functions.coincidePerfume(
                                        _model.busqueda,
                                        'Sauvage Eau de Parfum',
                                        'Dior',
                                        'Amaderado especiado'))
                                      wrapWithModel(
                                        model: _model.productCardModel8,
                                        updateCallback: () =>
                                            safeSetState(() {}),
                                        child: ProductCardWidget(
                                          brand: 'Dior',
                                          imageDesc:
                                              'https://thumb.wikimedia.org/wikipedia/commons/thumb/3/3b/Dior_Sauvage_Verpackung.jpg/500px-Dior_Sauvage_Verpackung.jpg',
                                          name: 'Sauvage Eau de Parfum',
                                          outOfStock: 'Out Of Stock',
                                          outOfStockPresent: false,
                                          price: '68.500',
                                          target: 'Target',
                                        ),
                                      ),
                                    if (functions.coincidePerfume(
                                        _model.busqueda,
                                        'Shalimar',
                                        'Guerlain',
                                        'Ambarado'))
                                      wrapWithModel(
                                        model: _model.productCardModel9,
                                        updateCallback: () =>
                                            safeSetState(() {}),
                                        child: ProductCardWidget(
                                          brand: 'Guerlain',
                                          imageDesc:
                                              'https://raw.githubusercontent.com/Daxel485/perfumes-salazar-app/main/docs/catalogo/fotos/shalimar.jpg',
                                          name: 'Shalimar',
                                          outOfStock: 'Out Of Stock',
                                          outOfStockPresent: false,
                                          price: '58.500',
                                          target: 'Target',
                                        ),
                                      ),
                                  ],
                                ),
                              ].divide(SizedBox(height: 16.0)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Align(
                alignment: AlignmentDirectional(0.0, 1.0),
                child: Container(
                  child: wrapWithModel(
                    model: _model.bottomNavModel,
                    updateCallback: () => safeSetState(() {}),
                    child: BottomNavWidget(
                      child: () => BottomNavChild2Widget(),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
