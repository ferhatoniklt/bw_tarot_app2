import 'dart:convert';
import 'dart:math';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import '../models/tarot_card.dart';

class TarotService extends ChangeNotifier {
  List<TarotCard> deck = [];
  TarotCard? todaysCard;
  List<TarotCard> spreadCards = [];

  Future<void> init() async {
    final data = await rootBundle.loadString('assets/cards.json');
    final jsonList = json.decode(data) as List;
    deck = jsonList.map((e) => TarotCard.fromJson(e)).toList();
  }

  void drawTodaysCard({bool peekOnly = false}) {
    final rng = Random();
    todaysCard = deck[rng.nextInt(deck.length)];
    notifyListeners();
  }

  void drawSpread(int count) {
    final rng = Random();
    final copy = List.of(deck);
    spreadCards.clear();
    for (var i = 0; i < count; i++) {
      final idx = rng.nextInt(copy.length);
      spreadCards.add(copy.removeAt(idx));
    }
    notifyListeners();
  }

  void shuffleDeck() {
    deck.shuffle();
    notifyListeners();
  }

  TarotCard? peekTodaysCard() {
    return todaysCard;
  }

  void setTodaysCard(TarotCard card) {
    todaysCard = card;
    notifyListeners();
  }
}
