import 'package:flutter/material.dart';

import 'content.dart';
import 'widgets.dart';

/// The cat teaches a sum with pictures instead of just giving the answer: "Let's count together",
/// then the counting happens one step at a time, each step spoken, on fingers, objects, a number
/// line and (when it fits) a clock face: 7 + 5 means move 5 hours on from 7 and land on 12.
///
/// With [reveal] false the picture stops before the total so the child can finish it.
class MathTrickView extends StatefulWidget {
  final AppCtx app;
  final MathTrick trick;
  final bool reveal;

  /// Called once the cat has finished speaking and showing everything.
  final VoidCallback? onDone;
  const MathTrickView(this.app, this.trick, {super.key, this.reveal = true, this.onDone});

  @override
  State<MathTrickView> createState() => _MathTrickViewState();
}

class _MathTrickViewState extends State<MathTrickView> {
  int _step = 0;

  MathTrick get t => widget.trick;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    final v = widget.app.voice;
    await v.sayWait("Let's count together.");
    if (!mounted) return;
    await v.sayWait(switch (t.op) {
      '+' => 'Start with ${t.a}. Now count on ${t.b} more.',
      '−' => 'Start with ${t.a}. Now take away ${t.b}, one at a time.',
      _ => '${t.a} groups of ${t.b}.',
    });
    for (var i = 1; i <= t.steps; i++) {
      if (!mounted) return;
      setState(() => _step = i);
      await v.sayWait('${_value(i)}');
    }
    if (!mounted) return;
    await v.sayWait(widget.reveal
        ? (t.op == '+'
            ? '${t.a} plus ${t.b} makes ${t.result}.'
            : t.op == '−'
                ? '${t.a} minus ${t.b} leaves ${t.result}.'
                : '${t.a} times ${t.b} makes ${t.result}.')
        : (t.op == '−' ? 'How many are left?' : 'Now you count them all. How many?'));
    if (mounted) widget.onDone?.call();
  }

  /// The running total after [step] counting steps.
  int _value(int step) => switch (t.op) {
        '+' => t.a + step,
        '−' => t.a - step,
        _ => t.b * step,
      };

  @override
  Widget build(BuildContext context) {
    final finished = _step >= t.steps;
    final shown = _step == 0 && t.op == '×' ? 0 : _value(_step);
    return Material(
      color: Colors.white,
      elevation: 3,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          key: const ValueKey('math-trick'),
          children: [
            const Text("🧮 Let's count together",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kInk)),
            const SizedBox(height: 8),
            if (t.op != '×' && t.a <= 10 && t.result <= 10 && (t.op == '−' || t.a + t.b <= 10)) ...[
              _hands(t.op == '+' ? t.a + _step : t.a - _step),
              const SizedBox(height: 8),
            ],
            _objects(),
            if (t.op != '×') ...[const SizedBox(height: 8), _numberLine(shown)],
            if (t.onClock) ...[
              const SizedBox(height: 8),
              ClockFace(((_value(_step) - 1) % 12) + 1, 0, size: 120),
              Text(
                _step == 0
                    ? "Start at ${t.a} o'clock"
                    : 'Move $_step hour${_step == 1 ? '' : 's'} ${t.op == '+' ? 'forward' : 'back'}',
                style: const TextStyle(fontSize: 13, color: kInk),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              finished && !widget.reveal ? '?' : '$shown',
              key: const ValueKey('math-trick-total'),
              style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w900, color: kInk),
            ),
          ],
        ),
      ),
    );
  }

  /// Two hands of five fingers: the raised ones are the number we are on.
  Widget _hands(int up) {
    Widget hand(int from) => Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < 5; i++)
            Container(
              width: 16,
              height: 36,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                color: from + i < up ? kOrange : const Color(0xFFE0E0E0),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
        ]);
    return Row(
      key: const ValueKey('math-trick-hands'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [const Text('✋'), hand(0), const SizedBox(width: 10), hand(5), const Text('🤚')],
    );
  }

  Widget _dot(String emoji, {double opacity = 1}) =>
      Opacity(opacity: opacity, child: Text(emoji, style: const TextStyle(fontSize: 26)));

  Widget _objects() {
    switch (t.op) {
      case '+':
        return Wrap(alignment: WrapAlignment.center, children: [
          for (var i = 0; i < t.a; i++) _dot('🍎'),
          for (var i = 0; i < t.b; i++) _dot('🍊', opacity: i < _step ? 1 : 0.2),
        ]);
      case '−':
        return Wrap(alignment: WrapAlignment.center, children: [
          for (var i = 0; i < t.a; i++) _dot(i >= t.a - _step ? '❌' : '🍎'),
        ]);
      default:
        return Column(children: [
          for (var g = 0; g < t.a; g++)
            Opacity(
              opacity: g < _step ? 1 : 0.2,
              child: Wrap(alignment: WrapAlignment.center, children: [
                for (var i = 0; i < t.b; i++) const Text('🍎', style: TextStyle(fontSize: 20)),
              ]),
            ),
        ]);
    }
  }

  Widget _numberLine(int at) {
    final top = t.op == '+' ? t.result : t.a;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(children: [
        for (var n = 0; n <= top; n++)
          Container(
            width: 26,
            height: 30,
            margin: const EdgeInsets.symmetric(horizontal: 1),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: n == at ? kOrange : (n == t.a ? kMint : const Color(0xFFF5F5F5)),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text('$n',
                style: TextStyle(
                    fontSize: 13, fontWeight: n == at ? FontWeight.w900 : FontWeight.w500, color: kInk)),
          ),
      ]),
    );
  }
}

/// "Show me how" for Big Math (see math_lesson.dart): the owl says each step while the board
/// follows it: columns with the carry or the borrow, a grid of dots split into easy parts, jumps
/// counted in b's, or a number split into tens and ones. What is said is written underneath.
///
/// With [reveal] false the last step (the answer) is held back so the child can pick it.
class BigMathView extends StatefulWidget {
  final AppCtx app;
  final MathLesson lesson;
  final bool reveal;
  final VoidCallback? onDone;
  const BigMathView(this.app, this.lesson, {super.key, this.reveal = true, this.onDone});

  @override
  State<BigMathView> createState() => _BigMathViewState();
}

class _BigMathViewState extends State<BigMathView> {
  /// The step on the board (-1 before the first one is said).
  int _at = -1;

  MathLesson get l => widget.lesson;
  List<LessonStep> get _steps => [for (final s in l.steps) if (widget.reveal || !s.answer) s];
  LessonStep get _now => _at < 0 ? const LessonStep('') : _steps[_at];

  @override
  void initState() {
    super.initState();
    // after the first frame: the lesson changes the board and the voice, which must not happen mid-build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _run();
    });
  }

  Future<void> _run() async {
    final v = widget.app.voice;
    final steps = _steps;
    for (var i = 0; i < steps.length; i++) {
      if (!mounted) return;
      setState(() => _at = i);
      await v.sayWait(steps[i].say);
    }
    if (!mounted) return;
    if (!widget.reveal) await v.sayWait('Now you pick the answer!');
    if (mounted) widget.onDone?.call();
  }

  static const _ink = TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: kInk, height: 1.1);

  @override
  Widget build(BuildContext context) {
    final lines = [for (var i = 0; i <= _at && i < _steps.length; i++) _steps[i].line]..removeWhere((s) => s.isEmpty);
    final done = _at >= 0 && _steps[_at].answer;
    return Material(
      color: Colors.white,
      elevation: 3,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          key: const ValueKey('big-math'),
          children: [
            const Text("🦉 Let's work it out", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kInk)),
            const SizedBox(height: 10),
            FittedBox(fit: BoxFit.scaleDown, child: _board()),
            if (lines.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                key: const ValueKey('big-math-lines'),
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(color: const Color(0xFF2E4A3F), borderRadius: BorderRadius.circular(12)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  for (var i = 0; i < lines.length; i++)
                    Text(lines[i],
                        style: TextStyle(
                            fontSize: 16,
                            height: 1.4,
                            color: i == lines.length - 1 ? Colors.white : Colors.white70,
                            fontWeight: i == lines.length - 1 ? FontWeight.bold : FontWeight.normal)),
                ]),
              ),
            ],
            const SizedBox(height: 8),
            Text(done ? '${l.result}' : '?',
                key: const ValueKey('big-math-total'),
                style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w900, color: kInk)),
          ],
        ),
      ),
    );
  }

  Widget _board() => switch (l.kind) {
        LessonKind.add || LessonKind.sub => _columns(),
        LessonKind.mul => _grid(),
        LessonKind.div || LessonKind.missing => _jumps(),
        LessonKind.half || LessonKind.double => _groups(),
      };

  // ------------------------------------------------------------------ columns
  /// The sum written on paper: tens under tens, ones under ones, the carry (or the borrow) on top,
  /// the answer written under the line one column at a time.
  Widget _columns() {
    final s = _now;
    final add = l.kind == LessonKind.add;
    final width = '${l.result}'.length > 2 ? 3 : 2;
    Color? lit(int col) => s.focus == col ? const Color(0xFFFFE0B2) : null;

    Widget cell(String text, {int col = 0, TextStyle? style, bool crossed = false}) => Container(
          width: 40,
          height: 42,
          alignment: Alignment.center,
          color: col == 0 ? null : lit(col),
          child: Text(text,
              style: (style ?? _ink).copyWith(
                  decoration: crossed ? TextDecoration.lineThrough : null, decorationColor: Colors.red, decorationThickness: 3)),
        );

    // the column of each place: 1 the ones, 2 the tens (the hundreds sit with the tens)
    int colOf(int i) => i == width - 1 ? 1 : 2;
    List<String> digits(int n) => '$n'.padLeft(width).split('');

    const small = TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.red);
    final top = List.filled(width, '');
    if (s.mark && add) top[width - 2] = '1';
    if (s.mark && !add) {
      top[width - 2] = '${l.a ~/ 10 - 1}';
      top[width - 1] = '${l.a % 10 + 10}';
    }
    final ans = '${l.result}'.padLeft(width).split('');
    String written(int i) {
      if (s.shown >= 2) return (!add && l.result < 10 && i < width - 1) ? '' : ans[i].trim();
      if (s.shown == 1 && i == width - 1) return ans[i];
      return '';
    }

    return Column(key: const ValueKey('big-math-columns'), mainAxisSize: MainAxisSize.min, children: [
      Row(mainAxisSize: MainAxisSize.min, children: [
        const SizedBox(width: 34),
        for (var i = 0; i < width; i++) cell(top[i], col: colOf(i), style: small),
      ]),
      Row(mainAxisSize: MainAxisSize.min, children: [
        const SizedBox(width: 34),
        for (var i = 0; i < width; i++)
          cell(digits(l.a)[i].trim(), col: colOf(i), crossed: s.mark && !add && i >= width - 2),
      ]),
      Row(mainAxisSize: MainAxisSize.min, children: [
        SizedBox(width: 34, child: Text(add ? '+' : '−', textAlign: TextAlign.center, style: _ink)),
        for (var i = 0; i < width; i++) cell(digits(l.b)[i].trim(), col: colOf(i)),
      ]),
      Container(width: 34 + 40.0 * width, height: 3, color: kInk),
      Row(mainAxisSize: MainAxisSize.min, children: [
        const SizedBox(width: 34),
        for (var i = 0; i < width; i++) cell(written(i), col: colOf(i), style: _ink.copyWith(color: kTeal)),
      ]),
      Row(mainAxisSize: MainAxisSize.min, children: [
        const SizedBox(width: 34),
        for (var i = 0; i < width; i++)
          SizedBox(
            width: 40,
            child: Text(i == width - 1 ? 'ones' : (i == width - 2 ? 'tens' : ''),
                textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: kInk)),
          ),
      ]),
    ]);
  }

  // ------------------------------------------------------------------ grid
  /// rows × cols dots. Split lessons draw a gap where the row is cut, the first part orange and the
  /// second mint as they are worked out; counting lessons light the rows counted so far.
  Widget _grid() {
    final s = _now;
    final split = l.split;
    Color dot(int r, int c) {
      if (split == 0) {
        if (s.focus == 2 || r < s.shown) return kOrange;
        return const Color(0xFFE0E0E0);
      }
      final first = c < split;
      if (s.focus >= 1 && first) return kOrange;
      if (s.focus >= 2 && !first) return kTeal;
      return const Color(0xFFE0E0E0);
    }

    final size = l.cols > 10 || l.rows > 10 ? 11.0 : 14.0;
    return Column(key: const ValueKey('big-math-grid'), mainAxisSize: MainAxisSize.min, children: [
      for (var r = 0; r < l.rows; r++)
        Row(mainAxisSize: MainAxisSize.min, children: [
          for (var c = 0; c < l.cols; c++) ...[
            if (s.mark && split > 0 && c == split) Container(width: 2, height: size + 4, color: Colors.red),
            Container(
              width: size,
              height: size,
              margin: const EdgeInsets.all(2),
              decoration: BoxDecoration(color: dot(r, c), shape: BoxShape.circle),
            ),
          ],
          if (split == 0)
            SizedBox(
              width: 34,
              child: Text(r < s.shown ? '${l.cols * (r + 1)}' : '',
                  textAlign: TextAlign.right, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: kInk)),
            ),
        ]),
      if (s.mark && split > 0)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text('${l.rows} × $split   +   ${l.rows} × ${l.cols - split}',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: kInk)),
        ),
    ]);
  }

  // ------------------------------------------------------------------ jumps
  /// Counting in b's towards the target: one bubble per jump, numbered underneath.
  Widget _jumps() {
    final s = _now;
    final k = l.result;
    Widget bubble(String text, String under, Color c) => Padding(
          padding: const EdgeInsets.all(3),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: c, shape: BoxShape.circle),
              child: Text(text, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: kInk)),
            ),
            Text(under, style: const TextStyle(fontSize: 11, color: kInk)),
          ]),
        );
    return SizedBox(
      key: const ValueKey('big-math-jumps'),
      width: 300,
      child: Wrap(alignment: WrapAlignment.center, children: [
        for (var i = 1; i <= k; i++)
          bubble(i <= s.shown ? '${l.b * i}' : '', i <= s.shown ? 'jump $i' : '',
              i <= s.shown ? (i == k ? kMint : const Color(0xFFFFE0B2)) : const Color(0xFFF5F5F5)),
        bubble('🎯', '${l.a}', s.shown >= k ? kMint : const Color(0xFFF5F5F5)),
      ]),
    );
  }

  // ------------------------------------------------------------------ halves and doubles
  /// The number as tens sticks and ones dots, and once worked out, the two equal groups.
  Widget _groups() {
    final s = _now;
    final half = l.kind == LessonKind.half;
    Widget blocks(int n, Color c) => Wrap(spacing: 3, runSpacing: 3, crossAxisAlignment: WrapCrossAlignment.end, children: [
          for (var i = 0; i < n ~/ 10; i++) Container(width: 8, height: 40, color: c),
          for (var i = 0; i < n % 10; i++)
            Container(width: 8, height: 8, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
        ]);
    Widget plate(int n, Color c) => Container(
          width: 130,
          constraints: const BoxConstraints(minHeight: 60),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
              color: const Color(0xFFFFF8E1), borderRadius: BorderRadius.circular(14), border: Border.all(color: c, width: 2)),
          child: Column(children: [blocks(n, c), const SizedBox(height: 4), Text('$n', style: const TextStyle(fontWeight: FontWeight.bold))]),
        );
    final part = half ? l.a ~/ 2 : l.a;
    return Column(key: const ValueKey('big-math-groups'), mainAxisSize: MainAxisSize.min, children: [
      if (half) SizedBox(width: 270, child: Center(child: plate(l.a, kInk))),
      if (half) const Text('⬇️', style: TextStyle(fontSize: 18)),
      Opacity(
        opacity: s.shown >= 1 || !half ? 1 : 0.25,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          plate(part, kOrange),
          const Padding(padding: EdgeInsets.all(4), child: Text('+', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
          plate(part, kTeal),
        ]),
      ),
    ]);
  }
}
