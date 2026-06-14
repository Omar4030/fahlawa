class TeamModel {
  final String name;
  int _score = 0;

  int get score => _score;
  set score(int value) => _score = value < 0 ? 0 : value;

  // Cards the team selected at setup (3 of the 5 available)
  final List<String> selectedCards;

  // Cards already spent during the game
  final List<String> usedPowerCards;

  TeamModel({
    required this.name,
    int score = 0,
    List<String>? selectedCards,
    List<String>? usedPowerCards,
  })  : _score = score < 0 ? 0 : score,
        selectedCards = selectedCards ?? [],
        usedPowerCards = usedPowerCards ?? [];

  bool hasCard(String card) =>
      selectedCards.contains(card) && !usedPowerCards.contains(card);

  void spendCard(String card) {
    if (!usedPowerCards.contains(card)) usedPowerCards.add(card);
  }

  TeamModel copyWith({String? name, int? score, List<String>? selectedCards, List<String>? usedPowerCards}) =>
      TeamModel(
        name: name ?? this.name,
        score: score ?? _score,
        selectedCards: selectedCards ?? List.from(this.selectedCards),
        usedPowerCards: usedPowerCards ?? List.from(this.usedPowerCards),
      );
}

// ── Power card catalogue ───────────────────────────────────────────────────────

class PowerCard {
  // Identifiers
  static const String doubleAnswer  = 'double_answer';   // جاوب جوابين
  static const String callFriend    = 'call_friend';     // اتصال بصديق
  static const String hole          = 'hole';            // الحفرة
  static const String rest          = 'rest';            // استريح
  static const String trap          = 'trap';            // الفخ

  static const List<String> all = [
    doubleAnswer,
    callFriend,
    hole,
    rest,
    trap,
  ];

  static String label(String card) => switch (card) {
        doubleAnswer => 'جاوب جوابين',
        callFriend   => 'اتصال بصديق',
        hole         => 'الحفرة',
        rest         => 'استريح',
        trap         => 'الفخ',
        _            => card,
      };

  static String emoji(String card) => switch (card) {
        doubleAnswer => '✌️',
        callFriend   => '📞',
        hole         => '📟',
        rest         => '🤚',
        trap         => '👊',
        _            => '❓',
      };

  // Color accent per card (for the selection ring)
  static int color(String card) => switch (card) {
        doubleAnswer => 0xFF2196F3,  // blue
        callFriend   => 0xFF4CAF50,  // green
        hole         => 0xFF795548,  // brown
        rest         => 0xFFE53935,  // red
        trap         => 0xFFFFC107,  // yellow/gold
        _            => 0xFF888888,
      };

  // Short description shown as tooltip / game hint
  static String description(String card) => switch (card) {
        doubleAnswer => 'يُكشف عن جوابين صحيحين',
        callFriend   => '30 ثانية إضافية',
        hole         => 'الفريق الثاني يخسر نقاط السؤال',
        rest         => 'تخطّى دورك',
        trap         => 'إذا أخطأ الخصم يخسر ضعف النقاط',
        _            => '',
      };
}
