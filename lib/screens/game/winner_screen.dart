import 'dart:math';
import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import '../../models/team_model.dart';
import '../../services/sound_service.dart';

const Color _kBg     = Color(0xFF1A1A2E);
const Color _kOrange = Color(0xFFFF6B00);
const Color _kBlue   = Color(0xFF0077B6);
const Color _kDark   = Color(0xFF2D2D44);

class WinnerScreen extends StatefulWidget {
  const WinnerScreen({super.key});

  @override
  State<WinnerScreen> createState() => _WinnerScreenState();
}

class _WinnerScreenState extends State<WinnerScreen>
    with SingleTickerProviderStateMixin {
  late List<TeamModel> _teams;
  late String _gameName;
  bool _argsInit = false;

  late AnimationController _pulse;
  late Animation<double> _scale;
  late ConfettiController _confetti;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _scale = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: _pulse, curve: Curves.easeInOut),
    );
    _confetti = ConfettiController(duration: const Duration(seconds: 6));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_argsInit) return;
    _argsInit = true;

    final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
    _teams    = List<TeamModel>.from(args['teams'] as List);
    _gameName = (args['gameName'] as String?) ?? 'فهلوة';

    // Play fanfare and confetti after args are loaded
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_isTie) {
        _confetti.play();
        SoundService.instance.playFanfare();
      }
    });
  }

  @override
  void dispose() {
    _pulse.dispose();
    _confetti.dispose();
    super.dispose();
  }

  // Determine winner(s). Returns empty list if tie.
  List<int> get _winnerIndices {
    final maxScore = _teams.map((t) => t.score).reduce(max);
    final winners  = <int>[];
    for (int i = 0; i < _teams.length; i++) {
      if (_teams[i].score == maxScore) winners.add(i);
    }
    return winners.length == _teams.length ? [] : winners; // all equal = tie
  }

  bool get _isTie => _winnerIndices.isEmpty;

  @override
  Widget build(BuildContext context) {
    final winners = _winnerIndices;

    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Stack(
          children: [
            // Confetti bursts from top-center
            Align(
              alignment: Alignment.topCenter,
              child: ConfettiWidget(
                confettiController: _confetti,
                blastDirectionality: BlastDirectionality.explosive,
                numberOfParticles: 30,
                gravity: 0.15,
                colors: const [
                  Color(0xFFFF6B00), Color(0xFFFFD700), Color(0xFF0077B6),
                  Color(0xFF4CAF50), Color(0xFFE91E63),
                ],
              ),
            ),
            Column(
              children: [
                _buildTopBar(),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                    child: Column(
                      children: [
                        const SizedBox(height: 16),
                        _buildTrophy(winners),
                        const SizedBox(height: 28),
                        _buildResultTitle(winners),
                        const SizedBox(height: 32),
                        _buildScoreBoard(),
                        const SizedBox(height: 40),
                        _buildActions(),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Container(
      color: const Color(0xFF0F0F1A),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        textDirection: TextDirection.rtl,
        children: [
          const Text('🏆  النتيجة النهائية',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Colors.white)),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(color: _kOrange, borderRadius: BorderRadius.circular(12)),
            child: const Text('فهلوة',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Colors.white)),
          ),
          Expanded(
            child: Text(_gameName,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildTrophy(List<int> winners) {
    return ScaleTransition(
      scale: _scale,
      child: Text(
        _isTie ? '🤝' : '🏆',
        style: const TextStyle(fontSize: 90),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildResultTitle(List<int> winners) {
    if (_isTie) {
      return Column(
        children: [
          const Text('تعادل!',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 36, fontWeight: FontWeight.w900, color: Colors.white)),
          const SizedBox(height: 8),
          const Text('كلا الفريقين تعادلا بنفس النقاط',
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: TextStyle(fontSize: 15, color: Colors.white60)),
        ],
      );
    }

    final winnerNames = winners.map((i) => _teams[i].name).join(' و ');
    return Column(
      children: [
        const Text('الفائز هو:',
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
            style: TextStyle(fontSize: 18, color: Colors.white60, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        Text(
          winnerNames,
          textAlign: TextAlign.center,
          textDirection: TextDirection.rtl,
          style: const TextStyle(
            fontSize: 38,
            fontWeight: FontWeight.w900,
            color: _kOrange,
            shadows: [Shadow(color: Colors.orange, blurRadius: 18)],
          ),
        ),
        const SizedBox(height: 12),
        // Confetti row
        const Text('🎉 🎊 🎉', style: TextStyle(fontSize: 28), textAlign: TextAlign.center),
      ],
    );
  }

  Widget _buildScoreBoard() {
    final sorted = [..._teams]..sort((a, b) => b.score.compareTo(a.score));
    final maxScore = sorted.first.score;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF16213E),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        children: [
          const Text('النتائج النهائية',
              textDirection: TextDirection.rtl,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white54)),
          const SizedBox(height: 16),
          ...List.generate(_teams.length, (i) {
            final isWinner = _winnerIndices.contains(i);
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _ScoreRow(
                team: _teams[i],
                isWinner: isWinner,
                isTie: _isTie,
                maxScore: maxScore,
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildActions() {
    return Column(
      children: [
        _bigBtn('العب مرة ثانية 🔁', _kOrange, onTap: () {
          Navigator.pushNamedAndRemoveUntil(
              context, '/game-setup', ModalRoute.withName('/'));
        }),
        const SizedBox(height: 14),
        _bigBtn('العودة للرئيسية 🏠', _kDark, onTap: () {
          Navigator.popUntil(context, ModalRoute.withName('/'));
        }),
      ],
    );
  }

  Widget _bigBtn(String label, Color color, {required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(30)),
        child: Text(label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Colors.white)),
      ),
    );
  }
}

// ── Score row ─────────────────────────────────────────────────────────────────

class _ScoreRow extends StatelessWidget {
  final TeamModel team;
  final bool isWinner;
  final bool isTie;
  final int maxScore;

  const _ScoreRow({
    required this.team,
    required this.isWinner,
    required this.isTie,
    required this.maxScore,
  });

  @override
  Widget build(BuildContext context) {
    final barWidth = maxScore > 0 ? (team.score / maxScore).clamp(0.0, 1.0) : 0.0;
    final barColor = isWinner && !isTie ? _kOrange : _kBlue;

    return Row(
      textDirection: TextDirection.rtl,
      children: [
        // Trophy for winner
        SizedBox(
          width: 28,
          child: Text(
            isWinner && !isTie ? '🏆' : '',
            style: const TextStyle(fontSize: 18),
          ),
        ),
        const SizedBox(width: 6),
        // Name
        SizedBox(
          width: 90,
          child: Text(
            team.name,
            textDirection: TextDirection.rtl,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: isWinner && !isTie ? Colors.white : Colors.white70,
            ),
          ),
        ),
        const SizedBox(width: 10),
        // Bar
        Expanded(
          child: Stack(
            children: [
              Container(
                height: 22,
                decoration: BoxDecoration(
                  color: const Color(0xFF2D2D44),
                  borderRadius: BorderRadius.circular(11),
                ),
              ),
              FractionallySizedBox(
                widthFactor: barWidth,
                child: Container(
                  height: 22,
                  decoration: BoxDecoration(
                    color: barColor.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        // Score number
        SizedBox(
          width: 50,
          child: Text(
            '${team.score}',
            textAlign: TextAlign.left,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: isWinner && !isTie ? _kOrange : Colors.white54,
            ),
          ),
        ),
      ],
    );
  }
}
