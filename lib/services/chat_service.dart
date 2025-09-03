// lib/services/chat_service.dart
import 'dart:math';

/// Tamamen OFFLINE, Türkçe ve çeşitli tarot yorum motoru.
/// - API yok, kota yok.
/// - Aynı kartta bile farklı varyasyonlar üretir.
/// - Pozisyon/elemente özel şablonlar + rastgele küçük tavsiyeler.
class ChatService {
  // ============= PUBLIC API =============

  Future<String> getDailyTarotComment({
    required String cardName,
    required bool isUpright,
    required String uprightMeaning,
    required String reversedMeaning,
    int? seed,
  }) async {
    final name = _normalizeCardName(cardName);
    final core = (isUpright
            ? uprightMeaning
            : (reversedMeaning.isNotEmpty ? reversedMeaning : uprightMeaning))
        .trim();

    final intro = _pickDet(_intros, seed, 'daily:intro:$name');
    final addr = _pickDet(_addrLong, seed, 'daily:addr:$name');
    final img = _pickDet(_images, seed, 'daily:image:$name');
    final bridge = _pickDet(_bridgesShort, seed, 'daily:bridge:$name');
    final soft = _pickDet(_softeners, seed, 'daily:soft:$name');
    final hope = _pickDet(_hopeClosings, seed, 'daily:hope:$name');

    final vibe = _buildVibe(name, isUpright);
    final coreLine = _makeCoreLine(
      name: name,
      isUpright: isUpright,
      core: core,
      vibe: vibe,
      seed: seed,
    );

    final tip = _maybeTip(seed, 'daily:tip:$name');

    return [
      '$intro $addr Bugünün rehberi: **$name** (${isUpright ? "Düz" : "Ters"}).',
      '$img $coreLine $bridge **$name** diyor ki: ${_shrink(core.isEmpty ? "içindeki ışığa güven" : core)}. $tip $soft $hope',
    ].join('\n\n');
  }

  /// 3’lü açılım: Geçmiş – Şimdi – Gelecek
  Future<String> getSpreadTarotComment({
    required List<Map<String, String>> cards, // [0]=past, [1]=present, [2]=future]
    int? seed,
  }) async {
    final title = '**Sevgili dostum, kartların sana fısıldadıkları:**';

    final past = _posLine(
      pos: 'Geçmiş',
      card: cards[0],
      isUpright: _guessUpright(cards[0]),
      seed: seed,
      salt: 'spread:past',
    );
    final now = _posLine(
      pos: 'Şimdi',
      card: cards[1],
      isUpright: _guessUpright(cards[1]),
      seed: seed,
      salt: 'spread:now',
    );
    final fut = _posLine(
      pos: 'Gelecek',
      card: cards[2],
      isUpright: _guessUpright(cards[2]),
      seed: seed,
      salt: 'spread:future',
    );

    final bridge = _pickDet(_bridgesLong, seed, 'spread:bridge');
    final summary = _generalSummary([cards[0], cards[1], cards[2]], seed);

    return [title, past, now, fut, '✨ **Genel Yorum:** $bridge $summary'].join('\n\n');
  }

  /// Pentagram: Ruh, Su, Ateş, Hava, Toprak
  Future<String> getPentagramComment({
    required List<Map<String, dynamic>> cards, // name, uprightMeaning, reversedMeaning?, isUpright? bool
    int? seed,
  }) async {
    final elements = ['Ruh', 'Su', 'Ateş', 'Hava', 'Toprak'];
    final lines = <String>[];
    final n = min(elements.length, cards.length);

    for (int i = 0; i < n; i++) {
      lines.add(_pentaLine(
        element: elements[i],
        card: cards[i],
        seed: seed,
        salt: 'penta:$i',
      ));
    }

    final wrap = _pickDet(_pentaWraps, seed, 'penta:wrap');
    final summary = _generalSummary(
      cards.take(n).map((m) => {
        'name': (m['name'] ?? '').toString(),
        'uprightMeaning': (m['uprightMeaning'] ?? '').toString(),
      }).toList(),
      seed,
    );

    return [
      '**Ruhunun beş kapısından gelen işaretler:**',
      ...lines,
      '✨ **Genel Mistik Yorum:** $wrap $summary',
    ].join('\n\n');
  }

  /// Kararsız Açılım: A, B, Tavsiye + Öneri
  Future<String> getDecisionTarotComment({
    required List<Map<String, String>> cards, // [A, B, Advice]
    int? seed,
  }) async {
    final a = _decisionLine('Seçenek A', cards[0], seed: seed, salt: 'dec:A');
    final b = _decisionLine('Seçenek B', cards[1], seed: seed, salt: 'dec:B');
    final adv = _adviceLine('Tavsiye', cards[2], seed: seed, salt: 'dec:adv');

    final scoreA = _scoreFor((cards[0]['uprightMeaning'] ?? '') + ' ' + (cards[0]['reversedMeaning'] ?? ''));
    final scoreB = _scoreFor((cards[1]['uprightMeaning'] ?? '') + ' ' + (cards[1]['reversedMeaning'] ?? ''));
    final suggest = (scoreA >= scoreB)
        ? _pickDet(_suggestA, seed, 'dec:suggestA')
        : _pickDet(_suggestB, seed, 'dec:suggestB');

    return [
      '**Bir seçim anındasın, ben yanındayım:**',
      a, b, adv,
      '✨ $suggest',
    ].join('\n\n');
  }

  // ============= BUILDERS =============

  String _posLine({
    required String pos,
    required Map<String, String> card,
    required bool isUpright,
    required int? seed,
    required String salt,
  }) {
    final name = _normalizeCardName(card['name'] ?? 'Kart');
    final up = (card['uprightMeaning'] ?? '').trim();
    final rev = (card['reversedMeaning'] ?? '').trim();
    final core = isUpright ? (up.isNotEmpty ? up : rev) : (rev.isNotEmpty ? rev : up);

    final addr = _pickDet(_addrShort, seed, '$salt:addr:$name');
    final toneList = _posTones[pos] ?? _neutralTone; // LIST
    final tonePicked = _pickDet(toneList, seed, '$salt:tone:$pos'); // STRING
    final img = _pickDet(_images, seed, '$salt:image');
    final bridge = _pickDet(_bridgesShort, seed, '$salt:bridge');

    // Pozisyona ozel sablon (örn. Geçmiş: ders cikarma; Şimdi: denge; Gelecek: umut)
    final posTemplate = _pickDet(_posTemplates[pos] ?? _defaultPosTemplate, seed, '$salt:template:$pos');
    final posSentence = posTemplate
        .replaceAll('{CARD}', name)
        .replaceAll('{CORE}', _shrink(core.isNotEmpty ? core : 'kalbindeki dürüst sese yaklaş'));

    final vibe = _buildVibe(name, isUpright);
    final coreLine = _makeCoreLine(
      name: name,
      isUpright: isUpright,
      core: core,
      vibe: vibe,
      seed: seed,
    );

    final tip = _maybeTip(seed, '$salt:tip:$pos:$name');

    return '**$pos – $name:** $addr $tonePicked $img $coreLine $bridge $posSentence $tip';
  }

  String _pentaLine({
    required String element,
    required Map<String, dynamic> card,
    required int? seed,
    required String salt,
  }) {
    final name = _normalizeCardName((card['name'] ?? 'Kart').toString());
    final up = (card['uprightMeaning'] ?? '').toString();
    final rev = (card['reversedMeaning'] ?? '').toString();
    final isUpright = (card['isUpright'] ?? true) == true;
    final core = isUpright ? (up.isNotEmpty ? up : rev) : (rev.isNotEmpty ? rev : up);

    final toneList = _elementTones[element] ?? _neutralTone; // LIST
    final tonePicked = _pickDet(toneList, seed, '$salt:tone:$element'); // STRING
    final img = _pickDet(_images, seed, '$salt:image');
    final bridge = _pickDet(_bridgesShort, seed, '$salt:bridge');

    // Elemente ozel sablon (örn. Ruh: anlam/amaç; Su: duygu; Ateş: eylem; Hava: zihin; Toprak: somut)
    final elemTemplate = _pickDet(_elementTemplates[element] ?? _defaultElemTemplate, seed, '$salt:tmpl:$element');
    final elemSentence = elemTemplate
        .replaceAll('{CARD}', name)
        .replaceAll('{CORE}', _shrink(core.isNotEmpty ? core : 'dengeyi hatırla'));

    final vibe = _buildVibe(name, isUpright);
    final coreLine = _makeCoreLine(
      name: name,
      isUpright: isUpright,
      core: core,
      vibe: vibe,
      seed: seed,
    );

    final tip = _maybeTip(seed, '$salt:tip:$element:$name');

    return '**$element — $name:** $tonePicked $img $coreLine $bridge $elemSentence $tip';
  }

  String _decisionLine(String label, Map<String, String> card,
      {int? seed, required String salt}) {
    final name = _normalizeCardName(card['name'] ?? 'Kart');
    final core = (card['uprightMeaning'] ?? '').trim();
    final addr = _pickDet(_addrShort, seed, '$salt:addr');
    final tone = _pickDet(_decisionTones, seed, '$salt:tone');
    final img = _pickDet(_images, seed, '$salt:image');

    final body = core.isEmpty ? 'iç sesin orada daha güçlü konuşuyor' : core;
    final tip = _maybeTip(seed, '$salt:tip:$name');

    return '$label — **$name**: $addr $tone $img ${_shrink(body)}. $tip';
  }

  String _adviceLine(String label, Map<String, String> card,
      {int? seed, required String salt}) {
    final name = _normalizeCardName(card['name'] ?? 'Kart');
    final core = (card['uprightMeaning'] ?? '').trim();
    final whisper = _pickDet(_adviceWhispers, seed, '$salt:whisper');
    final close = _pickDet(_closingsShort, seed, '$salt:close');

    final body = core.isEmpty ? 'önce kalbini sakinleştir, sonra adım at' : core;
    final tip = _maybeTip(seed, '$salt:tip:$name');

    return '$label — **$name**: $whisper ${_shrink(body)}; $tip $close';
  }

  // ============= CORE & VIBE =============

  String _makeCoreLine({
    required String name,
    required bool isUpright,
    required String core,
    required _Vibe vibe,
    required int? seed,
  }) {
    final feel = isUpright ? vibe.light : vibe.shadow;
    final link = _pickDet(_heartLinks, seed, 'core:link:$name');
    return '$feel $link';
  }

  _Vibe _buildVibe(String name, bool isUpright) {
    final key = name.toLowerCase();
    if (_majorVibe.containsKey(key)) return _majorVibe[key]!;

    final suit = _detectSuit(key);
    final rank = _detectRank(key);
    final base = _suitVibes[suit] ??
        _Vibe(
          light: 'yüreğinde yumuşak bir rüzgar dolaşıyor',
          shadow: 'içinde dalgalanan bir sis var',
        );

    final rankMood =
        _rankMood[rank] ?? const ['nazik bir başlangıç', 'yavaşça berraklaşan bir his'];
    final flavor = isUpright ? rankMood[0] : rankMood[1];

    return _Vibe(
      light: '${base.light}; $flavor',
      shadow: '${base.shadow}; $flavor',
    );
  }

  // ============= VARIETY HELPERS =============

  /// Deterministic picker: seed + key => listedeki öğeyi sabit seçer (oturum bazlı çeşitlilik).
  T _pickDet<T>(List<T> list, int? seed, String key) {
    if (list.isEmpty) throw StateError('Empty list for _pickDet on key=$key');
    final base = seed ?? DateTime.now().microsecondsSinceEpoch;
    final h = base ^ key.hashCode;
    final idx = (h % list.length).abs();
    return list[idx];
  }

  /// %35 olasılıkla nazik bir tavsiye cümlesi ekler.
  String _maybeTip(int? seed, String key) {
    final base = seed ?? DateTime.now().microsecondsSinceEpoch;
    final roll = (base ^ key.hashCode) % 100;
    if (roll < 35) {
      // pozisyon/element bagimsiz genel destek havuzu
      return _pickDet(_supportiveTips, seed, 'tip:$key');
    }
    return '';
  }

  // ============= UTILS =============

  bool _guessUpright(Map<String, String> card) {
    final rev = (card['reversedMeaning'] ?? '').trim();
    return rev.isEmpty;
    // UI ters/düz veriyorsa bunu degistirebilirsin.
  }

  String _normalizeCardName(String n) {
    final t = n.trim();
    if (t.isEmpty) return 'Kart';
    return t; // istersen TR isim map'i ekleyebilirsin
  }

  String _shrink(String s) {
    var out = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (out.length > 200) {
      out = out.substring(0, 198);
      if (!out.endsWith('.')) out += '…';
    }
    return out;
  }

  int _scoreFor(String text) {
    final t = text.toLowerCase();
    final keys = {
      'netlik': 2,
      'denge': 2,
      'istikrar': 2,
      'umut': 1,
      'cesaret': 1,
      'plan': 1,
      'sabır': 1,
      'uyum': 1,
      'şifa': 1,
      'akış': 1,
      'gerçek': 1,
    };
    int s = 0;
    keys.forEach((k, v) {
      if (t.contains(k)) s += v;
    });
    return s;
  }

  String _detectSuit(String key) {
    if (key.contains('wands') || key.contains('asa') || key.contains('degnek') || key.contains('değnek')) {
      return 'wands';
    }
    if (key.contains('cups') || key.contains('kupa')) {
      return 'cups';
    }
    if (key.contains('swords') || key.contains('kılıç') || key.contains('kilic')) {
      return 'swords';
    }
    if (key.contains('pentacles') || key.contains('coins') || key.contains('tılsım') || key.contains('tilsim')) {
      return 'pentacles';
    }
    return 'major';
  }

  String _detectRank(String key) {
    for (final r in _ranks) {
      if (key.contains(r)) return r;
    }
    return 'none';
  }

  String _generalSummary(List<Map<String, String>> cards, int? seed) {
    final names =
        cards.map((c) => c['name'] ?? '').where((e) => e.isNotEmpty).take(3).toList();
    final join = names.isEmpty ? 'yolculuğun' : names.join(', ');

    final bridge = _pickDet(_bridgesLong, seed, 'sum:bridge');
    final focus = _pickDet(_focuses, seed, 'sum:focus');
    final close = _pickDet(_summaryClosings, seed, 'sum:close');

    return '$join $bridge $focus $close';
  }

  // ============= DATA POOLS (TR) =============

  // Giriş ve hitap
  final List<String> _intros = [
    'Bugün gökyüzünün sessiz bir köşesi senin adını fısıldıyor.',
    'Sabahın ilk ışığı kalbine küçük bir not bıraktı.',
    'Evren, sen fark etmeden omzuna nazikçe dokundu.',
    'Günün kapısı aralanırken içinden sıcak bir esinti geçti.',
  ];
  final List<String> _addrLong = [
    'Canım dostum,',
    'Sevgili yoldaşım,',
    'Güzel kalpli dostum,',
    'Hassas yüreğim,',
  ];
  final List<String> _addrShort = [
    'canım dostum,',
    'sevgili yoldaşım,',
    'güzel kalpli dostum,',
    'hassas yüreğim,',
  ];

  // İmgeler, köprüler
  final List<String> _images = [
    'kalbinin eşiğinde ince bir rüzgar esiyor,',
    'iç pusulana hafif bir ışık düşüyor,',
    'parmaklarının ucunda titreyen bir umut var,',
    'ruhundan yumuşak bir akış geçiyor,',
  ];
  final List<String> _bridgesShort = [
    've ben şunu duyuyorum:',
    'kalbin de bunu söylüyor sanki:',
    'derindeki sesin şöyle fısıldıyor:',
    'iç sesin nazikçe ekliyor:',
  ];
  final List<String> _bridgesLong = [
    'gölgelerle ışığın dansında ritmin değişiyor;',
    'hikayenin gizli dikişleri yavaşça görünür oluyor;',
    'içindeki pusula daha berrak bir yöne dönüyor;',
    'sözlerin ve sessizliğin aynı şarkıyı söylüyor;',
  ];

  // Yumuşatıcılar, kapanışlar
  final List<String> _softeners = [
    'acele etme, kendine nazik ol',
    'önce nefesini yumuşat, sonra adım at',
    'küçük ve dürüst adımlar en doğru yol',
    'kalbini hafiflet; gerisi akar',
  ];
  final List<String> _hopeClosings = [
    've unutma: ben buradayım, yol arkadaşınım. 💛',
    'içindeki ışık sana yolu gösterecek, ben de yanında yürüyorum. ✨',
    'sen yeter ki içinden geleni duy, evren yanında. 🌙',
    'ne olursa olsun, kalbin ışığına güven. 🌟',
  ];
  final List<String> _summaryClosings = [
    '— acele etmeden, ritmi koruyarak.',
    '— ölç, dene, gözlemle: sonra büyüt.',
    '— netlik küçük kararların toplamıyla gelir.',
    '— önce denge, sonra hız.',
  ];

  // Genel odaklar
  final List<String> _focuses = [
    'netlik kazanmak',
    'dengeyi korumak',
    'korkuyu bilgiyle dönüştürmek',
    'sınırlarını sağlıklı çizmek',
    'sabırla olgunlaştırmak',
  ];

  // Pozisyon tonu ve şablonları
  final Map<String, List<String>> _posTones = {
    'Geçmiş': [
      'arkada kalan sayfalarda saklı bir ders var.',
      'dünün sessizliğinde bir iz sürüyorsun.',
      'eski bir kapı kapanırken içinden bir ışık sızıyor.',
    ],
    'Şimdi': [
      'tam burada, tam şimdi; kalbin daha net atıyor.',
      'bugünün eşiğinde yumuşak bir cesaret var.',
      'şu anın payına düşen huzur büyüyor.',
    ],
    'Gelecek': [
      'ufukta ılık bir rüzgar, umut taşıyor.',
      'yarının kapısında nazik bir çağrı var.',
      'yolun ilerisi sıcak bir ışıkla aydınlanıyor.',
    ],
  };

  final List<String> _defaultPosTemplate = [
    '{CARD} sana şunu hatırlatıyor: {CORE}.',
    '{CARD} kartının fısıltısı net: {CORE}.',
    '{CARD} ile birlikte şunu duyuyorum: {CORE}.',
  ];

  final Map<String, List<String>> _posTemplates = {
    'Geçmiş': [
      '{CARD} geçmişte öğrendiğin dersleri nazikçe açıyor: {CORE}.',
      'Dünün yankısı {CARD} ile belirginleşiyor: {CORE}.',
      'Geçmiş sayfasında {CARD} diyor ki: {CORE}.',
    ],
    'Şimdi': [
      'Şimdinin eşiğinde {CARD} sana şöyle diyor: {CORE}.',
      'Tam burada {CARD} kalbine dokunuyor: {CORE}.',
      '{CARD} bugünün netliğini güçlendiriyor: {CORE}.',
    ],
    'Gelecek': [
      'Ufuk çizgisinde {CARD} umutla işaret ediyor: {CORE}.',
      'Yarınların kapısında {CARD} fısıldıyor: {CORE}.',
      'Geleceğin ritminde {CARD} diyor ki: {CORE}.',
    ],
  };

  // Pentagram tonu ve şablonları
  final Map<String, List<String>> _elementTones = {
    'Ruh': ['Kalbin en derin odasında nazik bir yankı var.'],
    'Su': ['Duygularının yüzeyinde parıldayan bir ışık kıpırdıyor.'],
    'Ateş': ['İçindeki kıvılcım ısınmış; cesaret nazikçe kabarıyor.'],
    'Hava': ['Zihninde esen rüzgar pencereleri aralıyor.'],
    'Toprak': ['Ayaklarının altında güven veren bir zemin oluşuyor.'],
  };

  final List<String> _defaultElemTemplate = [
    '{CARD} bu alanda küçük bir kapı aralıyor: {CORE}.',
    '{CARD} burada dengeli bir adımı işaret ediyor: {CORE}.',
    '{CARD} burada iç sesini güçlendiriyor: {CORE}.',
  ];

  final Map<String, List<String>> _elementTemplates = {
    'Ruh': [
      '{CARD} ruhunun merkezine nazik bir ışık bırakıyor: {CORE}.',
      'Ruh kapısından {CARD} fısıldıyor: {CORE}.',
      'Derin anlam katında {CARD} diyor ki: {CORE}.',
    ],
    'Su': [
      '{CARD} duygularının yüzeyini sakinleştiriyor: {CORE}.',
      'Kalbin akışında {CARD} şöyle diyor: {CORE}.',
      'Su kapısında {CARD} hissi netleştiriyor: {CORE}.',
    ],
    'Ateş': [
      '{CARD} eylem cesaretini ısıtıyor: {CORE}.',
      'Ateş kapısında {CARD} kıvılcımı büyütüyor: {CORE}.',
      'İrade çizgisinde {CARD} diyor ki: {CORE}.',
    ],
    'Hava': [
      '{CARD} zihninin penceresini aralıyor: {CORE}.',
      'Düşüncenin esintisinde {CARD} netlik veriyor: {CORE}.',
      'Hava kapısında {CARD} berraklık taşıyor: {CORE}.',
    ],
    'Toprak': [
      '{CARD} somut adımlara güven veriyor: {CORE}.',
      'Toprak kapısında {CARD} istikrarı işaret ediyor: {CORE}.',
      'Kaynak çizgisinde {CARD} diyor ki: {CORE}.',
    ],
  };

  // Genel destekleyici kısa tavsiyeler (rastgele, %35)
  final List<String> _supportiveTips = [
    'Küçük bir yürüyüş ve derin bir nefes iyi gelebilir.',
    'Bugün bir sayfa günlük yaz; zihnin hafiflesin.',
    'Su içmeyi ve bedenini dinlemeyi unutma.',
    'Telefonu kısa süreliğine sessize al; kalbini dinle.',
    'Bir bardak bitki çayı eşliğinde düşüncelerine alan aç.',
    'Kendine şefkat cümlesi fısılda: “Olduğum yer tamam.”',
    'Kısa bir esneme/gerinme yap; bedendeki sıkışma çözülsün.',
  ];

  final List<String> _neutralTone = [
    'Burada dengeyi bulman için ince bir çağrı var.',
    'Bu alanda küçük ama etkili bir uyanış söz konusu.',
    'Ritim sakin, mesaj berrak.',
  ];

  final List<String> _decisionTones = [
    'sakin ve dürüst bir çizgi görüyorum;',
    'kalbini rahatlatan bir açıklık var;',
    'iç sesin orada daha net konuşuyor;',
    'adımların orada daha dengeli basıyor;',
  ];

  final List<String> _adviceWhispers = [
    'Ince bir fısıltı var:',
    'Ruhunun kapısından nazik bir ses geçiyor:',
    'Derinde bir bilen var, diyor ki:',
    'Kalbinden bir kıvılcım konuşuyor:',
  ];

  final List<String> _pentaWraps = [
    'beş kapı aynı melodiyi söylüyor:',
    'bütün bu işaretler tek bir hikayeye bağlanıyor:',
    'çember tamamlanırken mesaj netleşiyor:',
    'elementlerin korosu aynı nakaratı fısıldıyor:',
  ];

  final List<String> _heartLinks = [
    'ben buna “içten içe büyüyen bir aydınlık” diyorum.',
    'kalbin bunu zaten biliyor.',
    'işte tam da bu yüzden iç sesin seni dürtüyor.',
    'ruhundan geçen esinti bu mesajı taşıyor.',
  ];

  // Karar: öneri varyasyonları
  final List<String> _suggestA = [
    'Önerim: **A** yolunda kal; bugün kalbin orada daha sakin atıyor.',
    'Kalben **A** daha berrak: adımların orada dengeli basıyor.',
    '**A** seçeneği, içine daha fazla huzur yayıyor gibi.',
    'Bu anda **A** yolu, küçük ama sağlam bir ışıltı taşıyor.',
  ];
  final List<String> _suggestB = [
    'Önerim: **B** yolunu dene; iç sesin orada daha geniş nefes alıyor.',
    '**B** seçeneği, kalbinde küçük bir serinlik bırakıyor.',
    'Bugün **B** yolu, esnek ve akışkan bir alan açıyor.',
    'Kalbin fısıldıyor: **B** yolunda öğrenme ve keşif daha canlı.',
  ];

  // Kısa kapanışlar (advice kısmı için)
  final List<String> _closingsShort = [
    'küçük bir nefes al ve kalbini duy.',
    'yavaşça; sevgi her şeyi onarır.',
    'nazik bir adım, büyük bir ferahlık getirir.',
    'kalbinin ritmine güven.',
  ];

  // Major Arcana vibe
  final Map<String, _Vibe> _majorVibe = {
    'the fool': _Vibe(light: 'içinde taze bir cesaret filizleniyor', shadow: 'aceleyle atılan adımların tedirginliği var'),
    'the magician': _Vibe(light: 'niyetin tohum olup gerçeğe dönüyor', shadow: 'dikkatin dağılırsa güç savrulabilir'),
    'the high priestess': _Vibe(light: 'sezgilerin derinden konuşuyor', shadow: 'iç sesin susturulmuş gibi'),
    'the empress': _Vibe(light: 'şefkat toprağın bereket veriyor', shadow: 'fazla verip tükenme endişesi'),
    'the emperor': _Vibe(light: 'sınırların net, omurgan sağlam', shadow: 'katılık ve kontrol kaygısı'),
    'the hierophant': _Vibe(light: 'kadim bir bilgelik kanalı açılıyor', shadow: 'kalıplar içindeki sıkışmışlık'),
    'the lovers': _Vibe(light: 'kalpte uyum ve seçimin gücü', shadow: 'ikilem ve kırılganlık'),
    'the chariot': _Vibe(light: 'iraden yola hükmediyor', shadow: 'dağılan odak ve sabırsızlık'),
    'strength': _Vibe(light: 'nazik bir cesaret damarı akıyor', shadow: 'kırılganlıkla savaşma isteği'),
    'the hermit': _Vibe(light: 'iç ışığın yolunu aydınlatıyor', shadow: 'yalnızlıkla ağırlaşan adımlar'),
    'wheel of fortune': _Vibe(light: 'zaman kapıları lehine dönüyor', shadow: 'değişim korkusu eşikte'),
    'justice': _Vibe(light: 'denge terazisi kendini buluyor', shadow: 'haksızlık hissinin gölgesi'),
    'the hanged man': _Vibe(light: 'bakış açını tersyüz eden bir bilgelik', shadow: 'askıda kalmışlık sabrını sınıyor'),
    'death': _Vibe(light: 'eskinin kabuğu düşüyor, yenisi doğuyor', shadow: 'bırakma korkusu kalbi çekiyor'),
    'temperance': _Vibe(light: 'uyumun ince sanatı sende', shadow: 'aşırı uçlar arasında savrulma'),
    'the devil': _Vibe(light: 'gölgenle yüzleşme gücü var', shadow: 'bağlayan alışkanlıkların çağrısı'),
    'the tower': _Vibe(light: 'yıldırım gibi aydınlatan hakikat', shadow: 'yıkım korkusu ve sarsıntı'),
    'the star': _Vibe(light: 'içinden bir umut ırmağı akıyor', shadow: 'inancın incinmiş olabilir'),
    'the moon': _Vibe(light: 'gece sakin ama sezgi canlı', shadow: 'sisli bir yol, ama kalp rehber'),
    'the sun': _Vibe(light: 'sıcak bir aydınlık ufkunu genişletiyor', shadow: 'parıltı gerçeği gölgeleyebilir'),
    'judgement': _Vibe(light: 'yeniden doğuşun kapısı aralanıyor', shadow: 'geçmişle vedalaşma sancısı'),
    'the world': _Vibe(light: 'döngü tamam, içsel bütünlük yakın', shadow: 'kapanmamış bir halka huzursuz'),
  };

  // Minor suits vibe
  final Map<String, _Vibe> _suitVibes = {
    'wands': _Vibe(light: 'içindeki kıvılcım nazikçe büyüyor', shadow: 'enerjin dağılmasın diye çağrı var'),
    'cups': _Vibe(light: 'kalbin yumuşak bir ırmak gibi akıyor', shadow: 'duygu dalgaları biraz bulanık'),
    'swords': _Vibe(light: 'zihninde berrak bir rüzgar esiyor', shadow: 'düşünce fırtınasıyla savrulma eğilimi'),
    'pentacles': _Vibe(light: 'toprağın güveni ayaklarına seriliyor', shadow: 'kaynak endişesi gölgesi geziniyor'),
    'major': _Vibe(light: 'ruhundan yumuşak bir ışık yayılıyor', shadow: 'içsel bir bulut geçişi var'),
  };

  // Rank’ler (minor için)
  final List<String> _ranks = [
    'ace','two','three','four','five','six','seven','eight','nine','ten',
    'page','knight','queen','king',
    // TR varyantlar (yakalama amaçlı)
    'as','iki','üç','uc','dört','dort','beş','bes','altı','alti',
    'yedi','sekiz','dokuz','on','prens','şövalye','sovalye','kraliçe','kralice','kral',
    'none',
  ];

  // Rank mood’ları (upright / reversed)
  final Map<String, List<String>> _rankMood = {
    'ace': ['nazik bir başlangıç', 'çekingen ama dürüst bir başlama'],
    'two': ['denge arayışı', 'ikilemin yumuşak baskısı'],
    'three': ['iş birliği sıcaklığı', 'dağınık hisleri toplama ihtiyacı'],
    'four': ['kökleşen istikrar', 'durgunlukta canı sıkılan bir yan'],
    'five': ['zorlukta güç keşfi', 'yaralı gurur, şefkat ihtiyacı'],
    'six': ['akışta ilerleme', 'gecikmiş bir vedanın ağırlığı'],
    'seven': ['sabırla büyüme', 'tereddüt ve erteleme hâli'],
    'eight': ['disiplinli bir tempo', 'yıpranan bir ritmi onarma isteği'],
    'nine': ['direnç ve sebat', 'yorgun bir bekleyiş'],
    'ten': ['tamamlama eşiği', 'yükün fazlasını bırakma vakti'],
    'page': ['naif bir merak', 'çekingen bir içe dönüş'],
    'knight': ['hareket ve cesaret', 'sabırsızlığı sakinleştirme'],
    'queen': ['şefkatli bir otorite', 'soğuyan duyguyu ısıtma ihtiyacı'],
    'king': ['bilge bir yönetim', 'katılığı yumuşatma çağrısı'],
    // TR varyantlar
    'as': ['nazik bir başlangıç', 'çekingen ama dürüst bir başlama'],
    'iki': ['denge arayışı', 'ikilemin yumuşak baskısı'],
    'üç': ['iş birliği sıcaklığı', 'dağınık hisleri toplama ihtiyacı'],
    'uc': ['is birligi sicakligi', 'daginik hisleri toplama ihtiyaci'],
    'dört': ['kökleşen istikrar', 'durgunlukta canı sıkılan bir yan'],
    'dort': ['koklesen istikrar', 'durgunlukta cani sikilan bir yan'],
    'beş': ['zorlukta güç keşfi', 'yaralı gurur, şefkat ihtiyacı'],
    'bes': ['zorlukta guc kesfi', 'yarali gurur, sefkat ihtiyaci'],
    'altı': ['akışta ilerleme', 'gecikmiş bir vedanın ağırlığı'],
    'alti': ['akista ilerleme', 'gecikmis bir vedanin agirligi'],
    'yedi': ['sabırla büyüme', 'tereddüt ve erteleme hali'],
    'sekiz': ['disiplinli bir tempo', 'yıpranan bir ritmi onarma isteği'],
    'dokuz': ['direnç ve sebat', 'yorgun bir bekleyiş'],
    'on': ['tamamlama eşiği', 'yükün fazlasını bırakma vakti'],
    'prens': ['naif bir merak', 'çekingen bir içe dönüş'],
    'şövalye': ['hareket ve cesaret', 'sabırsızlığı sakinleştirme'],
    'sovalye': ['hareket ve cesaret', 'sabirsizligi sakinlestirme'],
    'kraliçe': ['şefkatli bir otorite', 'soğuyan duyguyu ısıtma ihtiyacı'],
    'kralice': ['sefkatli bir otorite', 'soguyan duyguyu isitma ihtiyaci'],
    'kral': ['bilge bir yönetim', 'katılığı yumuşatma çağrısı'],
    'none': ['nazik bir kıpırtı', 'yumuşak bir dalgalanma'],
  };
}

// ===== Tiny data class =====
class _Vibe {
  final String light;
  final String shadow;
  const _Vibe({required this.light, required this.shadow});
}
