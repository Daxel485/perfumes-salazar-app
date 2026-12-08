import '/components/bottom_nav/bottom_nav_widget.dart';
import '/components/bottom_nav_child/bottom_nav_child_widget.dart';
import '/components/perfume_card/perfume_card_widget.dart';
import '/flutter_flow/flutter_flow_icon_button.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import '/index.dart';
import 'inicio_widget.dart' show InicioWidget;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class InicioModel extends FlutterFlowModel<InicioWidget> {
  ///  State fields for stateful widgets in this page.

  // Model for PerfumeCard.
  late PerfumeCardModel perfumeCardModel1;
  // Model for PerfumeCard.
  late PerfumeCardModel perfumeCardModel2;
  // Model for PerfumeCard.
  late PerfumeCardModel perfumeCardModel3;
  // Model for BottomNav.
  late BottomNavModel bottomNavModel;

  @override
  void initState(BuildContext context) {
    perfumeCardModel1 = createModel(context, () => PerfumeCardModel());
    perfumeCardModel2 = createModel(context, () => PerfumeCardModel());
    perfumeCardModel3 = createModel(context, () => PerfumeCardModel());
    bottomNavModel = createModel(context, () => BottomNavModel());
  }

  @override
  void dispose() {
    perfumeCardModel1.dispose();
    perfumeCardModel2.dispose();
    perfumeCardModel3.dispose();
    bottomNavModel.dispose();
  }
}
