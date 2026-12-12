import 'package:flutter/material.dart';
import 'calculator_evaluator.dart';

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
        if (expression.isNotEmpty) {
          expression = expression.substring(0, expression.length - 1);
        }
        fresh = false;
      } else if (key == '=') {
        _calculate();
      } else {
        if (fresh && '0123456789.'.contains(key)) expression = '';
        if ('+×÷'.contains(key) && expression.isEmpty) return;
        if (key == '.') {
          final part = expression.split(RegExp(r'[+\-×÷()]')).last;
          if (part.contains('.')) return;
        }
        expression += key;
        fresh = false;
      }
    });
  }

  void _calculate() {
    try {
      final value = CalculatorEvaluator.evaluate(expression);
      result = CalculatorEvaluator.format(value);
      expression = result;
      fresh = true;
    } catch (_) {
      result = ar ? 'عملية غير صحيحة' : 'Invalid expression';
      fresh = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    const keys = ['C', '⌫', '÷', '×', '7', '8', '9', '-', '4', '5', '6', '+', '1', '2', '3', '=', '0', '.', ''];
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(children: [
              Expanded(child: Text(ar ? 'آلة حاسبة' : 'Calculator', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900))),
              IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
            ]),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(color: const Color(0xFFF2F6FA), borderRadius: BorderRadius.circular(16)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                SingleChildScrollView(scrollDirection: Axis.horizontal, reverse: true, child: Text(expression.isEmpty ? '0' : expression, style: const TextStyle(fontSize: 22, color: Color(0xFF718096)))),
                const SizedBox(height: 8),
                Text(result, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: Color(0xFF10243D))),
              ]),
            ),
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1.25,
              children: keys.map((key) {
                if (key.isEmpty) return const SizedBox.shrink();
                final special = key == 'C' || key == '⌫' || '+-×÷='.contains(key);
                return FilledButton(
                  onPressed: () => press(key),
                  style: FilledButton.styleFrom(
                    backgroundColor: key == '=' ? const Color(0xFF10243D) : special ? const Color(0xFFE6F7F5) : Colors.white,
                    foregroundColor: key == '=' ? Colors.white : special ? const Color(0xFF109F93) : const Color(0xFF172B43),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13), side: const BorderSide(color: Color(0xFFE6EDF3))),
                  ),
                  child: Text(key, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
