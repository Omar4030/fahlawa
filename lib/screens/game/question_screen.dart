import 'dart:async';
import 'package:flutter/material.dart';
import '../../models/category_model.dart';
import '../../models/question_model.dart';
import '../../models/team_model.dart';
import '../../services/firebase_service.dart';
import '../../services/sound_service.dart';

// ── Palette ───────────────────────────────────────────────────────────────────
const Color _kBg     = Color(0xFF1A1A2E);
const Color _kPanel  = Color(0xFF16213E);
const Color _kDark   = Color(0xFF2D2D44);
const Color _kOrange = Color(0xFFFF6B00);
const Color _kGreen  = Color(0xFF4CAF50);
const Color _kRed    = Color(0xFFE53935);
const Color _kBlue   = Color(0xFF0077B6);

// ── Phase ─────────────────────────────────────────────────────────────────────
enum _Phase { question, answer, award }

// ── Screen ────────────────────────────────────────────────────────────────────

class QuestionScreen extends StatefulWidget {
  const QuestionScreen({super.key});

  @override
  State<QuestionScreen> createState() => _QuestionScreenState();
}

class _QuestionScreenState extends State<QuestionScreen> {
  // Route args
  late CategoryModel _category;
  late int _points;
  late int _activeTeamIndex;
  late List<TeamModel> _teams;
  late String _gameName;
  bool _argsInit = false;

  // Question
  QuestionModel? _question;
  bool _loading = true;
  String? _loadError;

  // Phase
  _Phase _phase = _Phase.question;

  // Timer
  static const _kTotal = 60;
  int _secsLeft = _kTotal;
  bool _running = true;
  Timer? _ticker;

  // ── Power-card state ───────────────────────────────────────────────────────

  // double_answer: set when card is activated; cleared when second attempt begins
  bool _doubleAttemptAvailable = false;
  bool _isSecondAttempt = false;

  // call_friend: timer is simply paused + this flag shows the "استمر" UI
  bool _callFriendPaused = false;

  // hole: one-shot, applied immediately on activation
  bool _holeUsed = false;

  // trap: set by the opposing team; penalty applied at award time
  bool _trapActive = false;

  // Score flash (hole animation)
  int? _flashTeamIdx;
  int? _flashDelta;

  // Steal mechanic
  bool _isStealAttempt = false;  // other team trying to steal after nobody
  // _stealTeamIdx = 1 - _activeTeamIndex during steal

  // Low-timer tick (plays sound each second in last 5s)
  int _lastTickPlayed = -1;

  // ── Lifecycle ─────────────────────────────────────────────────────────────

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_argsInit) return;
    _argsInit = true;

    final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
    _category        = args['category']  as CategoryModel;
    _points          = args['points']    as int;
    _activeTeamIndex = args['teamIndex'] as int;
    _teams           = List<TeamModel>.from(args['teams'] as List);
    _gameName        = (args['gameName'] as String?) ?? 'فهلوة';

    _fetchQuestion();
    _startTimer();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  // ── Data ──────────────────────────────────────────────────────────────────

  Future<void> _fetchQuestion() async {
    try {
      final q = await FirebaseService.instance.getQuestion(
        categoryId: _category.id,
        points: _points,
        teamNumber: _activeTeamIndex + 1,
      );
      if (!mounted) return;
      setState(() {
        _question  = q;
        _loading   = false;
        _loadError = q == null ? 'لم يُعثر على سؤال' : null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() { _loading = false; _loadError = 'خطأ في تحميل السؤال'; });
    }
  }

  // ── Timer ─────────────────────────────────────────────────────────────────

  void _startTimer() {
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_running || _secsLeft == 0) return;
      setState(() => _secsLeft--);
      if (_secsLeft <= 5 && _secsLeft != _lastTickPlayed) {
        _lastTickPlayed = _secsLeft;
        SoundService.instance.playTick();
      }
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

  // ── Phase transitions ─────────────────────────────────────────────────────

  void _revealAnswer() {
    _stopTimer();
    setState(() => _phase = _Phase.answer);
  }

  void _goToAward()    => setState(() => _phase = _Phase.award);
  void _backToAnswer() => setState(() => _phase = _Phase.answer);

  void _secondAttempt() {
    setState(() {
      _phase = _Phase.question;
      _doubleAttemptAvailable = false;
      _isSecondAttempt = true;
      _secsLeft = 30;
      _running  = true;
    });
    _ticker?.cancel();
    _startTimer();
  }

  // Award scores directly on shared TeamModel objects so board sees changes.
  void _award(int winnerIdx) {
    if (winnerIdx >= 0) {
      _teams[winnerIdx].score += _points;
      SoundService.instance.playCorrect();
    }

    // Trap: active team got it wrong → they lose 2× the tile value
    if (_trapActive && winnerIdx != _activeTeamIndex) {
      _teams[_activeTeamIndex].score -= _points * 2;
    }

    // "ولا أحد" on first attempt → offer steal to opposing team
    if (winnerIdx < 0 && !_isStealAttempt) {
      SoundService.instance.playWrong();
      _offerSteal();
      return;
    }

    if (winnerIdx < 0) SoundService.instance.playWrong();

    Navigator.pop(context, {'markTile': true});
  }

  void _offerSteal() {
    final stealTeam = _teams[1 - _activeTeamIndex];
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: const Color(0xFF16213E),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('🏴‍☠️  سرقة!',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white, fontSize: 22)),
          content: Text(
            'هل يريد فريق "${stealTeam.name}" محاولة الإجابة وسرقة النقاط؟',
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pop(context, {'markTile': true}); // skip steal
              },
              child: const Text('لا', style: TextStyle(color: Colors.white54, fontSize: 16, fontWeight: FontWeight.w700)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0077B6),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                Navigator.pop(context);
                setState(() {
                  _isStealAttempt = true;
                  _phase = _Phase.question;
                  _secsLeft = 20;
                  _running = true;
                  _lastTickPlayed = -1;
                });
                _ticker?.cancel();
                _startTimer();
              },
              child: const Text('نعم، يريد!', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }

  // ── Power cards ───────────────────────────────────────────────────────────

  int get _opposing => 1 - _activeTeamIndex;

  // Called when the ACTIVE team taps one of their cards in the side panel.
  void _onActiveCardTap(String card) {
    if (!_teams[_activeTeamIndex].hasCard(card)) return;

    switch (card) {
      case PowerCard.doubleAnswer:
        if (_doubleAttemptAvailable || _isSecondAttempt) {
          _showSnack('جاوب جوابين — مفعّل بالفعل أو استُخدم');
          return;
        }
        _confirmCardUse(card: card, teamIdx: _activeTeamIndex, onConfirm: () {
          _teams[_activeTeamIndex].spendCard(card);
          setState(() => _doubleAttemptAvailable = true);
        });

      case PowerCard.callFriend:
        if (_callFriendPaused) {
          _showSnack('الوقت متوقف بالفعل');
          return;
        }
        _confirmCardUse(card: card, teamIdx: _activeTeamIndex, onConfirm: () {
          _teams[_activeTeamIndex].spendCard(card);
          setState(() { _running = false; _callFriendPaused = true; });
        });

      case PowerCard.hole:
        if (_holeUsed) { _showSnack('الحفرة استُخدمت بالفعل'); return; }
        _confirmCardUse(card: card, teamIdx: _activeTeamIndex, onConfirm: () {
          _teams[_activeTeamIndex].spendCard(card);
          _teams[_opposing].score -= _points;
          setState(() {
            _holeUsed     = true;
            _flashTeamIdx = _opposing;
            _flashDelta   = -_points;
          });
          Future.delayed(const Duration(seconds: 2), () {
            if (mounted) setState(() { _flashTeamIdx = null; _flashDelta = null; });
          });
        });

      default:
        _showSnack('${PowerCard.label(card)} — يُستخدم أثناء السؤال فقط');
    }
  }

  // Called when the OPPOSING team taps one of their cards (only trap is valid here).
  void _onOpposingCardTap(String card) {
    if (!_teams[_opposing].hasCard(card)) return;

    if (card != PowerCard.trap) {
      _showSnack('هذه الوسيلة تُستخدم من قِبل الفريق النشط');
      return;
    }
    if (_trapActive) { _showSnack('الفخ مفعّل بالفعل'); return; }

    _confirmCardUse(card: card, teamIdx: _opposing, onConfirm: () {
      _teams[_opposing].spendCard(card);
      setState(() => _trapActive = true);
    });
  }

  void _confirmCardUse({
    required String card,
    required int teamIdx,
    required VoidCallback onConfirm,
  }) {
    showDialog(
      context: context,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: const Color(0xFF16213E),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('${PowerCard.emoji(card)}  ${PowerCard.label(card)}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.white)),
          content: Text(PowerCard.description(card),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 13)),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء', style: TextStyle(color: Colors.white54)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(PowerCard.color(card)),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                Navigator.pop(context);
                SoundService.instance.playPowerCard();
                onConfirm();
              },
              child: const Text('استخدام', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, textDirection: TextDirection.rtl,
          style: const TextStyle(fontWeight: FontWeight.w700)),
      backgroundColor: const Color(0xFF2D2D44),
      duration: const Duration(seconds: 2),
    ));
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
            Expanded(
              child: Row(
                textDirection: TextDirection.rtl,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _buildMainPanel()),
                  _buildSidePanel(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Top bar ───────────────────────────────────────────────────────────────

  Widget _buildTopBar() {
    return Container(
      color: const Color(0xFF0F0F1A),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        textDirection: TextDirection.rtl,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: _kOrange, borderRadius: BorderRadius.circular(20)),
            child: Text('دور فريق : ${_teams[_activeTeamIndex].name}',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Colors.white)),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(color: _kOrange, borderRadius: BorderRadius.circular(12)),
            child: const Text('فهلوة',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: Colors.white)),
          ),
          Expanded(
            child: Text(_gameName,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white)),
          ),
          _topBtn('الرجوع للوحة', Icons.grid_view_rounded, () => Navigator.pop(context)),
          const SizedBox(width: 6),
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

  // ── Main panel ────────────────────────────────────────────────────────────

  Widget _buildMainPanel() {
    final borderColor = _isStealAttempt
        ? const Color(0xFF0077B6)
        : _trapActive
            ? Colors.amber.withValues(alpha: 0.8)
            : _kOrange.withValues(alpha: 0.6);

    return Container(
      margin: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: _kPanel,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: _trapActive || _isStealAttempt ? 3 : 2),
      ),
      child: Column(
        children: [
          if (_isStealAttempt) _stealBanner(),
          if (_trapActive && !_isStealAttempt) _trapBanner(),
          if (_phase != _Phase.award) _buildTimerBar(),
          Expanded(child: _buildPhaseContent()),
          _buildBottomActions(),
        ],
      ),
    );
  }

  Widget _stealBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFF0077B6).withValues(alpha: 0.15),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
      ),
      child: Text(
        '🏴‍☠️  محاولة سرقة من فريق ${_teams[1 - _activeTeamIndex].name} — 20 ثانية',
        textAlign: TextAlign.center,
        textDirection: TextDirection.rtl,
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF60CAFF)),
      ),
    );
  }

  Widget _trapBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: Colors.amber.withValues(alpha: 0.12),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
      ),
      child: const Text('⚠️  الفخ مفعّل — الخطأ يُكلّف ضعف النقاط',
          textAlign: TextAlign.center,
          textDirection: TextDirection.rtl,
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.amber)),
    );
  }

  // ── Timer bar ─────────────────────────────────────────────────────────────

  Widget _buildTimerBar() {
    final progress   = _secsLeft / _kTotal;
    final timerColor = _secsLeft > 20
        ? Colors.white
        : _secsLeft > 10
            ? Colors.orange
            : Colors.red;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        textDirection: TextDirection.rtl,
        children: [
          // When call_friend is paused, show استمر button instead of pause icon
          if (_callFriendPaused)
            _actionBtn('استمر ▶', _kGreen, onTap: () {
              setState(() { _running = true; _callFriendPaused = false; });
            })
          else
            _timerIconBtn(
              _running ? Icons.pause_rounded : Icons.play_arrow_rounded,
              onTap: _toggleTimer,
            ),
          const SizedBox(width: 8),
          if (_callFriendPaused)
            const Text('متوقف مؤقتاً ⏸',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Colors.amber))
          else
            Text(_timerLabel,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: timerColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
                )),
          const SizedBox(width: 8),
          if (!_callFriendPaused)
            _timerIconBtn(Icons.replay_rounded, onTap: _resetTimer),
          const SizedBox(width: 10),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: _kDark,
                valueColor: AlwaysStoppedAnimation<Color>(
                  _callFriendPaused
                      ? Colors.amber
                      : _secsLeft > 20
                          ? _kOrange
                          : _secsLeft > 10
                              ? Colors.orange
                              : Colors.red,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(color: _kDark, borderRadius: BorderRadius.circular(14)),
            child: Text('$_points نقطة',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: Colors.white)),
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

  // ── Phase content ─────────────────────────────────────────────────────────

  Widget _buildPhaseContent() {
    if (_loading) return const Center(child: CircularProgressIndicator(color: _kOrange));
    if (_loadError != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('⚠️', style: TextStyle(fontSize: 40)),
            const SizedBox(height: 12),
            Text(_loadError!, style: const TextStyle(color: Colors.white54, fontSize: 14)),
            const SizedBox(height: 16),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: _kOrange),
              onPressed: () => Navigator.pop(context),
              child: const Text('رجوع',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      );
    }

    return switch (_phase) {
      _Phase.question => _buildQuestionContent(),
      _Phase.answer   => _buildAnswerContent(),
      _Phase.award    => _buildAwardContent(),
    };
  }

  Widget _buildQuestionContent() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (_isSecondAttempt)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: _kBlue.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _kBlue),
              ),
              child: const Text('✌️  محاولة ثانية — 30 ثانية',
                  textDirection: TextDirection.rtl,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white70)),
            ),
          Text(
            _question!.text,
            textAlign: TextAlign.right,
            textDirection: TextDirection.rtl,
            style: const TextStyle(
              fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white, height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnswerContent() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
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
                  fontSize: 26, fontWeight: FontWeight.w900, color: Colors.white, height: 1.4)),
        ],
      ),
    );
  }

  Widget _buildAwardContent() {
    // During steal, only the stealing team can get the points
    final stealerIdx = _isStealAttempt ? 1 - _activeTeamIndex : -1;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            _isStealAttempt
                ? 'هل سرق فريق ${_teams[stealerIdx].name} النقاط؟'
                : 'أي فريق جاوب صح ؟',
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white),
          ),
          const SizedBox(height: 28),
          // During steal, show only the stealing team button
          Wrap(
            spacing: 16, runSpacing: 12, alignment: WrapAlignment.center,
            children: _isStealAttempt
                ? [_awardTeamBtn(_teams[stealerIdx].name, onTap: () => _award(stealerIdx))]
                : List.generate(_teams.length, (i) =>
                    _awardTeamBtn(_teams[i].name, onTap: () => _award(i))),
          ),
          const SizedBox(height: 16),
          // Second attempt button (visible when double_answer was used)
          if (_doubleAttemptAvailable && !_isSecondAttempt) ...[
            _altBtn('✌️  محاولة ثانية', _kBlue, onTap: _secondAttempt),
            const SizedBox(height: 12),
          ],
          _awardNobodyBtn(),
        ],
      ),
    );
  }

  Widget _awardTeamBtn(String name, {required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 150, padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(color: _kRed, borderRadius: BorderRadius.circular(40)),
        child: Text(name, textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white)),
      ),
    );
  }

  Widget _altBtn(String label, Color color, {required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 220, padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(30)),
        child: Text(label, textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Colors.white)),
      ),
    );
  }

  Widget _awardNobodyBtn() {
    return GestureDetector(
      onTap: () => _award(-1),
      child: Container(
        width: 260, padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(color: Colors.grey.shade700, borderRadius: BorderRadius.circular(40)),
        child: const Text('ولا أحد', textAlign: TextAlign.center,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white70)),
      ),
    );
  }

  // ── Bottom actions ────────────────────────────────────────────────────────

  Widget _buildBottomActions() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: Row(
        textDirection: TextDirection.rtl,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: switch (_phase) {
          _Phase.question => [
              _categoryPill(),
              if (!_loading && _loadError == null)
                _actionBtn('الإجابة', _kGreen, onTap: _revealAnswer),
            ],
          _Phase.answer => [
              _actionBtn('أي فريق ؟', _kBlue, onTap: _goToAward),
              _actionBtn('ارجع للسؤال', _kDark,
                  icon: Icons.arrow_forward_rounded,
                  onTap: () => setState(() => _phase = _Phase.question)),
            ],
          _Phase.award => [
              _actionBtn('العودة للإجابة', _kGreen, onTap: _backToAnswer),
            ],
        },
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

  Widget _categoryPill() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(color: _kDark, borderRadius: BorderRadius.circular(16)),
      child: Text(_category.name,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white70)),
    );
  }

  // ── Side panel ────────────────────────────────────────────────────────────

  Widget _buildSidePanel() {
    return Container(
      width: 140,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      color: const Color(0xFF0F0F1A),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: List.generate(_teams.length, (i) => _SideTeamCard(
          team: _teams[i],
          isActive: i == _activeTeamIndex,
          flashDelta: _flashTeamIdx == i ? _flashDelta : null,
          onCardTap: (card) => i == _activeTeamIndex
              ? _onActiveCardTap(card)
              : _onOpposingCardTap(card),
        )),
      ),
    );
  }
}

// ── Side team card ────────────────────────────────────────────────────────────

class _SideTeamCard extends StatelessWidget {
  final TeamModel team;
  final bool isActive;
  final int? flashDelta;
  final void Function(String card) onCardTap;

  const _SideTeamCard({
    required this.team,
    required this.isActive,
    required this.flashDelta,
    required this.onCardTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF16213E),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isActive ? _kOrange.withValues(alpha: 0.5) : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: Column(
        children: [
          // Name pill
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 5),
            decoration: BoxDecoration(
              color: isActive ? _kOrange : const Color(0xFF2D2D44),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              team.name,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w900,
                color: isActive ? Colors.white : Colors.white54,
              ),
            ),
          ),
          const SizedBox(height: 6),
          // Score + optional flash
          Stack(
            alignment: Alignment.center,
            children: [
              Text('${team.score}',
                  style: TextStyle(
                    fontSize: 22, fontWeight: FontWeight.w900,
                    color: isActive ? Colors.white : Colors.white38,
                  )),
              if (flashDelta != null)
                Positioned(
                  top: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: _kRed,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      flashDelta! < 0 ? '$flashDelta' : '+$flashDelta',
                      style: const TextStyle(
                          fontSize: 11, fontWeight: FontWeight.w900, color: Colors.white),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          // Power cards label
          const Text('وسائل المساعدة',
              style: TextStyle(fontSize: 8, color: Colors.white38)),
          const SizedBox(height: 6),
          // Power card circles — tappable
          Wrap(
            spacing: 4, runSpacing: 4, alignment: WrapAlignment.center,
            children: team.selectedCards.map((card) {
              final avail = team.hasCard(card);
              return GestureDetector(
                onTap: avail ? () => onCardTap(card) : null,
                child: Container(
                  width: 28, height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: avail
                        ? Color(PowerCard.color(card)).withValues(alpha: 0.2)
                        : const Color(0xFF2D2D44),
                    border: Border.all(
                      color: avail ? Color(PowerCard.color(card)) : Colors.white12,
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: Text(PowerCard.emoji(card),
                        style: TextStyle(fontSize: 12, color: avail ? null : Colors.transparent)),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
