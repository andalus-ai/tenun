import 'package:material_ui/material_ui.dart';
import 'package:tenun_core/core/tooltip.dart';

/// Shared visual presentation for tooltips emitted by Cartesian chart families.
class CartesianTooltipCard extends StatelessWidget {
  final ChartTooltip? config;
  final String title;
  final List<CartesianTooltipItem> items;
  final double? width;

  const CartesianTooltipCard({
    super.key,
    required this.title,
    required this.items,
    this.config,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    final tooltip = config;
    final textStyle = tooltip?.textStyle;
    final foreground = _color(
      textStyle?.color ?? tooltip?.textColor,
      Colors.black,
    );
    final background = _color(
      tooltip?.backgroundColor ?? textStyle?.backgroundColor,
      Colors.white,
    );
    final borderColor = tooltip?.borderColor == null
        ? Colors.transparent
        : _color(tooltip!.borderColor, Colors.transparent);

    return Material(
      color: Colors.transparent,
      child: Container(
        width: width,
        padding: EdgeInsets.all(tooltip?.padding ?? textStyle?.padding ?? 10),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(tooltip?.borderRadius ?? 8),
          border: Border.all(
            color: borderColor,
            width: tooltip?.borderWidth ?? 0,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 8,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (title.isNotEmpty)
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: foreground,
                  fontSize: textStyle?.fontSize ?? tooltip?.fontSize ?? 12,
                  fontWeight: textStyle?.fontWeight ?? FontWeight.w600,
                ),
              ),
            for (final item in items)
              Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: item.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Flexible(
                      child: Text(
                        '${item.name}: ${item.value}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: foreground,
                          fontSize:
                              textStyle?.fontSize ?? tooltip?.fontSize ?? 12,
                          fontWeight: textStyle?.fontWeight,
                          fontFamily: textStyle?.fontFamily,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  static Color _color(String? value, Color fallback) {
    if (value == null || value.isEmpty) return fallback;
    final normalized = value.replaceFirst('#', '').replaceFirst('0x', '');
    final parsed = int.tryParse(normalized, radix: 16);
    if (parsed == null) return fallback;
    return Color(normalized.length == 6 ? 0xFF000000 | parsed : parsed);
  }
}

@immutable
class CartesianTooltipItem {
  final String name;
  final String value;
  final Color color;

  const CartesianTooltipItem({
    required this.name,
    required this.value,
    required this.color,
  });
}
