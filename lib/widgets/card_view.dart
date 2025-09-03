import 'package:flutter/material.dart';
import '../models/tarot_card.dart';

class CardView extends StatelessWidget {
  final TarotCard card;
  final bool isUpright;
  const CardView({required this.card, required this.isUpright, Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Transform.rotate(
        angle: isUpright ? 0 : 3.1416,
        child: Image.asset(
          card.imagePath,
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}