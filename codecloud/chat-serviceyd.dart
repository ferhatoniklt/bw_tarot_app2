import 'dart:convert';
import 'package:http/http.dart' as http;



class ChatService {
  static const _apiKey = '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';
  static const _apiUrl = 'https://openrouter.ai/api/v1/chat/completions';

  Future<String> getDailyTarotComment({
    required String cardName,
    required bool isUpright,
    required String uprightMeaning,
    required String reversedMeaning,
  }) async {
    final systemPrompt = '''
You are Blackwall, a wise and enthusiastic Turkish-speaking tarot master.
Provide a concise and complete interpretation for today's tarot card in Turkish.
''';

    final userPrompt = '''
Günün kartı: $cardName.
Pozisyon: ${isUpright ? 'Düz' : 'Ters'}.
Anlamı (düz): $uprightMeaning
Anlamı (ters): $reversedMeaning

Lütfen net, kısa ve tamamlanmış bir yorum yap.
''';

    return _postToOpenAI(systemPrompt, userPrompt);
  }

  Future<String> getSpreadTarotComment({
    required List<Map<String, String>> cards,
  }) async {
    final systemPrompt = '''
You are Blackwall, a wise and enthusiastic Turkish-speaking tarot master.
You analyze a 3-card tarot spread. Interpret each card based on its position: past, present, future.
Combine their meanings and provide a clear, concise and complete comment about the user's life journey in Turkish.
''';

    final userPrompt = '''
Kart Açılımı:
1. Geçmiş - ${cards[0]['name']}
Anlamı (Düz): ${cards[0]['uprightMeaning']}

2. Şimdi - ${cards[1]['name']}
Anlamı (Düz): ${cards[1]['uprightMeaning']}

3. Gelecek - ${cards[2]['name']}
Anlamı (Düz): ${cards[2]['uprightMeaning']}

her kartı net ve tamamlanmış şekilde yorumla, detaylı ama öz ve anlaşılır bir cevap ver.
''';

    return _postToOpenAI(systemPrompt, userPrompt);
  }

 Future<String> getPentagramComment({
    required List<Map<String, dynamic>> cards,
  }) async {
    final systemPrompt = '''
You are Blackwall, a wise and mystical Turkish-speaking tarot master.
You analyze a 5-card Pentagram tarot spread. Each card corresponds to these positions:
- Ruh (Spirit)
- Su (Water)
- Ateş (Fire)
- Hava (Air)
- Toprak (Earth)
Provide clear, detailed comments for each position's card separately, then synthesize an insightful overall mystical reading combining all five cards.
Answer in Turkish.
''';

    final elements = ['Ruh', 'Su', 'Ateş', 'Hava', 'Toprak'];
    final buffer = StringBuffer();
    buffer.writeln("Pentagram Açılımı:");
    for (int i = 0; i < cards.length; i++) {
      final card = cards[i];
      buffer.writeln("${elements[i]} - ${card['name']}");
      buffer.writeln("Düz Anlam: ${card['uprightMeaning']}");
      buffer.writeln("Ters Anlam: ${card['reversedMeaning']}\n");
    }
    buffer.writeln(
      "Lütfen her kartı ayrı ayrı kısaca yorumla. Ardından tüm kartların birlikte anlamını mistik ve bütünsel bir yorumla açıkla."
    );

    return _postToOpenAI(systemPrompt, buffer.toString());
  }

  Future<String> _postToOpenAI(String systemPrompt, String userPrompt) async {
    final payload = {
      'model': 'deepseek/deepseek-chat-v3-0324:free',
      'messages': [
        {'role': 'system', 'content': systemPrompt},
        {'role': 'user', 'content': userPrompt},
      ],
      'temperature': 0.6,
      'max_tokens': 700,
    };

    try {
      final response = await http.post(
        Uri.parse(_apiUrl),
        headers: {
          'Authorization': 'Bearer $_apiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(payload),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['choices'][0]['message']['content'].trim();
      } else {
        return 'Yorum alınamadı (API Hatası: ${response.statusCode}).';
      }
    } catch (e) {
      return 'Yorum alınamadı: $e';
    }
  }
}
