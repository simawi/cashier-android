class CalculatorEvaluator {
  static double evaluate(String expression) {
    final tokenPattern = RegExp(r'\d+(?:\.\d*)?|\.\d+|[+\-×÷()]');
    final tokens = tokenPattern.allMatches(expression).map((m) => m.group(0)!).toList();
    if (tokens.isEmpty || tokens.join() != expression) {
      throw const FormatException('Invalid expression');
    }
    final parser = _Parser(tokens);
    final value = parser.parseExpression();
    if (!parser.isAtEnd || !value.isFinite) {
      throw const FormatException('Invalid expression');
    }
    return value;
  }

  static String format(double value) {
    if (!value.isFinite) throw const FormatException('Invalid result');
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value.toStringAsFixed(8)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }
}

class _Parser {
  _Parser(this.tokens);
  final List<String> tokens;
  int index = 0;

  bool get isAtEnd => index >= tokens.length;
  String? get current => isAtEnd ? null : tokens[index];

  double parseExpression() {
    var value = parseTerm();
    while (current == '+' || current == '-') {
      final op = tokens[index++];
      final right = parseTerm();
      value = op == '+' ? value + right : value - right;
    }
    return value;
  }

  double parseTerm() {
    var value = parseUnary();
    while (current == '×' || current == '÷') {
      final op = tokens[index++];
      final right = parseUnary();
      if (op == '÷' && right == 0) {
        throw const FormatException('Division by zero');
      }
      value = op == '×' ? value * right : value / right;
    }
    return value;
  }

  double parseUnary() {
    if (current == '+') {
      index++;
      return parseUnary();
    }
    if (current == '-') {
      index++;
      return -parseUnary();
    }
    return parsePrimary();
  }

  double parsePrimary() {
    final token = current;
    if (token == '(') {
      index++;
      final value = parseExpression();
      if (current != ')') throw const FormatException('Missing closing parenthesis');
      index++;
      return value;
    }
    if (token == null || token == ')' || token == '×' || token == '÷') {
      throw const FormatException('Expected a number');
    }
    index++;
    final value = double.tryParse(token);
    if (value == null) throw const FormatException('Invalid number');
    return value;
  }
}
