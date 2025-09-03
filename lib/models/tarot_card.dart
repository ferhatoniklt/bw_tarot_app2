class TarotCard {
  final String name;
  final String imagePath;
  final String uprightMeaning;
  final String reversedMeaning;

  TarotCard({
    required this.name,
    required this.imagePath,
    required this.uprightMeaning,
    required this.reversedMeaning,
  });

  factory TarotCard.fromJson(Map<String, dynamic> json) {
    return TarotCard(
      name: json['name'],
      imagePath: json['imagePath'],
      uprightMeaning: json['uprightMeaning'],
      reversedMeaning: json['reversedMeaning'],
    );
  }
}