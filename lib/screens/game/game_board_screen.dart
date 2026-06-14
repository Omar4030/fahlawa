import 'package:flutter/material.dart';
import '../../models/category_model.dart';
import '../../models/team_model.dart';

// ── Constants ─────────────────────────────────────────────────────────────────

const List<int> kPointValues = [200, 400, 600];

// Dark board palette
const Color kBoardBg   = Color(0xFF1A1A2E);
const Color kCardBg    = Color(0xFFB8D4F0);  // light blue card background
const Color kTileBg    = Color(0xFF2D2D44);  // dark tile default
const Color kTileUsed  = Color(0xFF3A3A3A);
const Color kTeam1Color = Color(0xFFFF6B00); // orange  – right column
const Color kTeam2Color = Color(0xFF0077B6); // teal    – left  column

class GameBoardScreen extends StatefulWidget {
  const GameBoardScreen({super.key});

  @override
  State<GameBoardScreen> createState() => _GameBoardScreenState();
}

class _GameBoardScreenState extends State<GameBoardScreen> {
  late List<TeamModel> _teams;
  late List<CategoryModel> _categories;
  late String _gameName;
  bool _initialized = false;
  int _currentTeamIndex = 0;

  // categoryId → teamIndex (0|1) → used point values
  final Map<String, Map<int, Set<int>>> _usedTiles = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final args      = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
    final teamNames = args['teams']     as List<String>;
    final teamCards = args['teamCards'] as List<List<String>>;
    _gameName   = (args['gameName'] as String?) ?? 'فهلوة';
    _categories = List<CategoryModel>.from(args['categories'] as List);
    _teams = List.generate(
      teamNames.length,
      (i) => TeamModel(name: teamNames[i], selectedCards: List<String>.from(teamCards[i])),
    );
    for (final cat in _categories) {
      _usedTiles[cat.id] = {0: {}, 1: {}};
    }
  }

  TeamModel get _currentTeam => _teams[_currentTeamIndex];

  bool _isTileUsed(String catId, int teamIdx, int pts) =>
      _usedTiles[catId]?[teamIdx]?.contains(pts) ?? false;

  bool get _allTilesUsed => _categories.every((cat) =>
      [0, 1].every((t) => kPointValues.every((p) => _isTileUsed(cat.id, t, p))));

  Future<void> _onTileTap(CategoryModel cat, int points, int owningTeam) async {
    if (_isTileUsed(cat.id, owningTeam, points)) return;
    if (owningTeam != _currentTeamIndex) return;

    await Navigator.pushNamed(
      context,
      '/question',
      arguments: {
        'category':  cat,
        'points':    points,
        'teamIndex': owningTeam,
        'teams':     _teams,
        'gameName':  _gameName,
      },
    );

    if (!mounted) return;
    // Null result = user backed out without awarding; still mark tile and advance
    setState(() {
      _usedTiles[cat.id]![owningTeam]!.add(points);
      _currentTeamIndex = (_currentTeamIndex + 1) % _teams.length;
    });

    if (_allTilesUsed) {
      await Future.delayed(const Duration(milliseconds: 400));
      if (mounted) {
        Navigator.pushNamed(context, '/final-round', arguments: {
          'teams':    _teams,
          'gameName': _gameName,
        });
      }
    }
  }

  void _adjustScore(int teamIdx, int delta) =>
      setState(() => _teams[teamIdx].score += delta);

  // ── Power card handler (board-level — only REST works here) ─────────────────

  void _onBoardPowerCardTap(int teamIdx, String card) {
    if (teamIdx != _currentTeamIndex) return;
    if (!_teams[teamIdx].hasCard(card)) return;

    if (card == PowerCard.rest) {
      _confirmRestCard(teamIdx);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
          '${PowerCard.emoji(card)} ${PowerCard.label(card)} — يُستخدم أثناء السؤال',
          textDirection: TextDirection.rtl,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        backgroundColor: const Color(0xFF2D2D44),
        duration: const Duration(seconds: 2),
      ));
    }
  }

  void _confirmRestCard(int teamIdx) {
    showDialog(
      context: context,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: const Color(0xFF16213E),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('🤚  استريح',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white)),
          content: const Text(
              'تخطّى دورك — لا تُستهلك أي قطعة. يمر الدور للفريق الآخر.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 13)),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء', style: TextStyle(color: Colors.white54)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: kTeam1Color,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                Navigator.pop(context);
                _teams[teamIdx].spendCard(PowerCard.rest);
                setState(() =>
                    _currentTeamIndex = (_currentTeamIndex + 1) % _teams.length);
              },
              child: const Text('استريح', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBoardBg,
      body: SafeArea(
        child: Column(
          children: [
            _TopBar(
              gameName: _gameName,
              currentTeamName: _currentTeam.name,
              onExit: _confirmExit,
              onEndGame: _confirmExit,
            ),
            Expanded(child: _buildBoard()),
            _BottomBar(
              teams: _teams,
              activeTeamIndex: _currentTeamIndex,
              onScoreChange: _adjustScore,
              onCardTap: _onBoardPowerCardTap,
            ),
          ],
        ),
      ),
    );
  }

  // ── Board ──────────────────────────────────────────────────────────────────
  //
  // Uses LayoutBuilder so the 3×2 grid always fills the available space
  // exactly — no scrolling, no overflow.

  Widget _buildBoard() {
    const crossCount = 3;
    const rowCount   = 2;
    const gap        = 6.0;
    const padding    = 6.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final cardW = (constraints.maxWidth  - padding * 2 - gap * (crossCount - 1)) / crossCount;
        final cardH = (constraints.maxHeight - padding * 2 - gap * (rowCount    - 1)) / rowCount;

        return Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(padding),
              child: Column(
                children: List.generate(rowCount, (row) {
                  return Padding(
                    padding: EdgeInsets.only(top: row == 0 ? 0 : gap),
                    child: Row(
                      textDirection: TextDirection.ltr, // we handle RTL per card
                      children: List.generate(crossCount, (col) {
                        final i = row * crossCount + col;
                        if (i >= _categories.length) {
                          return SizedBox(width: cardW + (col == 0 ? 0 : gap));
                        }
                        final cat = _categories[i];
                        return Padding(
                          padding: EdgeInsets.only(left: col == 0 ? 0 : gap),
                          child: SizedBox(
                            width: cardW,
                            height: cardH,
                            child: _CategoryCard(
                              category: cat,
                              usedByTeam0: _usedTiles[cat.id]![0]!,
                              usedByTeam1: _usedTiles[cat.id]![1]!,
                              activeTeamIndex: _currentTeamIndex,
                              cardHeight: cardH,
                              onTileTap: (pts, team) => _onTileTap(cat, pts, team),
                            ),
                          ),
                        );
                      }),
                    ),
                  );
                }),
              ),
            ),
            // "All done" overlay banner
            if (_allTilesUsed)
              Positioned(
                top: 8, left: 8, right: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                  decoration: BoxDecoration(
                    color: kTeam1Color,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text('🏁  انتهت جميع الأسئلة!',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: Colors.white)),
                ),
              ),
          ],
        );
      },
    );
  }

  void _confirmExit() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF16213E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('خروج من اللعبة؟',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white)),
        content: const Text('ستُفقد نتائج اللعبة الحالية.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70)),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: kTeam1Color,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              Navigator.pop(context);
              Navigator.popUntil(context, ModalRoute.withName('/'));
            },
            child: const Text('خروج', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

// ── Top bar ────────────────────────────────────────────────────────────────────

class _TopBar extends StatelessWidget {
  final String gameName;
  final String currentTeamName;
  final VoidCallback onExit;
  final VoidCallback onEndGame;

  const _TopBar({
    required this.gameName,
    required this.currentTeamName,
    required this.onExit,
    required this.onEndGame,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF0F0F1A),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        textDirection: TextDirection.rtl,
        children: [
          // ── Right: turn badge + logo ─────────────────────────────────────
          _TurnPill(teamName: currentTeamName),
          const SizedBox(width: 8),
          const _LogoPill(),

          // ── Center: game name ────────────────────────────────────────────
          Expanded(
            child: Text(
              gameName,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),

          // ── Left: action buttons ─────────────────────────────────────────
          _TopBarBtn(label: 'انتهاء اللعبة', icon: Icons.flag_rounded, onTap: onEndGame),
          const SizedBox(width: 6),
          _TopBarBtn(label: 'الرجوع للوحة', icon: Icons.grid_view_rounded, onTap: () => Navigator.pop(context)),
          const SizedBox(width: 6),
          _TopBarBtn(label: 'خروج', icon: Icons.exit_to_app_rounded, onTap: onExit),
        ],
      ),
    );
  }
}

class _TurnPill extends StatelessWidget {
  final String teamName;
  const _TurnPill({required this.teamName});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: kTeam1Color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        'دور فريق : $teamName',
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Colors.white),
      ),
    );
  }
}

class _LogoPill extends StatelessWidget {
  const _LogoPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: kTeam1Color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Text(
        'فهلوة',
        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: Colors.white),
      ),
    );
  }
}

class _TopBarBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  const _TopBarBtn({required this.label, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xFF2D2D44),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          textDirection: TextDirection.rtl,
          children: [
            Icon(icon, color: Colors.white70, size: 13),
            const SizedBox(width: 4),
            Text(label, style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}

// ── Category card ──────────────────────────────────────────────────────────────
//
//  Receives its exact pixel dimensions from the LayoutBuilder above so it
//  can scale tiles and font sizes proportionally.
//
//  RTL row: first child = visual RIGHT = Team 1 tiles
//           last  child = visual LEFT  = Team 2 tiles

class _CategoryCard extends StatelessWidget {
  final CategoryModel category;
  final Set<int> usedByTeam0;
  final Set<int> usedByTeam1;
  final int activeTeamIndex;
  final double cardHeight;
  final void Function(int pts, int owningTeam) onTileTap;

  const _CategoryCard({
    required this.category,
    required this.usedByTeam0,
    required this.usedByTeam1,
    required this.activeTeamIndex,
    required this.cardHeight,
    required this.onTileTap,
  });

  @override
  Widget build(BuildContext context) {
    // Label at bottom is always 24px; tiles fill the rest.
    const labelH = 24.0;
    final bodyH  = cardHeight - labelH;

    // Tile dimensions scale with card height.
    final tileH   = ((bodyH - 16) / kPointValues.length - 4).clamp(18.0, 36.0);
    final tileW   = tileH * 1.9;
    final iconPct = tileH * 1.8; // emoji size

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        color: const Color(0xFF16213E),
        child: Column(
          children: [
            // ── Body: tiles + icon ────────────────────────────────────────
            SizedBox(
              height: bodyH,
              child: Row(
                textDirection: TextDirection.rtl,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // RIGHT → Team 1 (orange)
                  _TileColumn(
                    owningTeam: 0,
                    usedPoints: usedByTeam0,
                    isMyTurn: activeTeamIndex == 0,
                    tileW: tileW,
                    tileH: tileH,
                    onTap: (p) => onTileTap(p, 0),
                  ),
                  // CENTER icon
                  Expanded(
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      decoration: const BoxDecoration(
                        color: kCardBg,
                        borderRadius: BorderRadius.all(Radius.circular(8)),
                      ),
                      child: Center(
                        child: Text(
                          category.icon,
                          style: TextStyle(fontSize: iconPct.clamp(20, 44)),
                        ),
                      ),
                    ),
                  ),
                  // LEFT → Team 2 (teal)
                  _TileColumn(
                    owningTeam: 1,
                    usedPoints: usedByTeam1,
                    isMyTurn: activeTeamIndex == 1,
                    tileW: tileW,
                    tileH: tileH,
                    onTap: (p) => onTileTap(p, 1),
                  ),
                ],
              ),
            ),
            // ── Orange name label ─────────────────────────────────────────
            Container(
              height: labelH,
              width: double.infinity,
              color: kTeam1Color,
              alignment: Alignment.center,
              child: Text(
                category.name,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: (labelH * 0.45).clamp(9, 13),
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Tile column ────────────────────────────────────────────────────────────────

class _TileColumn extends StatelessWidget {
  final int owningTeam;
  final Set<int> usedPoints;
  final bool isMyTurn;
  final double tileW;
  final double tileH;
  final void Function(int) onTap;

  const _TileColumn({
    required this.owningTeam,
    required this.usedPoints,
    required this.isMyTurn,
    required this.tileW,
    required this.tileH,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: tileW + 6, // tile width + 3px side padding each side
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: kPointValues.map((p) => _PointTile(
            points: p,
            used: usedPoints.contains(p),
            locked: !usedPoints.contains(p) && !isMyTurn,
            width: tileW,
            height: tileH,
            onTap: () => onTap(p),
          )).toList(),
        ),
      ),
    );
  }
}

// ── Point tile — with flip animation ──────────────────────────────────────────

class _PointTile extends StatefulWidget {
  final int points;
  final bool used;
  final bool locked;
  final double width;
  final double height;
  final VoidCallback onTap;

  const _PointTile({
    required this.points,
    required this.used,
    required this.locked,
    required this.width,
    required this.height,
    required this.onTap,
  });

  @override
  State<_PointTile> createState() => _PointTileState();
}

class _PointTileState extends State<_PointTile>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;
  bool _wasUsed = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 300));
    _scale = TweenSequence([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.75), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 0.75, end: 1.0), weight: 1),
    ]).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
    _wasUsed = widget.used;
  }

  @override
  void didUpdateWidget(_PointTile old) {
    super.didUpdateWidget(old);
    if (!_wasUsed && widget.used) {
      _wasUsed = true;
      _ctrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color bg = widget.used ? kTileUsed : kTileBg;
    final Color textColor = widget.used
        ? Colors.white24
        : widget.locked
            ? Colors.white30
            : Colors.white;

    final fontSize = (widget.height * 0.38).clamp(8.0, 13.0);

    return GestureDetector(
      onTap: (widget.used || widget.locked) ? null : widget.onTap,
      child: ScaleTransition(
        scale: _scale,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(widget.height / 2),
            border: (!widget.used && !widget.locked)
                ? Border.all(color: Colors.white.withValues(alpha: 0.18), width: 1)
                : null,
          ),
          child: Center(
            child: Text(
              '${widget.points}',
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w900,
                color: textColor,
                height: 1,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Bottom bar ─────────────────────────────────────────────────────────────────

class _BottomBar extends StatelessWidget {
  final List<TeamModel> teams;
  final int activeTeamIndex;
  final void Function(int teamIdx, int delta) onScoreChange;
  final void Function(int teamIdx, String card) onCardTap;

  const _BottomBar({
    required this.teams,
    required this.activeTeamIndex,
    required this.onScoreChange,
    required this.onCardTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF0F0F1A),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        textDirection: TextDirection.rtl,
        children: List.generate(teams.length, (i) {
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: i == 0 ? 0 : 12, left: i == teams.length - 1 ? 0 : 12),
              child: _TeamPanel(
                team: teams[i],
                isActive: i == activeTeamIndex,
                teamIndex: i,
                onScoreChange: (d) => onScoreChange(i, d),
                onCardTap: (card) => onCardTap(i, card),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _TeamPanel extends StatelessWidget {
  final TeamModel team;
  final bool isActive;
  final int teamIndex;
  final void Function(int) onScoreChange;
  final void Function(String card) onCardTap;

  const _TeamPanel({
    required this.team,
    required this.isActive,
    required this.teamIndex,
    required this.onScoreChange,
    required this.onCardTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Name pill
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
          decoration: BoxDecoration(
            color: isActive ? kTeam1Color : const Color(0xFF2D2D44),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            team.name,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w900,
              color: isActive ? Colors.white : Colors.white54,
            ),
          ),
        ),
        const SizedBox(height: 6),

        // Power cards row
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'وسائل المساعدة',
              style: TextStyle(fontSize: 9, color: Colors.white.withValues(alpha: 0.45)),
            ),
            const SizedBox(width: 6),
            ...team.selectedCards.map((card) {
              final available = team.hasCard(card) && isActive;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: GestureDetector(
                  onTap: available ? () => onCardTap(card) : null,
                  child: _PowerCardIcon(card: card, available: available),
                ),
              );
            }),
          ],
        ),
        const SizedBox(height: 6),

        // Score row
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _ScoreBtn(
              icon: Icons.remove,
              active: isActive,
              onTap: () => onScoreChange(-200),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 50,
              child: TweenAnimationBuilder<int>(
                tween: IntTween(begin: team.score, end: team.score),
                duration: const Duration(milliseconds: 600),
                builder: (context, val, child) => Text(
                  '$val',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: isActive ? Colors.white : Colors.white38,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            _ScoreBtn(
              icon: Icons.add,
              active: isActive,
              onTap: () => onScoreChange(200),
            ),
          ],
        ),
      ],
    );
  }
}

class _PowerCardIcon extends StatelessWidget {
  final String card;
  final bool available;
  const _PowerCardIcon({required this.card, required this.available});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: '${PowerCard.label(card)}: ${PowerCard.description(card)}',
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: available
              ? Color(PowerCard.color(card)).withValues(alpha: 0.2)
              : const Color(0xFF2D2D44),
          shape: BoxShape.circle,
          border: Border.all(
            color: available ? Color(PowerCard.color(card)) : Colors.white12,
            width: 1.5,
          ),
        ),
        child: Center(
          child: Text(
            PowerCard.emoji(card),
            style: TextStyle(
              fontSize: 14,
              color: available ? null : Colors.grey.shade700,
            ),
          ),
        ),
      ),
    );
  }
}

class _ScoreBtn extends StatelessWidget {
  final IconData icon;
  final bool active;
  final VoidCallback onTap;
  const _ScoreBtn({required this.icon, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: active ? onTap : null,
      child: Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: active ? kTeam1Color.withValues(alpha: 0.2) : const Color(0xFF2D2D44),
          shape: BoxShape.circle,
          border: Border.all(
            color: active ? kTeam1Color : Colors.white12,
            width: 1.5,
          ),
        ),
        child: Icon(icon, size: 14, color: active ? kTeam1Color : Colors.white24),
      ),
    );
  }
}
