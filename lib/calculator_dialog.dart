import 'package:flutter/material.dart';

Future<void> showCalculatorDialog(BuildContext context, String lang) async {
  await showDialog<void>(
    context: context,
    builder: (_) => _CalculatorDialog(lang: lang),
  );
}

class _CalculatorDialog extends StatefulWidget {
  final String lang;
  const _CalculatorDialog({required this.lang});

  @override
  State<_CalculatorDialog> createState() => _CalculatorDialogState();
}

class _CalculatorDialogState extends State<_CalculatorDialog> {
  String expression = '';
  String result = '0';
  bool fresh = true;

  bool get ar => widget.lang == 'ar';

  void press(String key) {
    setState(() {
      if (key == 'C') {
        expression = '';
        result = '0';
        fresh = true;
      } else if (key == '⌫') {
        if (expression.isNotEmpty) expression = expression.substring(0, expression.length - 1);
        fresh = false;
      } else if (key == '=') {
        _calculate();
      } else {
        if (fresh && '0123456789.'.contains(key)) expression = '';
        if ('+-×÷'.contains(key) && expression.isEmpty && key != '-') return;
        if (key == '.') {
          final part = expression.split(RegExp(r'[+\-×÷]')).last;
          if (part.contains('.')) return;
        }
        expression += key;
        fresh = false;
      }
    });
  }

  void _calculate() {
    try {
      final tokens = RegExp(r'\d+(?:\.\d+)?|[+\-×÷]').allMatches(expression).map((m) => m.group(0)!).toList();
      if (tokens.isEmpty || tokens.join() != expression) throw const FormatException();
      final values = <double>[];
      final ops = <String>[];
      for (final token in tokens) {
        if (double.tryParse(token) != null) {
          values.add(double.parse(token));
        } else {
          while (ops.isNotEmpty && _precedence(ops.last) >= _precedence(token)) {
            _apply(values, ops.removeLast());
          }
          ops.add(token);
        }
      }
