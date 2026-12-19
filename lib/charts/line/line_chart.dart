import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show ValueListenable;

import 'package:tenun_core/core/chart_animation_system.dart';
import 'package:tenun_core/core/chart_axis_config.dart';
import 'package:tenun_core/core/chart_animation_policy.dart';
import 'package:tenun_core/core/chart_controller.dart';
import 'package:tenun_core/core/chart_data_value_reader.dart';
import 'package:tenun_core/core/chart_data_signature.dart';
import 'package:tenun_core/core/chart_data_processor.dart';
import 'package:tenun_core/core/tooltip.dart';
import 'package:tenun_core/core/zoom/chart_zoom_viewport.dart';
import 'package:tenun_core/core/utils/helper.dart';
import '../common/cartesian_grid_painter.dart';
import '../common/cartesian_interaction_surface.dart';
import '../common/cartesian_hit_test_index.dart';
import '../common/cartesian_tooltip_card.dart';
import '../common/cartesian_tooltip_overlay.dart';
import 'line_config.dart';
import 'chart_scale.dart';

class LineChartWidget extends StatefulWidget {
  final LineChartConfig config;
  final ChartAnimationPreset animationPreset;

  /// Optional host-provided visibility signal for pausing offscreen animation.
  /// Static/reduced-motion charts do not subscribe to this listenable.
  final ValueListenable<bool>? visibilityListenable;

  const LineChartWidget({
    super.key,
    required this.config,
    this.animationPreset = ChartAnimationPreset.none,
    this.visibilityListenable,
  });

  @override
  State<LineChartWidget> createState() => _LineChartWidgetState();
}

class _LineChartWidgetState extends State<LineChartWidget>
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
  OverlayEntry? _tooltipOverlay;
  LineChartPainter? _activePainter;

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
  void didUpdateWidget(covariant LineChartWidget oldWidget) {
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
    _hideTooltip();
    WidgetsBinding.instance.removeObserver(this);
    _scrollPosition?.removeListener(_refreshTooltipPosition);
    _subscribedVisibility?.removeListener(_handleVisibilityChanged);
    _subscribedVisibility = null;
    _anim?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final config = widget.config;
    final totalLength = config.series.fold<int>(
      0,
      (max, s) => (s.data?.length ?? 0) > max ? (s.data?.length ?? 0) : max,
    );
    final visibleRange = (config.controller?.zoom ?? ZoomRange.full)
        .visibleIndexRange(totalLength);
    final startIndex = visibleRange.start;
    final endIndex = visibleRange.end;
    final processed = ChartDataProcessor.process(
      config.series,
      startIndex: startIndex,
      endIndex: endIndex,
      renderThreshold: 300,
    );
    final axisConfig = config.yAxisConfig;
    final scaleMode =
        config.maxY > 0 || axisConfig?.min != null || axisConfig?.max != null
        ? ChartScaleMode.fixed
        : ChartScaleMode.auto;
    final yScale = ChartScale.fromValues(
      [processed.stats.globalMin, processed.stats.globalMax],
      unit: axisConfig?.label,
      mode: scaleMode,
      fixedMin: axisConfig?.min ?? (config.maxY > 0 ? 0 : null),
      fixedMax: axisConfig?.max ?? (config.maxY > 0 ? config.maxY : null),
      tickCount: axisConfig?.tickCount ?? 5,
      percent: axisConfig?.scaleType == AxisScaleType.percent,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (config.title != null)
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Text(
              config.title!.text!,
              style: TextStyle(
                fontSize: config.title!.fontSize,
                fontWeight: FontWeight.bold,
                color: config.title!.color,
              ),
            ),
          ),
        Expanded(
          child: CartesianInteractionSurface(
            key: _chartKey,
            semanticsLabel: 'Line chart',
            onHover:
                config.tooltip?.show == true &&
                    config.tooltip?.trigger != TooltipTrigger.none
                ? (position) => _activePainter?.hitTest(position)
                : null,
            onTap:
                config.tooltip?.show == true &&
                    config.tooltip?.trigger != TooltipTrigger.none
                ? (position) => _activePainter?.hitTest(position)
                : null,
            onExit: _hideTooltip,
            onDismiss: _hideTooltip,
            keyboardItemCount: () =>
                config.tooltip?.show == true &&
                    config.tooltip?.trigger != TooltipTrigger.none
                ? (_activePainter?.keyboardSelectionCount ?? 0)
                : 0,
            onKeyboardSelect: (index) =>
                _activePainter?.hitTestKeyboardSelection(index),
            child: CustomPaint(
              size: Size.infinite,
              painter: _activePainter = LineChartPainter(
                config: config,
                yScale: yScale,
                startIndex: startIndex,
                endIndex: endIndex,
                progress: _animation.value,
                repaintAnimation: _anim?.animation,
                configSignature: _configSignature,
                onHover: _showTooltip,
              ),
            ),
          ),
        ),
        if (config.legend != null)
          Padding(padding: const EdgeInsets.all(8.0), child: _createLegend()),
      ],
    );
  }

  void _showTooltip(Object? rawData) {
    if (rawData is! _LineTooltipData) {
      _hideTooltip();
      return;
    }
    final data = rawData;
    _tooltipChartAnchor = data.anchor;
    if (!_refreshTooltipPosition()) {
      _hideTooltip();
      return;
    }
    final overlay = Overlay.of(context);
    _tooltipOverlay?.remove();
    _tooltipOverlay = OverlayEntry(
      builder: (context) => Positioned.fill(
        child: CartesianTooltipOverlay(
          anchor: _overlayAnchor ?? Offset.zero,
          child: CartesianTooltipCard(
            config: widget.config.tooltip,
            title: data.label,
            width: 176,
            items: data.points
                .map(
                  (point) => CartesianTooltipItem(
                    name: point.seriesName,
                    value: point.value.toStringAsFixed(
                      widget.config.tooltip?.precision ?? 2,
                    ),
                    color: point.color,
                  ),
                )
                .toList(growable: false),
          ),
        ),
      ),
    );
    overlay.insert(_tooltipOverlay!);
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
    _tooltipOverlay?.markNeedsBuild();
    return true;
  }

  void _hideTooltip() {
    _tooltipChartAnchor = null;
    _overlayAnchor = null;
    _tooltipOverlay?.remove();
    _tooltipOverlay = null;
  }

  Widget _createLegend() {
    final config = widget.config;
    return Wrap(
      spacing: 16,
      runSpacing: 8,
      children: config.series.map((series) {
        final color =
            series.color ??
            getDefaultSeriesColor(config.series.indexOf(series));
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 4),
            Text(
              series.name ?? '',
              style: TextStyle(
                color: safeStringToColor(
                  config.legend?.textColor ?? '#000000',
                  Colors.black,
                ),
                fontSize: config.legend?.fontSize ?? 12,
              ),
            ),
          ],
        );
      }).toList(),
    );
  }
}

class LineChartPainter extends CustomPainter {
  final LineChartConfig config;
  final ChartScale yScale;
  final int startIndex;
  final int endIndex;
  final double progress;
  final Animation<double>? repaintAnimation;
  double get _currentProgress => repaintAnimation?.value ?? progress;
  final String _configSignature;
  final ValueChanged<Object?>? onHover;
  final CartesianHitTestIndex<_LinePointHitData> _hitTests =
      CartesianHitTestIndex<_LinePointHitData>();
  final CartesianHitTestIndex<_LineAxisHitData> _axisHitTests =
      CartesianHitTestIndex<_LineAxisHitData>();

  LineChartPainter({
    required this.config,
    required this.yScale,
    required this.startIndex,
    required this.endIndex,
    required this.progress,
    this.repaintAnimation,
    String? configSignature,
    this.onHover,
  }) : _configSignature =
           configSignature ?? ChartDataSignature.fromConfig(config).hash,
       super(repaint: repaintAnimation);

  @override
  void paint(Canvas canvas, Size size) {
    _hitTests.clear();
    _axisHitTests.clear();
    if (config.series.isEmpty) return;

    final int visibleCount = (endIndex - startIndex + 1).clamp(1, 1 << 20);
    final viewport = ChartZoomViewport(
      left: 50,
      top: 0,
      right: size.width - 10,
      bottom: size.height - 20,
      dataMinY: yScale.min,
      dataMaxY: yScale.max,
      dataLength: visibleCount,
    );

    // Draw grid
    _drawGrid(canvas, size, viewport);

    // Draw axes
    _drawAxes(canvas, size);

    // Draw each series
    for (int i = 0; i < config.series.length; i++) {
      final series = config.series[i];
      if (series.data == null || series.data!.isEmpty) continue;

      final color = series.color ?? getDefaultSeriesColor(i);

      // Create path for the line
      final path = Path();
      final List<Offset> points = [];

      for (int j = startIndex; j <= endIndex && j < series.data!.length; j++) {
        final value = ChartDataValueReader.yValue(series.data![j]);
        final x = viewport.indexToCanvasX(j - startIndex);
        final scaledY =
            yScale.min +
            (yScale.scaleValue(value) - yScale.min) * _currentProgress;
        final y = viewport.dataYToCanvasY(scaledY);
        points.add(Offset(x, y));
        if (onHover != null && x.isFinite) {
          final axisLabel =
              config.xAxis?.data != null && j < config.xAxis!.data!.length
              ? config.xAxis!.data![j].toString()
              : series.dataLabels != null && j < series.dataLabels!.length
              ? series.dataLabels![j]
              : j.toString();
          _axisHitTests.add(
            CartesianHitTestEntry<_LineAxisHitData>(
              bounds: Rect.fromLTRB(x - 8, 0, x + 8, size.height),
              data: _LineAxisHitData(index: j, label: axisLabel),
              priority: i,
            ),
          );
        }
        if (onHover != null && x.isFinite && y.isFinite) {
          final label =
              config.xAxis?.data != null && j < config.xAxis!.data!.length
              ? config.xAxis!.data![j].toString()
              : series.dataLabels != null && j < series.dataLabels!.length
              ? series.dataLabels![j]
              : j.toString();
          final dotRadius = (config.showDots ? config.dotSize / 2 : 0.0).clamp(
            0.0,
            12.0,
          );
          _hitTests.add(
            CartesianHitTestEntry<_LinePointHitData>(
              bounds: Rect.fromCircle(
                center: Offset(x, y),
                radius: dotRadius < 8 ? 8 : dotRadius + 6,
              ),
              data: _LinePointHitData(
                index: j,
                seriesIndex: i,
                label: label,
                seriesName: series.name ?? 'Series ${i + 1}',
                value: value,
                color: color,
              ),
              priority: i,
            ),
          );
        }
      }

      if (points.isNotEmpty) {
        path.moveTo(points.first.dx, points.first.dy);

        if (config.curveSmoothness > 0 && points.length > 1) {
          // Draw curved line
          for (int j = 0; j < points.length - 1; j++) {
            final current = points[j];
            final next = points[j + 1];
            final distance = (next.dx - current.dx) * config.curveSmoothness;

            final cp1 = Offset(current.dx + distance, current.dy);
            final cp2 = Offset(next.dx - distance, next.dy);

            path.cubicTo(cp1.dx, cp1.dy, cp2.dx, cp2.dy, next.dx, next.dy);
          }
        } else {
          // Draw straight line
          for (int j = 1; j < points.length; j++) {
            path.lineTo(points[j].dx, points[j].dy);
          }
        }

        // Draw the line
        final linePaint = Paint()
          ..color = color
          ..strokeWidth = series.width ?? 2
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round;

        canvas.drawPath(path, linePaint);

        // Draw area below line if enabled
        if (config.showBelowArea) {
          final areaPath = Path();
          areaPath.moveTo(points.first.dx, size.height - 20);
          areaPath.lineTo(points.first.dx, points.first.dy);

          // Follow the line path
          areaPath.addPath(path, Offset.zero);

          areaPath.lineTo(points.last.dx, size.height - 20);
          areaPath.close();

          final areaPaint = Paint()
            ..color = color.withValues(alpha: 0.2)
            ..style = PaintingStyle.fill;

          canvas.drawPath(areaPath, areaPaint);
        }

        // Draw dots if enabled
        if (config.showDots) {
          for (final point in points) {
            final dotPaint = Paint()
              ..color = color
              ..style = PaintingStyle.fill;

            canvas.drawCircle(point, config.dotSize / 2, dotPaint);

            // White outline
            final outlinePaint = Paint()
              ..color = Colors.white
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1;

            canvas.drawCircle(point, config.dotSize / 2, outlinePaint);
          }
        }
      }
    }

    // Draw axis labels
    _drawXAxisLabels(canvas, size, startIndex, endIndex, viewport);
    _drawYAxisLabels(canvas, size, viewport);
  }

  void _drawGrid(Canvas canvas, Size size, ChartZoomViewport viewport) {
    if (config.grid?.show != true) return;

    final gridPaint = Paint()
      ..color = safeStringToColor(
        config.grid?.horizontalColor ?? '#e0e0e0',
        Colors.grey.shade300,
      )
      ..strokeWidth = config.grid?.horizontalWidth ?? 0.5
      ..style = PaintingStyle.stroke;
    final bounds = Rect.fromLTRB(50, 0, size.width - 10, size.height - 20);
    final horizontalLines = config.grid?.showHorizontalLines ?? true
        ? yScale.ticks.map(viewport.dataYToCanvasY).toList(growable: false)
        : const <double>[];
    final verticalLines = config.grid?.showVerticalLines ?? false
        ? List<double>.generate(
            (endIndex - startIndex + 1).clamp(1, 1 << 20),
            (index) => viewport.indexToCanvasX(index),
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
      ..color = Colors.grey.shade400
      ..strokeWidth = 1.0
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
    ChartZoomViewport viewport,
  ) {
    if (config.series.isEmpty || config.series.first.data == null) return;

    final dataLength = config.series.first.data!.length;
    if (dataLength == 0) return;
    final visibleCount = (endIndex - startIndex + 1).clamp(1, dataLength);
    final step = visibleCount > 8 ? (visibleCount / 8).ceil() : 1;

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
          style: TextStyle(
            color: safeStringToColor(
              config.xAxis?.color ?? '#000000',
              Colors.black,
            ),
            fontSize: config.xAxis?.fontSize ?? 10,
          ),
        ),
        textDirection: TextDirection.ltr,
      );

      textPainter.layout();
      final x = viewport.indexToCanvasX(i - startIndex) - textPainter.width / 2;
      textPainter.paint(canvas, Offset(x, size.height - 15));
    }
  }

  void _drawYAxisLabels(Canvas canvas, Size size, ChartZoomViewport viewport) {
    for (final value in yScale.ticks) {
      final y = viewport.dataYToCanvasY(value);

      final textPainter = TextPainter(
        text: TextSpan(
          text: yScale.formatTick(value),
          style: const TextStyle(color: Colors.grey, fontSize: 10),
        ),
        textDirection: TextDirection.ltr,
      );

      textPainter.layout();
      textPainter.paint(canvas, Offset(5 - textPainter.width, y - 6));
    }
    final unit = yScale.unit;
    if (unit != null && unit.isNotEmpty) {
      final caption = TextPainter(
        text: TextSpan(
          text: unit,
          style: const TextStyle(color: Colors.grey, fontSize: 9),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      caption.paint(canvas, Offset(5, 2));
    }
  }

  /// Number of renderer-owned hit regions available to keyboard navigation.
  int get keyboardSelectionCount {
    if (config.tooltip?.trigger == TooltipTrigger.axis) {
      return _axisHitTests.entries
          .map((entry) => entry.data.index)
          .toSet()
          .length;
    }
    return _hitTests.length;
  }

  /// Selects a hit region by category/paint order for keyboard navigation.
  bool hitTestKeyboardSelection(int selectionIndex) {
    if (config.tooltip?.trigger == TooltipTrigger.axis) {
      final categories =
          _axisHitTests.entries
              .map((entry) => entry.data.index)
              .toSet()
              .toList()
            ..sort();
      if (selectionIndex < 0 || selectionIndex >= categories.length) {
        return false;
      }
      final entry = _axisHitTests.entries.firstWhere(
        (candidate) => candidate.data.index == categories[selectionIndex],
      );
      return hitTest(entry.bounds.center);
    }
    final entries = _hitTests.entries;
    if (selectionIndex < 0 || selectionIndex >= entries.length) return false;
    return hitTest(entries[selectionIndex].bounds.center);
  }

  /// Selects a rendered point using painter-local coordinates.
  bool hitTest(Offset position) {
    if (config.tooltip?.trigger == TooltipTrigger.axis) {
      final axisHit = _axisHitTests.firstAt(position);
      if (axisHit == null) {
        onHover?.call(null);
        return false;
      }
      final points = _hitTests.entries
          .where((entry) => entry.data.index == axisHit.data.index)
          .map((entry) => entry.data)
          .toList(growable: false);
      onHover?.call(
        _LineTooltipData(
          label: axisHit.data.label,
          points: points,
          anchor: position,
        ),
      );
      return points.isNotEmpty;
    }

    final hit = _hitTests.firstAt(position);
    onHover?.call(
      hit == null
          ? null
          : _LineTooltipData(
              label: hit.data.label,
              points: [hit.data],
              anchor: position,
            ),
    );
    return hit != null;
  }

  @override
  bool shouldRepaint(covariant LineChartPainter oldDelegate) {
    return oldDelegate.repaintAnimation != repaintAnimation ||
        oldDelegate._configSignature != _configSignature ||
        oldDelegate.yScale.min != yScale.min ||
        oldDelegate.yScale.max != yScale.max ||
        oldDelegate.yScale.factor != yScale.factor ||
        oldDelegate.startIndex != startIndex ||
        oldDelegate.endIndex != endIndex ||
        oldDelegate.progress != progress;
  }
}

class _LinePointHitData {
  final int index;
  final int seriesIndex;
  final String label;
  final String seriesName;
  final double value;
  final Color color;

  const _LinePointHitData({
    required this.index,
    required this.seriesIndex,
    required this.label,
    required this.seriesName,
    required this.value,
    required this.color,
  });
}

class _LineAxisHitData {
  final int index;
  final String label;

  const _LineAxisHitData({required this.index, required this.label});
}

class _LineTooltipData {
  final String label;
  final List<_LinePointHitData> points;
  final Offset anchor;

  const _LineTooltipData({
    required this.label,
    required this.points,
    required this.anchor,
  });
}
// Apache/free-tier Tenun API surface.
//
// This entrypoint intentionally exposes only the basic/core charting package.
// Commercial Pro chart families are distributed from `package:tenun_pro`.

export 'package:tenun_core/tenun_core.dart';

// Standard Cartesian chart families.
export 'charts/area/area_chart.dart';
export 'charts/area/area_chart_config.dart';
export 'charts/area/simple_area_chart.dart';
export 'charts/bar/bar.dart';
export 'charts/line/line.dart';
export 'charts/line/chart_scale.dart';
export 'charts/scatter/scatter_chart.dart';
export 'charts/scatter/scatter_chart_painter.dart';
export 'charts/scatter/scatter_config.dart';
export 'charts/scatter/simple_scatter_chart.dart';

// Standard pie-like charts.
export 'charts/pie/pie_config.dart';
export 'charts/pie/simple_donut_chart.dart';

// Shared chart primitives.
export 'charts/common/simple_chart_reference_line.dart';

export 'registry/chart_registration_bundle.dart';
export 'registry/bundle_core.dart';
export 'registry/registry_tools.dart';
export 'registry/bundle_ai_ml.dart';
export 'registry/bundle_financial.dart';
