import '../../tienda/idioma.dart';
import 'package:flutter/material.dart';

class IndicadorStock extends StatefulWidget {
  const IndicadorStock(
      {super.key, this.width, this.height, required this.stock});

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
                color: disponible
                    ? const Color(0xffe4f0e7)
                    : const Color(0xfff8e8e4),
                borderRadius: BorderRadius.circular(20)),
            child: Etiqueta(
                disponible ? 'Disponibles: ${widget.stock}' : 'Agotado',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: disponible
                        ? const Color(0xff326b53)
                        : const Color(0xff993f30)))));
  }
}
