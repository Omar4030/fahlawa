import 'package:flutter/material.dart';
import '../../models/category_model.dart';
import '../../models/team_model.dart';
import '../../services/firebase_service.dart';
import '../../theme/app_theme.dart';

const int kRequiredCards = 3;

const List<CategoryModel> _kFallbackCategories = [
  CategoryModel(id: 'science',  name: 'علوم وتكنولوجيا', icon: '🔬'),
  CategoryModel(id: 'history',  name: 'تاريخ وجغرافيا',  icon: '🌍'),
  CategoryModel(id: 'sports',   name: 'رياضة',            icon: '⚽'),
  CategoryModel(id: 'arts',     name: 'فن وترفيه',        icon: '🎬'),
  CategoryModel(id: 'general',  name: 'ثقافة عامة',       icon: '💡'),
  CategoryModel(id: 'language', name: 'لغة وأدب',         icon: '📖'),
];

class GameSetupScreen extends StatefulWidget {
  const GameSetupScreen({super.key});

  @override
  State<GameSetupScreen> createState() => _GameSetupScreenState();
}

class _GameSetupScreenState extends State<GameSetupScreen> {
  final _gameNameCtrl  = TextEditingController();
  final _team1NameCtrl = TextEditingController();
  final _team2NameCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  final Set<String> _team1Cards = {};
  final Set<String> _team2Cards = {};

  List<CategoryModel> _categories = _kFallbackCategories;
  Set<String> _selectedCategoryIds = _kFallbackCategories.map((c) => c.id).toSet();
  bool _loadingCategories = true;

  bool _showTeam1CardError = false;
  bool _showTeam2CardError = false;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final cats = await FirebaseService.instance.getCategories();
      if (!mounted) return;
      if (cats.isNotEmpty) {
        setState(() {
          _categories = cats;
          _selectedCategoryIds = cats.map((c) => c.id).toSet();
        });
      }
    } catch (_) {
      // stay with fallback
    } finally {
      if (mounted) setState(() => _loadingCategories = false);
    }
  }

  @override
  void dispose() {
    _gameNameCtrl.dispose();
    _team1NameCtrl.dispose();
    _team2NameCtrl.dispose();
    super.dispose();
  }

  void _toggleCard(Set<String> teamCards, String card, VoidCallback refresh) {
    if (teamCards.contains(card)) {
      teamCards.remove(card);
    } else if (teamCards.length < kRequiredCards) {
      teamCards.add(card);
    }
    refresh();
  }

  void _startGame() {
    final team1Valid = _team1Cards.length == kRequiredCards;
    final team2Valid = _team2Cards.length == kRequiredCards;
    final formValid  = _formKey.currentState?.validate() ?? false;

    setState(() {
      _showTeam1CardError = !team1Valid;
      _showTeam2CardError = !team2Valid;
    });

    if (!formValid || !team1Valid || !team2Valid) return;

    final selectedCategories =
        _categories.where((c) => _selectedCategoryIds.contains(c.id)).toList();

    Navigator.pushNamed(
      context,
      '/game-board',
      arguments: {
        'gameName': _gameNameCtrl.text.trim(),
        'teams': [_team1NameCtrl.text.trim(), _team2NameCtrl.text.trim()],
        'teamCards': [_team1Cards.toList(), _team2Cards.toList()],
        'categories': selectedCategories,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // ── Game name ────────────────────────────────────────
                      _GameNameField(controller: _gameNameCtrl),
                      const SizedBox(height: 28),

                      // ── Teams side by side ───────────────────────────────
                      Row(
                        textDirection: TextDirection.rtl,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Team 1 — right column
                          Expanded(
                            child: _TeamColumn(
                              label: 'الفريق الأول',
                              teamColor: AppColors.primary,
                              controller: _team1NameCtrl,
                              selectedCards: _team1Cards,
                              showCardError: _showTeam1CardError,
                              onCardTap: (card) => setState(() {
                                _toggleCard(_team1Cards, card, () {});
                                _showTeam1CardError = false;
                              }),
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Team 2 — left column
                          Expanded(
                            child: _TeamColumn(
                              label: 'الفريق الثاني',
                              teamColor: const Color(0xFF0077B6),
                              controller: _team2NameCtrl,
                              selectedCards: _team2Cards,
                              showCardError: _showTeam2CardError,
                              onCardTap: (card) => setState(() {
                                _toggleCard(_team2Cards, card, () {});
                                _showTeam2CardError = false;
                              }),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // ── Categories ───────────────────────────────────────
                      _CategoriesSection(
                        categories: _categories,
                        selectedIds: _selectedCategoryIds,
                        loading: _loadingCategories,
                        onToggle: (id) => setState(() {
                          if (_selectedCategoryIds.contains(id)) {
                            if (_selectedCategoryIds.length > 1) _selectedCategoryIds.remove(id);
                          } else {
                            _selectedCategoryIds.add(id);
                          }
                        }),
                        onToggleAll: () => setState(() {
                          if (_selectedCategoryIds.length == _categories.length) {
                            _selectedCategoryIds = {_categories.first.id};
                          } else {
                            _selectedCategoryIds = _categories.map((c) => c.id).toSet();
                          }
                        }),
                      ),
                      const SizedBox(height: 32),

                      // ── Start button ─────────────────────────────────────
                      _StartButton(onTap: _startGame),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.blue, AppColors.blueLight],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        textDirection: TextDirection.rtl,
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 18),
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Text(
              'حدد معلومات الفرق',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white),
            ),
          ),
          const Text('🎮', style: TextStyle(fontSize: 26)),
        ],
      ),
    );
  }
}

// ── Game name field ────────────────────────────────────────────────────────────

class _GameNameField extends StatelessWidget {
  final TextEditingController controller;
  const _GameNameField({required this.controller});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 260,
      child: TextFormField(
        controller: controller,
        textAlign: TextAlign.center,
        textDirection: TextDirection.rtl,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        decoration: InputDecoration(
          hintText: 'اسم اللعبة',
          hintStyle: TextStyle(color: Colors.grey.shade400),
          filled: true,
          fillColor: AppColors.background,
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
          ),
        ),
      ),
    );
  }
}

// ── Team column ────────────────────────────────────────────────────────────────

class _TeamColumn extends StatelessWidget {
  final String label;
  final Color teamColor;
  final TextEditingController controller;
  final Set<String> selectedCards;
  final bool showCardError;
  final void Function(String card) onCardTap;

  const _TeamColumn({
    required this.label,
    required this.teamColor,
    required this.controller,
    required this.selectedCards,
    required this.showCardError,
    required this.onCardTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Team heading
        Text(
          label,
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.textDark),
        ),
        const SizedBox(height: 10),

        // Name field
        TextFormField(
          controller: controller,
          textAlign: TextAlign.right,
          textDirection: TextDirection.rtl,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          validator: (v) => (v == null || v.trim().isEmpty) ? 'الرجاء إدخال اسم $label' : null,
          decoration: InputDecoration(
            hintText: 'اسم الفريق',
            hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 12),
            filled: true,
            fillColor: AppColors.background,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: teamColor, width: 1.5),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.error, width: 1.5),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.error, width: 1.5),
            ),
            errorStyle: const TextStyle(fontSize: 10),
          ),
        ),
        const SizedBox(height: 14),

        // Power card section header
        Text(
          '$label : اختر $kRequiredCards وسائل مساعدة',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textMedium),
        ),
        const SizedBox(height: 10),

        // Power card grid (3 top, 2 bottom — centered)
        _PowerCardGrid(
          selectedCards: selectedCards,
          teamColor: teamColor,
          onTap: onCardTap,
        ),

        // Card count / error
        const SizedBox(height: 6),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: showCardError
              ? Text(
                  'اختر $kRequiredCards وسائل بالضبط',
                  key: const ValueKey('err'),
                  style: const TextStyle(fontSize: 10, color: AppColors.error, fontWeight: FontWeight.w700),
                )
              : Text(
                  '${selectedCards.length} / $kRequiredCards',
                  key: const ValueKey('count'),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: selectedCards.length == kRequiredCards ? AppColors.success : AppColors.textMedium,
                  ),
                ),
        ),
      ],
    );
  }
}

// ── Power card grid ────────────────────────────────────────────────────────────

class _PowerCardGrid extends StatelessWidget {
  final Set<String> selectedCards;
  final Color teamColor;
  final void Function(String) onTap;

  const _PowerCardGrid({
    required this.selectedCards,
    required this.teamColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cards = PowerCard.all;
    // Row of 3, then row of 2 centered
    final row1 = cards.take(3).toList();
    final row2 = cards.skip(3).toList();

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: row1.map((c) => _PowerCardButton(
            card: c,
            selected: selectedCards.contains(c),
            exhausted: !selectedCards.contains(c) && selectedCards.length >= kRequiredCards,
            teamColor: teamColor,
            onTap: () => onTap(c),
          )).toList(),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: row2.map((c) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: _PowerCardButton(
              card: c,
              selected: selectedCards.contains(c),
              exhausted: !selectedCards.contains(c) && selectedCards.length >= kRequiredCards,
              teamColor: teamColor,
              onTap: () => onTap(c),
            ),
          )).toList(),
        ),
      ],
    );
  }
}

// ── Single power card button ───────────────────────────────────────────────────

class _PowerCardButton extends StatelessWidget {
  final String card;
  final bool selected;
  final bool exhausted; // 3 already chosen and this one isn't one of them
  final Color teamColor;
  final VoidCallback onTap;

  const _PowerCardButton({
    required this.card,
    required this.selected,
    required this.exhausted,
    required this.teamColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cardColor = Color(PowerCard.color(card));

    return GestureDetector(
      onTap: exhausted ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 58,
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: selected ? cardColor.withValues(alpha: 0.1) : const Color(0xFFF5F5F5),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? cardColor : Colors.transparent,
            width: 2,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              PowerCard.emoji(card),
              style: TextStyle(
                fontSize: 26,
                color: exhausted ? null : null,
              ).copyWith(color: exhausted ? Colors.grey.shade400 : null),
            ),
            const SizedBox(height: 4),
            Text(
              PowerCard.label(card),
              textAlign: TextAlign.center,
              maxLines: 2,
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: exhausted
                    ? Colors.grey.shade400
                    : selected
                        ? cardColor
                        : AppColors.textMedium,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Categories section ─────────────────────────────────────────────────────────

class _CategoriesSection extends StatelessWidget {
  final List<CategoryModel> categories;
  final Set<String> selectedIds;
  final bool loading;
  final void Function(String) onToggle;
  final VoidCallback onToggleAll;

  const _CategoriesSection({
    required this.categories,
    required this.selectedIds,
    required this.loading,
    required this.onToggle,
    required this.onToggleAll,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          textDirection: TextDirection.rtl,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Row(
              textDirection: TextDirection.rtl,
              children: [
                Text('📚', style: TextStyle(fontSize: 18)),
                SizedBox(width: 6),
                Text('اختر الفئات',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.textDark)),
              ],
            ),
            if (!loading)
              GestureDetector(
                onTap: onToggleAll,
                child: Text(
                  selectedIds.length == categories.length ? 'إلغاء الكل' : 'اختيار الكل',
                  style: const TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w700),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 3))],
            border: Border.all(color: Colors.grey.shade100),
          ),
          child: loading
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2),
                  ),
                )
              : Column(
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.end,
                      children: categories.map((cat) {
                        final on = selectedIds.contains(cat.id);
                        return GestureDetector(
                          onTap: () => onToggle(cat.id),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: on ? AppColors.primary : AppColors.background,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: on ? AppColors.primary : AppColors.primary.withValues(alpha: 0.2),
                                width: 1.5,
                              ),
                              boxShadow: on
                                  ? [BoxShadow(color: AppColors.primary.withValues(alpha: 0.22), blurRadius: 6, offset: const Offset(0, 2))]
                                  : [],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              textDirection: TextDirection.rtl,
                              children: [
                                Text(cat.icon, style: const TextStyle(fontSize: 14)),
                                const SizedBox(width: 5),
                                Text(
                                  cat.name,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: on ? Colors.white : AppColors.textDark,
                                  ),
                                ),
                                if (on) ...[
                                  const SizedBox(width: 4),
                                  const Icon(Icons.check_circle_rounded, color: Colors.white, size: 13),
                                ],
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '${selectedIds.length} / ${categories.length} فئات مختارة',
                      style: const TextStyle(fontSize: 11, color: AppColors.textMedium, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

// ── Start button ───────────────────────────────────────────────────────────────

class _StartButton extends StatelessWidget {
  final VoidCallback onTap;
  const _StartButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.primary, Color(0xFFFF8C42)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(color: AppColors.primary.withValues(alpha: 0.4), blurRadius: 16, offset: const Offset(0, 6)),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          textDirection: TextDirection.rtl,
          children: const [
            Text('قسّملي الفرق  🚀',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white)),
          ],
        ),
      ),
    );
  }
}
