import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/calculator_provider.dart';
import '../utils/theme.dart';
import '../utils/ad_manager.dart';
import '../widgets/ad_widgets.dart';

class BaseCalcPage extends StatelessWidget {
  final String title;
  final String description;
  final List<Widget> fields;
  final String result;
  final String? resultSuffix;
  final String? subResult;
  final VoidCallback onCalculate;
  final VoidCallback onReset;

  const BaseCalcPage({
    super.key,
    required this.title,
    required this.description,
    required this.fields,
    required this.result,
    this.resultSuffix,
    this.subResult,
    required this.onCalculate,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;
    final provider = Provider.of<CalculatorProvider>(context);

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: Column(
          children: [
            // --- TOP: RESULT AREA ---
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(
                vertical: isTablet ? 60 : 40,
                horizontal: 20,
              ),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.05),
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(32),
                ),
              ),
              child: Column(
                children: [
                  Text(
                    'Result',
                    style: TextStyle(
                      fontSize: isTablet ? 20 : 16,
                      color: Colors.grey,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '$result${resultSuffix ?? ''}',
                      style: TextStyle(
                        fontSize: isTablet ? 80 : 54,
                        fontWeight: FontWeight.bold,
                        color: provider.isDarkMode
                            ? Colors.white
                            : AppTheme.primaryColor,
                      ),
                    ),
                  ),
                  if (subResult != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      subResult!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: isTablet ? 20 : 16,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: result));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Result copied!')),
                      );
                    },
                    icon: const Icon(Icons.copy, size: 20),
                    label: const Text('Copy'),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(120, 44),
                      backgroundColor: AppTheme.primaryColor.withValues(
                        alpha: 0.1,
                      ),
                      foregroundColor: AppTheme.primaryColor,
                      elevation: 0,
                    ),
                  ),
                ],
              ),
            ),

            // --- BOTTOM: SCROLLABLE INPUTS ---
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: isTablet ? size.width * 0.15 : 24,
                  vertical: 24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      description,
                      style: TextStyle(
                        fontSize: isTablet ? 18 : 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 24),
                    ...fields,
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: onCalculate,
                            child: const Text('Calculate'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        IconButton(
                          onPressed: onReset,
                          icon: const Icon(Icons.refresh),
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.grey.withValues(alpha: 0.1),
                            padding: const EdgeInsets.all(16),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 40), // Space before ads
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const SafeArea(child: BannerAdWidget()),
    );
  }
}

// Helper Widget for Input
class CalcInput extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String? prefixText;
  final String? hintText;
  final bool decimal;

  const CalcInput({
    super.key,
    required this.label,
    required this.controller,
    this.prefixText,
    this.hintText,
    this.decimal = true,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.numberWithOptions(
          decimal: decimal,
          signed: decimal,
        ),
        textInputAction: TextInputAction.next,
        inputFormatters: [
          FilteringTextInputFormatter.allow(
            decimal ? RegExp(r'[0-9.,\- ]') : RegExp(r'[0-9]'),
          ),
        ],
        style: const TextStyle(fontSize: 18),
        decoration: InputDecoration(
          labelText: label,
          hintText: hintText,
          prefixText: prefixText,
          floatingLabelBehavior: FloatingLabelBehavior.always,
        ),
      ),
    );
  }
}

// --- SHARED PAGE LOGIC ---

/// Owns the text controllers of a calculator page, disposes them, and
/// turns invalid input into a friendly message instead of a silent 0.
mixin _CalcPageState<T extends StatefulWidget> on State<T> {
  final List<TextEditingController> _controllers = [];

  TextEditingController newController() {
    final c = TextEditingController();
    _controllers.add(c);
    return c;
  }

  CalculatorProvider get provider =>
      Provider.of<CalculatorProvider>(context, listen: false);

  /// Reads a field; shows [error] and returns null if it is empty/invalid.
  double? readField(TextEditingController c, String fieldName) {
    final value = CalculatorProvider.parseNumber(c.text);
    if (value == null) {
      showError('Please enter a valid number for "$fieldName".');
    }
    return value;
  }

  void showError(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Applies a result, hides the keyboard and counts it for ads.
  void finishCalculation(VoidCallback update) {
    FocusScope.of(context).unfocus();
    setState(update);
    AdManager.showInterstitialIfNeeded(provider);
  }

  void clearFields() {
    for (final c in _controllers) {
      c.clear();
    }
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }
}

String _fmt(double v) => v.toStringAsFixed(2);

// --- SPECIFIC PAGES ---

class PercentagePage extends StatefulWidget {
  const PercentagePage({super.key});
  @override
  State<PercentagePage> createState() => _PercentagePageState();
}

class _PercentagePageState extends State<PercentagePage>
    with _CalcPageState<PercentagePage> {
  late final _c1 = newController();
  late final _c2 = newController();
  String _res = '0.00';

  @override
  Widget build(BuildContext context) {
    return BaseCalcPage(
      title: 'Check Percentage',
      description:
          'Enter the percentage and the total number to find the value.',
      fields: [
        CalcInput(label: 'What is (%)', controller: _c1),
        CalcInput(label: 'Of (Total Value)', controller: _c2),
      ],
      result: _res,
      onCalculate: () {
        final p = readField(_c1, 'What is (%)');
        if (p == null) return;
        final v = readField(_c2, 'Of (Total Value)');
        if (v == null) return;
        finishCalculation(() => _res = _fmt(provider.calcPercentageOf(v, p)));
      },
      onReset: () => setState(() {
        clearFields();
        _res = '0.00';
      }),
    );
  }
}

class ChangePage extends StatefulWidget {
  const ChangePage({super.key});
  @override
  State<ChangePage> createState() => _ChangePageState();
}

class _ChangePageState extends State<ChangePage>
    with _CalcPageState<ChangePage> {
  late final _c1 = newController();
  late final _c2 = newController();
  String _res = '0.00';
  String? _detail;

  @override
  Widget build(BuildContext context) {
    return BaseCalcPage(
      title: 'Profit & Loss',
      description:
          'Find how much a price has increased or decreased in percentage.',
      fields: [
        CalcInput(label: 'Old / Original Price', controller: _c1),
        CalcInput(label: 'New / Current Price', controller: _c2),
      ],
      result: _res,
      resultSuffix: '%',
      subResult: _detail,
      onCalculate: () {
        final o = readField(_c1, 'Old / Original Price');
        if (o == null) return;
        final n = readField(_c2, 'New / Current Price');
        if (n == null) return;
        if (o == 0) {
          showError('The original price can\'t be 0.');
          return;
        }
        final diff = n - o;
        finishCalculation(() {
          _res = _fmt(provider.calcChangePercentage(o, n));
          _detail = diff > 0
              ? 'Profit of ${_fmt(diff)}'
              : diff < 0
              ? 'Loss of ${_fmt(-diff)}'
              : 'No change';
        });
      },
      onReset: () => setState(() {
        clearFields();
        _res = '0.00';
        _detail = null;
      }),
    );
  }
}

class DiscountPage extends StatefulWidget {
  const DiscountPage({super.key});
  @override
  State<DiscountPage> createState() => _DiscountPageState();
}

class _DiscountPageState extends State<DiscountPage>
    with _CalcPageState<DiscountPage> {
  late final _c1 = newController();
  late final _c2 = newController();
  String _res = '0.00';
  String _savings = '0.00';

  @override
  Widget build(BuildContext context) {
    return BaseCalcPage(
      title: 'Sale & Discount',
      description: 'Calculate the final price after a discount.',
      fields: [
        CalcInput(label: 'Original Price', controller: _c1),
        CalcInput(label: 'Discount (%)', controller: _c2),
      ],
      result: _res,
      subResult: 'You save: $_savings',
      onCalculate: () {
        final p = readField(_c1, 'Original Price');
        if (p == null) return;
        final d = readField(_c2, 'Discount (%)');
        if (d == null) return;
        if (d < 0 || d > 100) {
          showError('Discount must be between 0 and 100%.');
          return;
        }
        finishCalculation(() {
          _res = _fmt(provider.calcDiscount(p, d));
          _savings = _fmt(provider.calcSavings(p, d));
        });
      },
      onReset: () => setState(() {
        clearFields();
        _res = '0.00';
        _savings = '0.00';
      }),
    );
  }
}

class ReversePage extends StatefulWidget {
  const ReversePage({super.key});
  @override
  State<ReversePage> createState() => _ReversePageState();
}

class _ReversePageState extends State<ReversePage>
    with _CalcPageState<ReversePage> {
  late final _c1 = newController();
  late final _c2 = newController();
  String _res = '0.00';
  bool _wasIncrease = true;

  @override
  Widget build(BuildContext context) {
    return BaseCalcPage(
      title: 'Original Price',
      description:
          'Find the price before a tax or margin was added or removed.',
      fields: [
        CalcInput(label: 'Final Price', controller: _c1),
        CalcInput(label: 'Percentage (%)', controller: _c2),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(
            _wasIncrease
                ? 'Percentage was added (e.g. tax)'
                : 'Percentage was taken off (e.g. discount)',
          ),
          value: _wasIncrease,
          onChanged: (val) => setState(() => _wasIncrease = val),
          activeTrackColor: AppTheme.primaryColor,
        ),
      ],
      result: _res,
      onCalculate: () {
        final v = readField(_c1, 'Final Price');
        if (v == null) return;
        final p = readField(_c2, 'Percentage (%)');
        if (p == null) return;
        if (!_wasIncrease && p >= 100) {
          showError('A discount must be less than 100%.');
          return;
        }
        if (_wasIncrease && p <= -100) {
          showError('Percentage must be greater than -100%.');
          return;
        }
        finishCalculation(
          () => _res = _fmt(provider.calcOriginalPrice(v, p, _wasIncrease)),
        );
      },
      onReset: () => setState(() {
        clearFields();
        _res = '0.00';
      }),
    );
  }
}

class TipPage extends StatefulWidget {
  const TipPage({super.key});
  @override
  State<TipPage> createState() => _TipPageState();
}

class _TipPageState extends State<TipPage> with _CalcPageState<TipPage> {
  late final _c1 = newController();
  late final _c2 = newController();
  late final _c3 = newController();
  String _res = '0.00';
  String _total = '0.00';
  String _tip = '0.00';

  @override
  Widget build(BuildContext context) {
    return BaseCalcPage(
      title: 'Bill & Tip',
      description: 'Split the bill and add tips easily.',
      fields: [
        CalcInput(label: 'Bill Total', controller: _c1),
        CalcInput(label: 'Tip (%)', controller: _c2),
        CalcInput(
          label: 'Number of People',
          controller: _c3,
          hintText: '1',
          decimal: false,
        ),
      ],
      result: _res,
      resultSuffix: ' / person',
      subResult: 'Tip: $_tip  •  Total: $_total',
      onCalculate: () {
        final t = readField(_c1, 'Bill Total');
        if (t == null) return;
        final tp = readField(_c2, 'Tip (%)');
        if (tp == null) return;
        if (tp < 0) {
          showError('Tip can\'t be negative.');
          return;
        }
        final people = _c3.text.trim().isEmpty
            ? 1.0
            : CalculatorProvider.parseNumber(_c3.text);
        if (people == null || people < 1 || people != people.roundToDouble()) {
          showError('Number of people must be a whole number, 1 or more.');
          return;
        }
        finishCalculation(() {
          _res = _fmt(provider.calcPerPerson(t, tp, people.toInt()));
          _tip = _fmt(provider.calcTipAmount(t, tp));
          _total = _fmt(provider.calcTotalWithTip(t, tp));
        });
      },
      onReset: () => setState(() {
        clearFields();
        _res = '0.00';
        _tip = '0.00';
        _total = '0.00';
      }),
    );
  }
}
