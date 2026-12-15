import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show ValueListenable;

import 'package:tenun_core/core/chart_animation_system.dart';
import 'package:tenun_core/core/chart_animation_policy.dart';
import 'package:tenun_core/core/chart_controller.dart';
import 'package:tenun_core/core/chart_data_value_reader.dart';
import 'package:tenun_core/core/chart_data_signature.dart';
import 'package:tenun_core/core/tooltip.dart';
import 'package:tenun_core/core/utils/helper.dart';
import '../common/cartesian_grid_painter.dart';
import '../common/cartesian_interaction_surface.dart';
import '../common/cartesian_hit_test_index.dart';
import '../common/cartesian_tooltip_card.dart';
import '../common/cartesian_tooltip_overlay.dart';
import 'bar_config.dart';

/// Bar chart widget that renders based on configuration using CustomPainter
class BarChartWidget extends StatefulWidget {
  final BarChartConfig config;
  final ChartAnimationPreset animationPreset;
  /// Optional host-provided visibility signal for pausing offscreen animation.
  /// Static/reduced-motion charts do not subscribe to this listenable.
  final ValueListenable<bool>? visibilityListenable;

  const BarChartWidget({
    super.key,
    required this.config,
    this.animationPreset = ChartAnimationPreset.none,
    this.visibilityListenable,
  });

  @override
  State<BarChartWidget> createState() => _BarChartWidgetState();
}

class _BarChartWidgetState extends State<BarChartWidget>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  ChartAnimationController? _anim;
  ChartAnimationPreset _effectiveAnimationPreset = ChartAnimationPreset.none;
  bool _tickerModeEnabled = true;
  bool _visibilityEnabled = true;
  ValueListenable<bool>? _subscribedVisibility;

  Animation<double> get _animation =>
      _anim?.animation ?? const AlwaysStoppedAnimation<double>(1.0);
  late String _configSignature;
  final GlobalKey _chartKey = GlobalKey();
  ScrollPosition? _scrollPosition;
  Offset? _tooltipChartAnchor;
  Offset? _overlayAnchor;
  OverlayEntry? _overlayEntry;
  BarChartPainter? _activePainter;

  bool get animationPresetIsEnabled =>
      widget.animationPreset.type != ChartAnimationType.none &&
      widget.animationPreset.duration > Duration.zero;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _configSignature = ChartDataSignature.fromConfig(widget.config).hash;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimationPolicy();
    _syncTickerMode();
    _syncVisibilitySubscription();
    final nextPosition = Scrollable.maybeOf(context)?.position;
    if (nextPosition == _scrollPosition) return;
    _scrollPosition?.removeListener(_refreshTooltipPosition);
    _scrollPosition = nextPosition;
    _scrollPosition?.addListener(_refreshTooltipPosition);
  }

  void _syncAnimationPolicy() {
    final effective = ChartAnimationPolicy.resolveForContext(
      context,
      requested: widget.animationPreset,
    );
    final unchanged =
        effective.type == _effectiveAnimationPreset.type &&
        effective.duration == _effectiveAnimationPreset.duration &&
        identical(effective.curve, _effectiveAnimationPreset.curve);
    if (unchanged) return;

    _anim?.dispose();
    _anim = null;
    _syncVisibilitySubscription();
    _effectiveAnimationPreset = effective;
    if (effective.type != ChartAnimationType.none &&
        effective.duration > Duration.zero) {
      _anim = ChartAnimationController(vsync: this, preset: effective);
      _anim!.forward();
      _syncVisibilitySubscription();
      _syncAnimationLifecycle();
    }
  }

  void _syncVisibilitySubscription() {
    final next = _anim == null ? null : widget.visibilityListenable;
    if (identical(next, _subscribedVisibility)) {
      _visibilityEnabled = next?.value ?? true;
      _syncAnimationLifecycle();
      return;
    }
    _subscribedVisibility?.removeListener(_handleVisibilityChanged);
    _subscribedVisibility = next;
    _visibilityEnabled = next?.value ?? true;
    next?.addListener(_handleVisibilityChanged);
    _syncAnimationLifecycle();
  }

  void _handleVisibilityChanged() {
    _visibilityEnabled = _subscribedVisibility?.value ?? true;
    _syncAnimationLifecycle();
  }

  void _syncAnimationLifecycle() {
    if (_tickerModeEnabled && _visibilityEnabled) {
      _anim?.resume();
    } else {
      _anim?.pause();
    }
  }

  void _syncTickerMode() {
    _tickerModeEnabled = TickerMode.of(context);
    _syncAnimationLifecycle();
  }

  @override
  void didChangeMetrics() {
    _refreshTooltipPosition();
  }

  @override
  void didUpdateWidget(covariant BarChartWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.visibilityListenable != widget.visibilityListenable) {
      _syncVisibilitySubscription();
    }
    final nextSignature = ChartDataSignature.fromConfig(widget.config).hash;
    final configChanged = nextSignature != _configSignature;
    _configSignature = nextSignature;
    if (oldWidget.animationPreset != widget.animationPreset) {
      _syncAnimationPolicy();
    } else if (configChanged) {
      _anim?.replay();
      _syncAnimationLifecycle();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scrollPosition?.removeListener(_refreshTooltipPosition);
    _subscribedVisibility?.removeListener(_handleVisibilityChanged);
    _subscribedVisibility = null;
    _anim?.dispose();
    _hideTooltip();
    super.dispose();
  }

  void _showTooltip(Offset chartLocalAnchor, Map<String, dynamic> data) {
    _hideTooltip();
    _tooltipChartAnchor = chartLocalAnchor;
    if (!_refreshTooltipPosition()) return;
    final overlay = Overlay.of(context);

    _overlayEntry = OverlayEntry(
      builder: (context) => Positioned.fill(
        child: CartesianTooltipOverlay(
          anchor: _overlayAnchor ?? Offset.zero,
          child: CartesianTooltipCard(
            config: widget.config.tooltip,
            title: data['label']?.toString() ?? '',
            width: 150,
            items: List<CartesianTooltipItem>.generate(
              data['values']?.length ?? 0,
              (index) => CartesianTooltipItem(
                name: data['seriesNames']?[index]?.toString() ?? '',
                value: data['values']?[index]?.toString() ?? '',
                color: data['colors']?[index] as Color? ?? Colors.grey,
              ),
            ),
          ),
        ),
      ),
    );
    overlay.insert(_overlayEntry!);
  }

  bool _refreshTooltipPosition() {
    final chartObject = _chartKey.currentContext?.findRenderObject();
    final overlay = Overlay.maybeOf(context);
    final overlayObject = overlay?.context.findRenderObject();
    final chartAnchor = _tooltipChartAnchor;
    if (chartAnchor == null ||
        chartObject is! RenderBox ||
        overlayObject is! RenderBox ||
        !chartObject.hasSize ||
        !overlayObject.hasSize) {
      return false;
    }
    _overlayAnchor = overlayObject.globalToLocal(
      chartObject.localToGlobal(chartAnchor),
    );
    _overlayEntry?.markNeedsBuild();
    return true;
  }

  void _hideTooltip() {
    _tooltipChartAnchor = null;
    _overlayAnchor = null;
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  @override
  Widget build(BuildContext context) {
    final maxY = widget.config.maxY ?? widget.config.getMaxSeriesValue();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.config.title != null) _buildTitle(context),
        Expanded(
          child: CartesianInteractionSurface(
            key: _chartKey,
            semanticsLabel: 'Bar chart',
              onHover: widget.config.tooltip?.show == true &&
                      widget.config.tooltip?.trigger != TooltipTrigger.none
                  ? (position) => _activePainter?.hitTest(position)
                  : null,
              onTap: widget.config.tooltip?.show == true &&
                      widget.config.tooltip?.trigger != TooltipTrigger.none
                  ? (position) => _activePainter?.hitTest(position)
                  : null,
              onExit: _hideTooltip,
              onDismiss: _hideTooltip,
              keyboardItemCount: () =>
                  widget.config.tooltip?.show == true &&
                          widget.config.tooltip?.trigger != TooltipTrigger.none
                      ? (_activePainter?.keyboardSelectionCount ?? 0)
                      : 0,
              onKeyboardSelect: (index) =>
                  _activePainter?.hitTestKeyboardSelection(index),
              child: _buildChart(context, maxY),
            ),
          ),
        ),
        if (widget.config.legend != null && widget.config.legend!.show)
          Padding(padding: const EdgeInsets.all(8.0), child: _createLegend()),
      ],
    );
  }

  Widget _buildTitle(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.config.title!.text!,
            style: TextStyle(
              fontSize: widget.config.title!.fontSize ?? 16,
              fontWeight: FontWeight.bold,
              color:
                  widget.config.title!.color ??
                  Theme.of(context).textTheme.titleLarge?.color,
            ),
          ),
          if (widget.config.title!.subtext != null &&
              widget.config.title!.subtext!.isNotEmpty)
            Text(
              widget.config.title!.subtext!,
              style: TextStyle(
                fontSize: 12,
                color: safeStringToColor(
                  widget.config.title!.subtextStyle.color,
                  Theme.of(context).textTheme.bodySmall?.color ??
                      Colors.black54,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildChart(BuildContext context, double maxY) {
    final firstSeriesLength = widget.config.series.isNotEmpty
        ? (widget.config.series.first.data?.length ?? 0)
        : 0;
    final visibleRange = (widget.config.controller?.zoom ?? ZoomRange.full)
        .visibleIndexRange(firstSeriesLength);

    return CustomPaint(
      size: Size.infinite,
      painter: _activePainter = BarChartPainter(
        config: widget.config,
        maxY: maxY,
        startIndex: visibleRange.start,
        endIndex: visibleRange.end,
        progress: _animation.value,
        repaintAnimation: _anim?.animation,
        configSignature: _configSignature,
        onHover: widget.config.tooltip?.show == true &&
                widget.config.tooltip?.trigger != TooltipTrigger.none
            ? (position, data) {
                if (data != null) {
                  _showTooltip(position, data);
                } else {
                  _hideTooltip();
                }
              }
            : null,
      ),
    );
  }

  Widget _createLegend() {
    return Wrap(
      spacing: 16,
      runSpacing: 8,
      children: widget.config.series.map((series) {
        final color =
            series.color ??
            getDefaultSeriesColor(widget.config.series.indexOf(series));
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.rectangle,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 4),
            Text(
              series.name ?? '',
              style: TextStyle(
                color: safeStringToColor(
                  widget.config.legend?.textColor ?? '#000000',
                  Colors.black,
                ),
                fontSize: widget.config.legend?.fontSize ?? 12,
              ),
            ),
          ],
        );
      }).toList(),
    );
  }
}

class BarChartPainter extends CustomPainter {
  final BarChartConfig config;
  final double maxY;
  final int startIndex;
  final int endIndex;
  final double progress;
  final Animation<double>? repaintAnimation;
  double get _currentProgress => repaintAnimation?.value ?? progress;
  final Function(Offset, Map<String, dynamic>?)? onHover;
  final String _configSignature;

  BarChartPainter({
    required this.config,
    required this.maxY,
    required this.startIndex,
    required this.endIndex,
    required this.progress,
    this.repaintAnimation,
    this.onHover,
    String? configSignature,
  }) : _configSignature =
           configSignature ?? ChartDataSignature.fromConfig(config).hash,
       super(repaint: repaintAnimation);

  @override
  void paint(Canvas canvas, Size size) {
    _barHitTests.clear();
    if (config.isHorizontal) {
      _paintHorizontal(canvas, size);
    } else {
      _paintVertical(canvas, size);
    }
  }

  void _paintVertical(Canvas canvas, Size size) {
    final double chartWidth = size.width - 60;
    final double chartHeight = size.height - 40;

    if (config.series.isEmpty || config.series.first.data == null) return;

    final firstSeriesData = config.series.first.data as List<dynamic>;
    if (firstSeriesData.isEmpty) return;

    final visibleCount = (endIndex - startIndex + 1).clamp(
      1,
      firstSeriesData.length,
    );
    final groupWidth = chartWidth / visibleCount;
    final barsSpace = 4.0;
    final availableBarWidth =
        (groupWidth - barsSpace * (config.series.length - 1)) /
        config.series.length;

    // Draw grid lines
    _drawGrid(canvas, size, startIndex, endIndex);

    // Draw axes
    _drawAxes(canvas, size);

    // Draw bars for each series
    for (int i = startIndex; i <= endIndex; i++) {
      final xPosition = 50 + (i - startIndex) * groupWidth + barsSpace / 2;

      for (
        int seriesIndex = 0;
        seriesIndex < config.series.length;
        seriesIndex++
      ) {
        final series = config.series[seriesIndex];
        final seriesData = series.data as List<dynamic>;

        if (i < seriesData.length) {
          final value = _extractValue(seriesData[i]);
          final barHeight = (value / maxY) * chartHeight * _currentProgress;
          final color = series.color ?? getDefaultSeriesColor(seriesIndex);

          final barX =
              xPosition + seriesIndex * (availableBarWidth + barsSpace);
          final barY = size.height - 20 - barHeight;

          // Draw bar with rounded top
          final barRect = RRect.fromRectAndRadius(
            Rect.fromLTWH(barX, barY, availableBarWidth, barHeight),
            config.barBorderRadiusValue != null &&
                    config.barBorderRadiusValue! > 0
                ? Radius.circular(config.barBorderRadiusValue!)
                : Radius.zero,
          );

          final barPaint = Paint()
            ..color = color
            ..style = PaintingStyle.fill;

          // Add gradient if itemStyle has color or use series color
          if (series.itemStyle != null) {
            final itemStyleColor = safeStringToColor(
              series.itemStyle?.color,
              color,
            );
            barPaint.shader =
                LinearGradient(
                  colors: [
                    itemStyleColor,
                    itemStyleColor.withValues(alpha: 0.7),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ).createShader(
                  Rect.fromLTWH(barX, barY, availableBarWidth, barHeight),
                );
          } else if (series.color != null) {
            barPaint.color = series.color!;
          }

          canvas.drawRRect(barRect, barPaint);

          // Handle hover for tooltip
          if (onHover != null) {
            final touchRect = Rect.fromLTWH(
              barX - 5,
              barY,
              availableBarWidth + 10,
              barHeight,
            );
            // Store bar hit test data
            _barHitTests.add(
              CartesianHitTestEntry<_BarHitData>(
                bounds: touchRect,
                data: _BarHitData(
                  index: i,
                  seriesIndex: seriesIndex,
                  value: value,
                  color: color,
                  seriesName: series.name ?? 'Series ${seriesIndex + 1}',
                  label: _getLabel(i),
                ),
              ),
            );
          }
        }
      }
    }

    // Draw axis labels
    _drawXAxisLabels(canvas, size, startIndex, endIndex, groupWidth);
    _drawYAxisLabels(canvas, size, maxY);
  }

  void _paintHorizontal(Canvas canvas, Size size) {
    final double chartWidth = size.width - 100;
    final double chartHeight = size.height - 40;

    if (config.series.isEmpty || config.series.first.data == null) return;

    final firstSeriesData = config.series.first.data as List<dynamic>;
    if (firstSeriesData.isEmpty) return;

    final visibleCount = (endIndex - startIndex + 1).clamp(
      1,
      firstSeriesData.length,
    );
    final groupHeight = chartHeight / visibleCount;
    final barsSpace = 4.0;
    final availableBarHeight =
        (groupHeight - barsSpace * (config.series.length - 1)) /
        config.series.length;

    // Draw grid lines (vertical for horizontal chart)
    _drawHorizontalGrid(canvas, size, chartWidth, startIndex, endIndex);

    // Draw axes
    _drawHorizontalAxes(canvas, size, chartWidth);

    // Draw bars for each series
    for (int i = startIndex; i <= endIndex; i++) {
      final yPosition = (i - startIndex) * groupHeight + barsSpace / 2;

      for (
        int seriesIndex = 0;
        seriesIndex < config.series.length;
        seriesIndex++
      ) {
        final series = config.series[seriesIndex];
        final seriesData = series.data as List<dynamic>;

        if (i < seriesData.length) {
          final value = _extractValue(seriesData[i]);
          final barWidth = (value / maxY) * chartWidth * _currentProgress;
          final color = series.color ?? getDefaultSeriesColor(seriesIndex);

          final barY =
              yPosition + seriesIndex * (availableBarHeight + barsSpace);
          final barX = 90.0;

          // Draw horizontal bar with rounded right end
          final barRect = RRect.fromRectAndRadius(
            Rect.fromLTWH(barX, barY, barWidth, availableBarHeight),
            config.barBorderRadiusValue != null &&
                    config.barBorderRadiusValue! > 0
                ? Radius.circular(config.barBorderRadiusValue!)
                : Radius.zero,
          );

          final barPaint = Paint()
            ..color = color
            ..style = PaintingStyle.fill;

          // Add gradient if itemStyle has color
          if (series.itemStyle != null) {
            final itemStyleColor = safeStringToColor(
              series.itemStyle?.color,
              color,
            );
            barPaint.shader =
                LinearGradient(
                  colors: [
                    itemStyleColor,
                    itemStyleColor.withValues(alpha: 0.7),
                  ],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ).createShader(
                  Rect.fromLTWH(barX, barY, barWidth, availableBarHeight),
                );
          } else if (series.color != null) {
            barPaint.color = series.color!;
          }

          canvas.drawRRect(barRect, barPaint);

          // Handle hover for tooltip
          if (onHover != null) {
            final touchRect = Rect.fromLTWH(
              barX,
              barY - 5,
              barWidth,
              availableBarHeight + 10,
            );
            _barHitTests.add(
              CartesianHitTestEntry<_BarHitData>(
                bounds: touchRect,
                data: _BarHitData(
                  index: i,
                  seriesIndex: seriesIndex,
                  value: value,
                  color: color,
                  seriesName: series.name ?? 'Series ${seriesIndex + 1}',
                  label: _getLabel(i),
                ),
              ),
            );
          }
        }
      }
    }

    // Draw axis labels
    _drawHorizontalXAxisLabels(canvas, size, chartWidth, maxY);
    _drawHorizontalYAxisLabels(canvas, size, startIndex, endIndex, groupHeight);
  }

  final CartesianHitTestIndex<_BarHitData> _barHitTests =
      CartesianHitTestIndex<_BarHitData>();

  String _getLabel(int index) {
    if (config.xAxis?.data != null && index < config.xAxis!.data!.length) {
      return config.xAxis!.data![index].toString();
    } else if (config.yAxis?.data != null &&
        index < config.yAxis!.data!.length) {
      return config.yAxis!.data![index].toString();
    }
    return 'Item ${index + 1}';
  }

  double _extractValue(dynamic dataItem) {
    return ChartDataValueReader.yValue(dataItem);
  }

  // Vertical chart drawing methods
  void _drawGrid(Canvas canvas, Size size, int startIndex, int endIndex) {
    if (config.grid?.show != true) return;

    final gridPaint = Paint()
      ..color = Colors.grey.withValues(alpha: 0.3)
      ..strokeWidth = config.grid?.horizontalWidth ?? 0.5
      ..style = PaintingStyle.stroke;
    final bounds = Rect.fromLTRB(50, 0, size.width - 10, size.height - 20);
    final horizontalLines = config.grid?.showHorizontalLines ?? true
        ? List<double>.generate(
            6,
            (index) => (index / 5) * (size.height - 40),
          )
        : const <double>[];
    final visibleCount = (endIndex - startIndex + 1).clamp(1, 1 << 20);
    final groupWidth = (size.width - 60) / visibleCount;
    final verticalLines = config.grid?.showVerticalLines ?? false
        ? List<double>.generate(
            visibleCount,
            (index) => 50 + index * groupWidth,
          )
        : const <double>[];

    CartesianGridPainter.drawGrid(
      canvas,
      bounds,
      horizontalLines: horizontalLines,
      verticalLines: verticalLines,
      paint: gridPaint,
    );
  }

  void _drawAxes(Canvas canvas, Size size) {
    final axisPaint = Paint()
      ..color = Colors.grey.shade600
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    CartesianGridPainter.drawAxes(
      canvas,
      Rect.fromLTRB(50, 0, size.width - 10, size.height - 20),
      paint: axisPaint,
    );
  }

  void _drawXAxisLabels(
    Canvas canvas,
    Size size,
    int startIndex,
    int endIndex,
    double groupWidth,
  ) {
    final visibleCount = (endIndex - startIndex + 1).clamp(1, 1 << 20);
    final step = visibleCount > 10 ? (visibleCount / 10).ceil() : 1;
    for (int i = startIndex; i <= endIndex; i += step) {
      String label;
      if (config.xAxis?.data != null && i < config.xAxis!.data!.length) {
        label = config.xAxis!.data![i].toString();
      } else if (config.series.first.dataLabels != null &&
          i < config.series.first.dataLabels!.length) {
        label = config.series.first.dataLabels![i].toString();
      } else {
        label = i.toString();
      }

      final textPainter = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
      );

      textPainter.layout();
      final x =
          50 +
          (i - startIndex) * groupWidth +
          groupWidth / 2 -
          textPainter.width / 2;
      textPainter.paint(canvas, Offset(x, size.height - 15));
    }
  }

  void _drawYAxisLabels(Canvas canvas, Size size, double maxY) {
    const divisions = 5;
    for (int i = 0; i <= divisions; i++) {
      final value = (maxY * i / divisions).toStringAsFixed(0);
      final y = (size.height - 20) - (i / divisions) * (size.height - 40);

      final textPainter = TextPainter(
        text: TextSpan(
          text: value,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
      );

      textPainter.layout();
      textPainter.paint(canvas, Offset(5 - textPainter.width, y - 6));
    }
  }

  // Horizontal chart drawing methods
  void _drawHorizontalGrid(
    Canvas canvas,
    Size size,
    double chartWidth,
    int startIndex,
    int endIndex,
  ) {
    if (config.grid?.show != true) return;

    final gridPaint = Paint()
      ..color = Colors.grey.withValues(alpha: 0.3)
      ..strokeWidth = 0.5
      ..style = PaintingStyle.stroke;

    if (config.grid?.showVerticalLines ?? true) {
      const divisions = 5;
      for (int i = 0; i <= divisions; i++) {
        final x = 90 + (i / divisions) * chartWidth;
        canvas.drawLine(Offset(x, 0), Offset(x, size.height - 20), gridPaint);
      }
    }

    if (config.grid?.showHorizontalLines ?? false) {
      final visibleCount = (endIndex - startIndex + 1).clamp(1, 1 << 20);
      final groupHeight = (size.height - 40) / visibleCount;
      for (int i = startIndex; i <= endIndex; i++) {
        final y = (i - startIndex) * groupHeight;
        canvas.drawLine(Offset(90, y), Offset(size.width - 10, y), gridPaint);
      }
    }
  }

  void _drawHorizontalAxes(Canvas canvas, Size size, double chartWidth) {
    final axisPaint = Paint()
      ..color = Colors.grey.shade600
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    canvas.drawLine(
      Offset(90, size.height - 20),
      Offset(90 + chartWidth, size.height - 20),
      axisPaint,
    );
    canvas.drawLine(Offset(90, 0), Offset(90, size.height - 20), axisPaint);
  }

  void _drawHorizontalXAxisLabels(
    Canvas canvas,
    Size size,
    double chartWidth,
    double maxY,
  ) {
    const divisions = 5;
    for (int i = 0; i <= divisions; i++) {
      final value = (maxY * i / divisions).toStringAsFixed(0);
      final x = 90 + (i / divisions) * chartWidth;

      final textPainter = TextPainter(
        text: TextSpan(
          text: value,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
      );

      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(x - textPainter.width / 2, size.height - 15),
      );
    }
  }

  void _drawHorizontalYAxisLabels(
    Canvas canvas,
    Size size,
    int startIndex,
    int endIndex,
    double groupHeight,
  ) {
    final visibleCount = (endIndex - startIndex + 1).clamp(1, 1 << 20);
    final step = visibleCount > 12 ? (visibleCount / 12).ceil() : 1;
    for (int i = startIndex; i <= endIndex; i += step) {
      String label;
      if (config.yAxis?.data != null && i < config.yAxis!.data!.length) {
        label = config.yAxis!.data![i].toString();
      } else {
        label = 'Item ${i + 1}';
      }

      final textPainter = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
      );

      textPainter.layout();
      final y =
          (i - startIndex) * groupHeight +
          groupHeight / 2 -
          textPainter.height / 2;
      textPainter.paint(canvas, Offset(85 - textPainter.width, y));
    }
  }

  @override
  bool shouldRepaint(covariant BarChartPainter oldDelegate) {
    return oldDelegate.repaintAnimation != repaintAnimation ||
        oldDelegate._configSignature != _configSignature ||
        oldDelegate.maxY != maxY ||
        oldDelegate.startIndex != startIndex ||
        oldDelegate.endIndex != endIndex ||
        oldDelegate.progress != progress;
  }

  /// Number of renderer-owned hit regions available to keyboard navigation.
  int get keyboardSelectionCount {
    final entries = _barHitTests.entries;
    if (config.tooltip?.trigger != TooltipTrigger.axis) return entries.length;
    return entries.map((entry) => entry.data.index).toSet().length;
  }

  /// Selects a hit region by paint order for keyboard navigation.
  bool hitTestKeyboardSelection(int selectionIndex) {
    final entries = _barHitTests.entries;
    if (config.tooltip?.trigger == TooltipTrigger.axis) {
      final categories = entries.map((entry) => entry.data.index).toSet().toList()
        ..sort();
      if (selectionIndex < 0 || selectionIndex >= categories.length) return false;
      final entry = entries.firstWhere(
        (candidate) => candidate.data.index == categories[selectionIndex],
      );
      return hitTest(entry.bounds.center);
    }
    if (selectionIndex < 0 || selectionIndex >= entries.length) return false;
    return hitTest(entries[selectionIndex].bounds.center);
  }

  @override
  bool hitTest(Offset position) {
    final hit = _barHitTests.firstAt(position);
    if (hit == null) {
      onHover?.call(position, null);
      return false;
    }

    // Preserve the legacy grouped tooltip payload for existing consumers.
    final groupedBars = config.tooltip?.trigger == TooltipTrigger.axis
        ? _barHitTests.entries
            .where((entry) => entry.data.index == hit.data.index)
            .map((entry) => entry.data)
            .toList(growable: false)
        : [hit.data];
    final tooltipData = <String, dynamic>{
      'label': hit.data.label,
      'values': groupedBars
          .map((bar) => bar.value.toStringAsFixed(0))
          .toList(),
      'colors': groupedBars.map((bar) => bar.color).toList(),
      'seriesNames': groupedBars.map((bar) => bar.seriesName).toList(),
    };

    onHover?.call(position, tooltipData);
    return true;
  }
}

class _BarHitData {
  final int index;
  final int seriesIndex;
  final double value;
  final Color color;
  final String seriesName;
  final String label;

  const _BarHitData({
    required this.index,
    required this.seriesIndex,
    required this.value,
    required this.color,
    required this.seriesName,
    required this.label,
  });
}
