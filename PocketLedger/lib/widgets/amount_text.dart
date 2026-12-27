import 'package:material_ui/material_ui.dart';

import '../core/utils/currency_formatter.dart';

/// Displays formatted currency with tabular figures for crisp visual alignment.
class AmountText extends StatelessWidget {
  const AmountText(
    this.amount, {
    super.key,
    required this.currencyCode,
    this.style,
    this.showSign = false,
    this.compact = false,
    this.maxLines = 1,
  });

  final double amount;
  final String currencyCode;
  final TextStyle? style;
  final bool showSign;
  final bool compact;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final text = CurrencyFormatter.format(
      amount,
      currencyCode: currencyCode,
      showSign: showSign,
      compact: compact,
    );
    final effectiveStyle = (style ?? const TextStyle()).copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Text(
      text,
      style: effectiveStyle,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
    );
  }
}
