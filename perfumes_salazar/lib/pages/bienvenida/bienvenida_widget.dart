import '../../tienda/tienda.dart' show BienvenidaBoutique;
import 'package:flutter/material.dart';
export 'bienvenida_model.dart';

class BienvenidaWidget extends StatelessWidget {
  const BienvenidaWidget({super.key});

  static String routeName = 'Bienvenida';
  static String routePath = '/bienvenida';

  @override
  Widget build(BuildContext context) => const BienvenidaBoutique();
}
