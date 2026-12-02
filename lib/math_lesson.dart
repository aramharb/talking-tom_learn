/// "Show me how" for Big Math: Ollie the owl walks through a big sum one spoken step at a time,
/// the way it is done on paper. Numbers too big to count on fingers (see MathTrick) are taught with
/// a method instead:
///
/// * `47 + 35`: columns, ones first, carry the ten
/// * `63 − 28`: columns, borrow a ten when the ones are too small
/// * `7 × 8`:   a grid of dots split into two easy parts (7 × 5 and 7 × 3), then add them
/// * `56 ÷ 8` and `8 × ? = 56`: count in 8s until we reach 56
/// * half / double of 34: split into tens and ones, halve (or double) each, put them back
///
/// The drawing (visuals.dart, BigMathView) follows [LessonStep.focus], [LessonStep.shown] and
/// [LessonStep.mark]; what they mean depends on the [LessonKind] (see each field).
library;

enum LessonKind { add, sub, mul, div, missing, half, double }

class LessonStep {
  /// What the owl says.
  final String say;

  /// What is written on the board under the drawing ('' writes nothing).
  final String line;

  /// What is lit up. Columns: 1 the ones, 2 the tens. Grid: 1 the first part, 2 both parts.
  final int focus;

  /// How much is drawn. Columns: answer digits written (1 the ones, 2 all). Grid: rows counted
  /// (when there is no split). Jumps: jumps made. Halves and doubles: 1 once the groups are drawn.
  final int shown;

  /// Columns: the carry (or the borrow) is drawn. Grid: the split line is drawn.
  final bool mark;

  /// The step that says the answer, held back when the child should find it themself.
  final bool answer;

  const LessonStep(this.say,
      {this.line = '', this.focus = 0, this.shown = 0, this.mark = false, this.answer = false});
}

class MathLesson {
  final LessonKind kind;

  /// The numbers as asked: `a + b`, `a − b`, `a × b`, `a ÷ b`, `b × ? = a`, half / double of `a`.
  final int a, b;
  final List<LessonStep> steps;
  const MathLesson._(this.kind, this.a, this.b, this.steps);

  int get result => switch (kind) {
        LessonKind.add => a + b,
        LessonKind.sub => a - b,
        LessonKind.mul => a * b,
        LessonKind.div || LessonKind.missing => a ~/ b,
        LessonKind.half => a ~/ 2,
        LessonKind.double => a * 2,
      };

  /// Grid lessons: the smaller number is the rows, the bigger one the dots in a row.
  int get rows => a < b ? a : b;
  int get cols => a < b ? b : a;

  /// Grid lessons: where the row is split into two easy parts (0 when it is not split).
  int get split => cols <= 5 || cols == 10 ? 0 : (cols > 10 ? 10 : 5);

  static const _intro = "Let's write them in columns: tens under tens, ones under ones.";

  // ------------------------------------------------------------------ add
  /// Two numbers below 100, added in columns.
  static MathLesson? add(int a, int b) {
    if (a < 10 || b < 10 || a > 99 || b > 99) return null;
    final ones = a % 10 + b % 10, carry = ones ~/ 10, tens = a ~/ 10 + b ~/ 10 + carry;
    final o = ones % 10;
    return MathLesson._(LessonKind.add, a, b, [
      const LessonStep(_intro),
      LessonStep('Always start with the ones: ${a % 10} plus ${b % 10} makes $ones.',
          line: '${a % 10} + ${b % 10} = $ones', focus: 1),
      carry == 1
          ? LessonStep('$ones is 1 ten and $o ones. Write the $o, and carry the 1 over to the tens.',
              line: 'Write $o, carry 1', focus: 1, shown: 1, mark: true)
          : LessonStep('Write the $o under the ones.', focus: 1, shown: 1),
      LessonStep(
          carry == 1
              ? 'Now the tens: ${a ~/ 10} plus ${b ~/ 10}, plus the 1 we carried, makes $tens.'
              : 'Now the tens: ${a ~/ 10} plus ${b ~/ 10} makes $tens.',
          line: '${a ~/ 10} + ${b ~/ 10}${carry == 1 ? ' + 1' : ''} = $tens',
          focus: 2,
          shown: 1,
          mark: carry == 1),
      LessonStep('Write the $tens under the tens.', focus: 2, shown: 2, mark: carry == 1),
      LessonStep('So $a plus $b makes ${a + b}.',
          line: '$a + $b = ${a + b}', shown: 2, mark: carry == 1, answer: true),
    ]);
  }

  // ------------------------------------------------------------------ subtract
  /// A two-digit number take away a smaller two-digit number, in columns.
  static MathLesson? sub(int a, int b) {
    if (a < 10 || b < 10 || a > 99 || b >= a) return null;
    final borrow = a % 10 < b % 10;
    final ones = a % 10 + (borrow ? 10 : 0), tens = a ~/ 10 - (borrow ? 1 : 0);
    final o = ones - b % 10, t = tens - b ~/ 10;
    return MathLesson._(LessonKind.sub, a, b, [
      const LessonStep(_intro),
      if (borrow) ...[
        LessonStep('Always start with the ones: ${a % 10} take away ${b % 10}? Oh no, ${a % 10} is too small!',
            focus: 1),
        LessonStep(
            'So we borrow 1 ten from the tens. The ${a % 10} becomes $ones, and the ${a ~/ 10} tens become $tens.',
            line: 'Borrow 1 ten: ${a % 10} → $ones',
            focus: 1,
            mark: true),
      ],
      LessonStep('${borrow ? '' : 'Always start with the ones: '}$ones take away ${b % 10} leaves $o. Write the $o.',
          line: '$ones − ${b % 10} = $o', focus: 1, shown: 1, mark: borrow),
      LessonStep(
          t == 0
              ? 'Now the tens: $tens take away ${b ~/ 10} leaves 0, so there are no tens left.'
              : 'Now the tens: $tens take away ${b ~/ 10} leaves $t. Write the $t.',
          line: '$tens − ${b ~/ 10} = $t',
          focus: 2,
          shown: 2,
          mark: borrow),
      LessonStep('So $a take away $b leaves ${a - b}.',
          line: '$a − $b = ${a - b}', shown: 2, mark: borrow, answer: true),
    ]);
  }

  // ------------------------------------------------------------------ multiply
  /// Up to 12 × 12, drawn as a grid of dots.
  static MathLesson? mul(int a, int b) {
    if (a < 2 || b < 2 || a > 12 || b > 12) return null;
    final s = a < b ? a : b, l = a < b ? b : a;
    final p = l <= 5 || l == 10 ? 0 : (l > 10 ? 10 : 5), q = l - p;
    final steps = <LessonStep>[LessonStep('$a times $b means $s rows of $l dots.')];
    if (l <= 5) {
      steps.add(LessonStep("Let's count in ${l}s, one row at a time."));
      for (var i = 1; i <= s; i++) {
        steps.add(LessonStep('${l * i}', shown: i));
      }
    } else if (l == 10) {
      steps.add(LessonStep('Times ten is easy! $s tens make ${s * 10}. Just put a zero after the $s.',
          line: '$s × 10 = ${s * 10}', focus: 2));
    } else {
      steps.addAll([
        LessonStep('That is a lot to count! So we split the $l into two easy parts: $p and $q.',
            line: '$l = $p + $q', mark: true),
        LessonStep('$s times $p makes ${s * p}.', line: '$s × $p = ${s * p}', focus: 1, mark: true),
        LessonStep('$s times $q makes ${s * q}.', line: '$s × $q = ${s * q}', focus: 2, mark: true),
        LessonStep('Now add the two parts: ${s * p} plus ${s * q} makes ${s * l}.',
            line: '${s * p} + ${s * q} = ${s * l}', focus: 2, mark: true),
      ]);
    }
    steps.add(LessonStep('So $a times $b makes ${a * b}.',
        line: '$a × $b = ${a * b}', focus: 2, shown: s, mark: p > 0, answer: true));
    return MathLesson._(LessonKind.mul, a, b, steps);
  }

  // ------------------------------------------------------------------ divide / missing number
  /// `a ÷ b` (or `b × ? = a` when [missing]) by counting in b's until we reach a.
  static MathLesson? div(int a, int b, {bool missing = false}) {
    if (b < 2 || a % b != 0 || a ~/ b < 1 || a ~/ b > 12) return null;
    final k = a ~/ b;
    return MathLesson._(missing ? LessonKind.missing : LessonKind.div, a, b, [
      LessonStep(missing
          ? '$b times what makes $a? We need to find how many ${b}s make $a.'
          : '$a divided by $b asks: how many ${b}s make $a?'),
      LessonStep("Let's count in ${b}s until we reach $a. Count the jumps!"),
      for (var i = 1; i <= k; i++) LessonStep('${b * i}', shown: i),
      LessonStep('We reached $a in $k jump${k == 1 ? '' : 's'} of $b.',
          line: '$k × $b = $a', shown: k),
      LessonStep(missing ? 'So $b times $k makes $a. The missing number is $k.' : 'So $a divided by $b is $k.',
          line: missing ? '$b × $k = $a' : '$a ÷ $b = $k', shown: k, answer: true),
    ]);
  }

  // ------------------------------------------------------------------ half / double
  /// Half (or double) of a number below 100: split it into tens and ones, then put them back.
  static MathLesson? halfOrDouble(int n, {required bool half}) {
    if (n < 2 || n > 99 || (half && n.isOdd)) return null;
    final t = n - n % 10, o = n % 10;
    final word = half ? 'Half' : 'Double';
    int f(int x) => half ? x ~/ 2 : x * 2;
    final steps = <LessonStep>[
      LessonStep(half
          ? 'Half means sharing $n into two equal groups.'
          : 'Double means two times: two groups of $n.'),
    ];
    // tens and ones that halve cleanly are split; 30 halves to 15, which is fine to say
    final splits = t > 0 && o > 0 && (!half || o.isEven);
    if (splits) {
      steps.addAll([
        LessonStep('Split $n into tens and ones: $t and $o.', line: '$n = $t + $o'),
        LessonStep('$word of $t is ${f(t)}.', line: '${word.toLowerCase()} of $t = ${f(t)}'),
        LessonStep('$word of $o is ${f(o)}.', line: '${word.toLowerCase()} of $o = ${f(o)}'),
        LessonStep('Put them back together: ${f(t)} plus ${f(o)} makes ${f(n)}.',
            line: '${f(t)} + ${f(o)} = ${f(n)}', shown: 1),
      ]);
    } else {
      steps.add(LessonStep(
          half ? 'Check: ${f(n)} plus ${f(n)} makes $n.' : '$n plus $n makes ${f(n)}.',
          line: half ? '${f(n)} + ${f(n)} = $n' : '$n + $n = ${f(n)}',
          shown: 1));
    }
    steps.add(LessonStep('So ${word.toLowerCase()} of $n is ${f(n)}.',
        line: '${word.toLowerCase()} of $n = ${f(n)}', shown: 1, answer: true));
    return MathLesson._(half ? LessonKind.half : LessonKind.double, n, 0, steps);
  }
}
