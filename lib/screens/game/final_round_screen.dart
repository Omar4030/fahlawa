import 'dart:async';
import 'package:flutter/material.dart';
import '../../models/question_model.dart';
import '../../models/team_model.dart';
import '../../services/firebase_service.dart';

// ── Palette ───────────────────────────────────────────────────────────────────
const Color _kBg     = Color(0xFF1A1A2E);
const Color _kPanel  = Color(0xFF16213E);
const Color _kDark   = Color(0xFF2D2D44);
const Color _kOrange = Color(0xFFFF6B00);
const Color _kGreen  = Color(0xFF4CAF50);
const Color _kRed    = Color(0xFFE53935);
const Color _kBlue   = Color(0xFF0077B6);

enum _Phase { betting, question, answer, award }

// ── Screen ────────────────────────────────────────────────────────────────────

class FinalRoundScreen extends StatefulWidget {
  const FinalRoundScreen({super.key});

  @override
  State<FinalRoundScreen> createState() => _FinalRoundScreenState();
}

class _FinalRoundScreenState extends State<FinalRoundScreen> {
  late List<TeamModel> _teams;
  late String _gameName;
  bool _argsInit = false;

  // Question
  QuestionModel? _question;
  bool _loading = true;
  String? _loadError;

  // Phase
  _Phase _phase = _Phase.betting;

  // Bets — one per team (index matches _teams index)
  late List<int> _bets;

  // Award selection — which teams answered correctly (multi-select)
  final Set<int> _winners = {};

  // Timer (only active during question phase)
  static const _kTotal = 60;
  int _secsLeft = _kTotal;
  bool _running = false;
  Timer? _ticker;

  // ── Lifecycle ─────────────────────────────────────────────────────────────

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_argsInit) return;
    _argsInit = true;

    final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
    _teams    = List<TeamModel>.from(args['teams'] as List);
    _gameName = (args['gameName'] as String?) ?? 'فهلوة';
    _bets     = List.filled(_teams.length, 0);

    _fetchQuestion();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  // ── Data ──────────────────────────────────────────────────────────────────

  Future<void> _fetchQuestion() async {
    try {
      final q = await FirebaseService.instance.getFinalQuestion();
      if (!mounted) return;
      setState(() {
        _question  = q;
        _loading   = false;
        _loadError = q == null ? 'لا توجد أسئلة نهائية في قاعدة البيانات' : null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() { _loading = false; _loadError = 'خطأ في تحميل السؤال'; });
    }
  }

  // ── Timer ─────────────────────────────────────────────────────────────────

  void _startTimer() {
    _running = true;
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_running || _secsLeft == 0) return;
      setState(() => _secsLeft--);
    });
  }

  void _toggleTimer() => setState(() => _running = !_running);
  void _resetTimer()  => setState(() { _secsLeft = _kTotal; _running = true; });
  void _stopTimer()   { _ticker?.cancel(); _running = false; }

  String get _timerLabel {
    final m = _secsLeft ~/ 60;
    final s = _secsLeft  % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  // ── Bet helpers ───────────────────────────────────────────────────────────

  void _changeBet(int teamIdx, int delta) {
    final max  = _teams[teamIdx].score;
    final next = (_bets[teamIdx] + delta).clamp(0, max > 0 ? max : 0);
    setState(() => _bets[teamIdx] = next);
  }

  void _startQuestion() {
    setState(() => _phase = _Phase.question);
    _startTimer();
  }

  void _revealAnswer() {
    _stopTimer();
    setState(() => _phase = _Phase.answer);
  }

  void _goToAward() => setState(() => _phase = _Phase.award);

  void _confirmAward() {
    // Apply bets: winners gain their bet, losers lose their bet
    for (int i = 0; i < _teams.length; i++) {
      if (_winners.contains(i)) {
        _teams[i].score += _bets[i];
      } else {
        _teams[i].score -= _bets[i];
      }
    }

    Navigator.pushReplacementNamed(context, '/winner', arguments: {
      'teams':    _teams,
      'gameName': _gameName,
    });
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  // ── Top bar ───────────────────────────────────────────────────────────────

  Widget _buildTopBar() {
    return Container(
      color: const Color(0xFF0F0F1A),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        textDirection: TextDirection.rtl,
        children: [
          // Title
          const Text('🎯  الجولة الأخيرة',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Colors.white)),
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
          _topBtn('خروج', Icons.exit_to_app_rounded,
              () => Navigator.popUntil(context, ModalRoute.withName('/'))),
        ],
      ),
    );
  }

  Widget _topBtn(String label, IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(color: _kDark, borderRadius: BorderRadius.circular(8)),
        child: Row(
          textDirection: TextDirection.rtl,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white70, size: 13),
            const SizedBox(width: 4),
            Text(label, style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }

  // ── Body ──────────────────────────────────────────────────────────────────

  Widget _buildBody() {
    return switch (_phase) {
      _Phase.betting  => _buildBettingPhase(),
      _Phase.question => _buildQuestionPhase(),
      _Phase.answer   => _buildAnswerPhase(),
      _Phase.award    => _buildAwardPhase(),
    };
  }

  // ── Betting phase ─────────────────────────────────────────────────────────

  Widget _buildBettingPhase() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          // Headline
          const Text('كل أو لا شيء',
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Colors.white)),
          const SizedBox(height: 6),
          const Text('حدّد كل فريق عدد النقاط التي يراهن بها',
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.white60)),
          const SizedBox(height: 28),
          // Bet cards per team
          Expanded(
            child: Row(
              textDirection: TextDirection.rtl,
              children: List.generate(_teams.length, (i) => Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: i == 0 ? 0 : 10),
                  child: _BetCard(
                    team: _teams[i],
                    bet: _bets[i],
                    onDecrease: () => _changeBet(i, -50),
                    onIncrease: () => _changeBet(i, 50),
                    onMax: () => setState(() => _bets[i] = _teams[i].score > 0 ? _teams[i].score : 0),
                    onZero: () => setState(() => _bets[i] = 0),
                  ),
                ),
              )),
            ),
          ),
          const SizedBox(height: 24),
          // Loading / error
          if (_loading)
            const CircularProgressIndicator(color: _kOrange)
          else if (_loadError != null)
            _errorBanner()
          else
            _bigBtn('ابدأ الجولة الأخيرة 🎯', _kOrange, onTap: _startQuestion),
        ],
      ),
    );
  }

  Widget _errorBanner() {
    return Column(
      children: [
        Text('⚠️  $_loadError',
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white54, fontSize: 13)),
        const SizedBox(height: 12),
        _bigBtn('حاول مجدداً', _kDark, onTap: () {
          setState(() { _loading = true; _loadError = null; });
          _fetchQuestion();
        }),
      ],
    );
  }

  // ── Question phase ────────────────────────────────────────────────────────

  Widget _buildQuestionPhase() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Container(
        decoration: BoxDecoration(
          color: _kPanel,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _kOrange.withValues(alpha: 0.6), width: 2),
        ),
        child: Column(
          children: [
            _buildTimerBar(),
            // Bet summary
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                textDirection: TextDirection.rtl,
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: List.generate(_teams.length, (i) => Text(
                  '${_teams[i].name}: ${_bets[i]} نقطة رهان',
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontSize: 11, fontWeight: FontWeight.w700,
                    color: i == 0 ? _kOrange : _kBlue,
                  ),
                )),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(_question!.text,
                        textAlign: TextAlign.right,
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w900,
                            color: Colors.white, height: 1.6)),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                textDirection: TextDirection.rtl,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _actionBtn('الإجابة', _kGreen, onTap: _revealAnswer),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimerBar() {
    final progress   = _secsLeft / _kTotal;
    final timerColor = _secsLeft > 20 ? Colors.white
        : _secsLeft > 10 ? Colors.orange : Colors.red;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        textDirection: TextDirection.rtl,
        children: [
          _timerIconBtn(_running ? Icons.pause_rounded : Icons.play_arrow_rounded,
              onTap: _toggleTimer),
          const SizedBox(width: 8),
          Text(_timerLabel,
              style: TextStyle(
                fontSize: 20, fontWeight: FontWeight.w900, color: timerColor,
                fontFeatures: const [FontFeature.tabularFigures()],
              )),
          const SizedBox(width: 8),
          _timerIconBtn(Icons.replay_rounded, onTap: _resetTimer),
          const SizedBox(width: 10),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: progress, minHeight: 8,
                backgroundColor: _kDark,
                valueColor: AlwaysStoppedAnimation<Color>(
                  _secsLeft > 20 ? _kOrange : _secsLeft > 10 ? Colors.orange : Colors.red,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _timerIconBtn(IconData icon, {required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 34, height: 34,
        decoration: BoxDecoration(color: _kDark, borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, color: Colors.white70, size: 18),
      ),
    );
  }

  // ── Answer phase ──────────────────────────────────────────────────────────

  Widget _buildAnswerPhase() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Container(
        decoration: BoxDecoration(
          color: _kPanel,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _kOrange.withValues(alpha: 0.6), width: 2),
        ),
        child: Column(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(_question!.text,
                        textAlign: TextAlign.right,
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(fontSize: 15, color: Colors.white60, height: 1.5)),
                    const SizedBox(height: 20),
                    Divider(color: _kOrange.withValues(alpha: 0.4), thickness: 1),
                    const SizedBox(height: 16),
                    const Text('الإجابة الصحيحة:',
                        textDirection: TextDirection.rtl,
                        style: TextStyle(fontSize: 13, color: _kOrange, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),
                    Text(_question!.answer,
                        textAlign: TextAlign.right,
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(
                            fontSize: 26, fontWeight: FontWeight.w900,
                            color: Colors.white, height: 1.4)),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                textDirection: TextDirection.rtl,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _actionBtn('أي فريق ؟', _kBlue, onTap: _goToAward),
                  _actionBtn('ارجع للسؤال', _kDark,
                      icon: Icons.arrow_forward_rounded,
                      onTap: () => setState(() => _phase = _Phase.question)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Award phase ───────────────────────────────────────────────────────────

  Widget _buildAwardPhase() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const Text('من أجاب صح ؟',
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white)),
          const SizedBox(height: 8),
          const Text('يمكنك اختيار فريق واحد أو كليهما',
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.white60)),
          const SizedBox(height: 28),
          // Team checkboxes
          Wrap(
            spacing: 16, runSpacing: 12, alignment: WrapAlignment.center,
            children: List.generate(_teams.length, (i) {
              final selected = _winners.contains(i);
              return GestureDetector(
                onTap: () => setState(() {
                  if (selected) { _winners.remove(i); } else { _winners.add(i); }
                }),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 150,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  decoration: BoxDecoration(
                    color: selected ? _kGreen : _kDark,
                    borderRadius: BorderRadius.circular(40),
                    border: Border.all(
                      color: selected ? _kGreen : Colors.white24,
                      width: 2,
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(selected ? '✓' : '○',
                          style: TextStyle(fontSize: 18, color: selected ? Colors.white : Colors.white38)),
                      const SizedBox(height: 4),
                      Text(_teams[i].name,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w900,
                            color: selected ? Colors.white : Colors.white54,
                          )),
                      const SizedBox(height: 4),
                      Text(selected ? '+${_bets[i]}' : '-${_bets[i]}',
                          style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w700,
                            color: selected ? Colors.white70 : Colors.red.shade300,
                          )),
                    ],
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 24),
          // Nobody button — deselects all
          GestureDetector(
            onTap: () => setState(() => _winners.clear()),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 260,
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: _winners.isEmpty ? Colors.grey.shade600 : _kDark,
                borderRadius: BorderRadius.circular(40),
                border: Border.all(
                  color: _winners.isEmpty ? Colors.grey.shade400 : Colors.white12,
                  width: 2,
                ),
              ),
              child: Text('ولا أحد',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w900,
                    color: _winners.isEmpty ? Colors.white : Colors.white38,
                  )),
            ),
          ),
          const SizedBox(height: 32),
          // Confirm
          _bigBtn('تأكيد النتائج ✓', _kOrange, onTap: _confirmAward),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => setState(() => _phase = _Phase.answer),
            child: const Text('العودة للإجابة',
                style: TextStyle(color: Colors.white54, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  // ── Shared helpers ────────────────────────────────────────────────────────

  Widget _bigBtn(String label, Color color, {required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(30)),
        child: Text(label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white)),
      ),
    );
  }

  Widget _actionBtn(String label, Color color, {IconData? icon, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(24)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          textDirection: TextDirection.rtl,
          children: [
            if (icon != null) ...[Icon(icon, color: Colors.white, size: 16), const SizedBox(width: 6)],
            Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Colors.white)),
          ],
        ),
      ),
    );
  }
}

// ── Bet card ──────────────────────────────────────────────────────────────────

class _BetCard extends StatelessWidget {
  final TeamModel team;
  final int bet;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;
  final VoidCallback onMax;
  final VoidCallback onZero;

  const _BetCard({
    required this.team,
    required this.bet,
    required this.onDecrease,
    required this.onIncrease,
    required this.onMax,
    required this.onZero,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF16213E),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white12, width: 1),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Team name
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: _kOrange,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(team.name,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Colors.white)),
          ),
          const SizedBox(height: 8),
          // Current score
          Text('رصيدك: ${team.score}',
              textDirection: TextDirection.rtl,
              style: const TextStyle(fontSize: 12, color: Colors.white54)),
          const SizedBox(height: 12),
          // Bet display
          Text('$bet', style: const TextStyle(
              fontSize: 36, fontWeight: FontWeight.w900, color: Colors.white)),
          const Text('نقطة', style: TextStyle(fontSize: 11, color: Colors.white54)),
          const SizedBox(height: 12),
          // +/- buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _btn(Icons.remove, onDecrease),
              const SizedBox(width: 12),
              _btn(Icons.add, onIncrease),
            ],
          ),
          const SizedBox(height: 8),
          // Quick presets
          Row(
            children: [
              Expanded(child: _presetBtn('صفر', onZero, Colors.white24)),
              const SizedBox(width: 6),
              Expanded(child: _presetBtn('الكل', onMax, _kRed)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _btn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40, height: 40,
        decoration: BoxDecoration(
          color: _kDark, shape: BoxShape.circle,
          border: Border.all(color: _kOrange.withValues(alpha: 0.5), width: 1.5),
        ),
        child: Icon(icon, color: _kOrange, size: 20),
      ),
    );
  }

  Widget _presetBtn(String label, VoidCallback onTap, Color color) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
        child: Text(label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
      ),
    );
  }
}
