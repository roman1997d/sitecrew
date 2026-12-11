import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/parse.dart';
import '../core/theme.dart';

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 44, this.onDark = false, this.label = 'SC'});

  final double size;
  final bool onDark;
  final String label;

  @override
  Widget build(BuildContext context) {
    final fill = onDark ? Palette.card : Palette.night;
    final ink = onDark ? Palette.night : Colors.white;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(size * 0.3),
            ),
            child: Center(
              child: Text(label, style: AppType.display(size * 0.34, ink)),
            ),
          ),
          Positioned(
            right: -1,
            bottom: -1,
            child: Container(
              width: size * 0.28,
              height: size * 0.28,
              decoration: BoxDecoration(
                color: Palette.copper,
                borderRadius: BorderRadius.circular(size * 0.1),
                border: Border.all(color: onDark ? Palette.night : Palette.paper, width: 2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.onTap, this.scale = 0.975});

  final Widget child;
  final VoidCallback? onTap;
  final double scale;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  var _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => setState(() => _down = true) : null,
      onTapUp: enabled ? (_) => setState(() => _down = false) : null,
      onTapCancel: enabled ? () => setState(() => _down = false) : null,
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

class DeskButton extends StatelessWidget {
  const DeskButton({
    super.key,
    required this.label,
    this.onTap,
    this.busy = false,
    this.dark = true,
  });

  final String label;
  final VoidCallback? onTap;
  final bool busy;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final fill = dark ? Palette.night : Colors.white;
    final ink = dark ? Colors.white : Palette.night;
    return Pressable(
      onTap: busy ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 54,
        padding: const EdgeInsets.only(left: 18, right: 8),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(18),
          border: dark ? null : Border.all(color: Colors.white24),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(label, style: AppType.text(16, ink, weight: FontWeight.w600)),
            ),
            Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: dark ? Palette.copper : Colors.white,
                borderRadius: BorderRadius.circular(13),
              ),
              child: busy
                  ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: dark ? Colors.white : Palette.night),
                    )
                  : Icon(Icons.arrow_forward_rounded, size: 18, color: dark ? Colors.white : Palette.night),
            ),
          ],
        ),
      ),
    );
  }
}

class GhostButton extends StatelessWidget {
  const GhostButton({super.key, required this.label, this.onTap, this.onDark = false});

  final String label;
  final VoidCallback? onTap;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final ink = onDark ? Colors.white : Palette.ink;
    return Pressable(
      onTap: onTap,
      child: Container(
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: onDark ? Colors.white24 : Palette.line),
        ),
        child: Text(label, style: AppType.text(15, ink, weight: FontWeight.w600)),
      ),
    );
  }
}

class AvatarMark extends StatelessWidget {
  const AvatarMark({super.key, required this.name, this.url, this.size = 42});

  final String name;
  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * 0.32);
    final letters = initialsOf(name);
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: Palette.night, borderRadius: radius),
      child: Text(letters, style: AppType.text(size * 0.32, Colors.white, weight: FontWeight.w700, height: 1)),
    );
    if (url == null || url!.isEmpty) return fallback;
    return ClipRRect(
      borderRadius: radius,
      child: Image.network(
        url!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stack) => fallback,
      ),
    );
  }
}

class SoftCard extends StatelessWidget {
  const SoftCard({super.key, required this.child, this.padding = const EdgeInsets.all(14), this.onTap, this.color});

  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? Palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Palette.line),
      ),
      child: child,
    );
    if (onTap == null) return card;
    return Pressable(onTap: onTap, child: card);
  }
}

class PageHeading extends StatelessWidget {
  const PageHeading({super.key, required this.kicker, required this.title, this.detail, this.action});

  final String kicker;
  final String title;
  final String? detail;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(kicker, style: AppType.text(12, Palette.mute, weight: FontWeight.w600, tracking: 0.2)),
                const SizedBox(height: 2),
                Text(title, style: AppType.display(30, Palette.ink)),
                if (detail != null) ...[
                  const SizedBox(height: 4),
                  Text(detail!, style: AppType.text(14, Palette.mute)),
                ],
              ],
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}

class CountText extends StatelessWidget {
  const CountText({super.key, required this.value, required this.style});

  final int value;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.toDouble()),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (context, number, child) => Text('${number.round()}', style: style),
    );
  }
}

class Sparkline extends StatelessWidget {
  const Sparkline({super.key, required this.points, this.color = Palette.copper});

  final List<double> points;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 64,
      height: 26,
      child: CustomPaint(painter: _SparkPainter(points, color)),
    );
  }
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.points, this.color);

  final List<double> points;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final path = Path();
    for (var i = 0; i < points.length; i++) {
      final x = size.width * i / (points.length - 1);
      final y = size.height - (points[i].clamp(0, 1) * (size.height - 4)) - 2;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _SparkPainter oldDelegate) => oldDelegate.points != points || oldDelegate.color != color;
}

class ScrubSegment extends StatefulWidget {
  const ScrubSegment({super.key, required this.labels, required this.index, required this.onChanged});

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  State<ScrubSegment> createState() => _ScrubSegmentState();
}

class _ScrubSegmentState extends State<ScrubSegment> {
  double? _drag;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final count = widget.labels.length;
        final segment = constraints.maxWidth / count;
        final travel = _drag ?? widget.index.toDouble();
        return GestureDetector(
          onHorizontalDragUpdate: (details) {
            final box = context.findRenderObject() as RenderBox;
            final local = box.globalToLocal(details.globalPosition);
            setState(() => _drag = (local.dx / segment - 0.5).clamp(0, count - 1).toDouble());
          },
          onHorizontalDragEnd: (_) => _settle(count),
          onHorizontalDragCancel: () => _settle(count),
          onTapUp: (details) {
            final next = (details.localPosition.dx / segment).floor().clamp(0, count - 1);
            HapticFeedback.selectionClick();
            widget.onChanged(next);
          },
          child: Container(
            height: 42,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Palette.paperDeep.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Stack(
              children: [
                AnimatedPositioned(
                  duration: _drag == null ? const Duration(milliseconds: 240) : Duration.zero,
                  curve: Curves.easeOutCubic,
                  left: travel * segment,
                  top: 0,
                  bottom: 0,
                  width: segment,
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: Palette.night, borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                Row(
                  children: [
                    for (var i = 0; i < count; i++)
                      Expanded(
                        child: Center(
                          child: Text(
                            widget.labels[i],
                            style: AppType.text(
                              13,
                              (travel - i).abs() < 0.5 ? Colors.white : Palette.mute,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _settle(int count) {
    final next = (_drag ?? widget.index).round().clamp(0, count - 1);
    setState(() => _drag = null);
    if (next != widget.index) HapticFeedback.selectionClick();
    widget.onChanged(next);
  }
}

class DecisionTrack extends StatefulWidget {
  const DecisionTrack({super.key, required this.onCommit});

  final Future<bool> Function(bool hire) onCommit;

  @override
  State<DecisionTrack> createState() => _DecisionTrackState();
}

class _DecisionTrackState extends State<DecisionTrack> with SingleTickerProviderStateMixin {
  late final AnimationController _settle = AnimationController(vsync: this, duration: const Duration(milliseconds: 280));
  double _pos = 0;
  double _from = 0;
  double _target = 0;
  var _busy = false;
  var _crossed = false;

  @override
  void dispose() {
    _settle.dispose();
    super.dispose();
  }

  double get _shown {
    if (!_settle.isAnimating && _settle.value == 0) return _pos;
    return _from + (_target - _from) * Curves.easeOutCubic.transform(_settle.value);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _settle,
      builder: (context, child) {
        final shown = _shown;
        return LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final thumb = 36.0;
            final travel = (width - thumb - 8) / 2;
            final dx = shown * travel;
            return SizedBox(
              height: 48,
              child: RawGestureDetector(
                behavior: HitTestBehavior.opaque,
                gestures: <Type, GestureRecognizerFactory>{
                  _EagerHorizontal: GestureRecognizerFactoryWithHandlers<_EagerHorizontal>(
                    _EagerHorizontal.new,
                    (instance) {
                      instance
                        ..onStart = (_) {
                          if (_busy) return;
                          _settle.stop();
                          _settle.value = 0;
                        }
                        ..onUpdate = (details) {
                          if (_busy || travel <= 0) return;
                          setState(() {
                            _pos = (_pos + details.delta.dx / travel).clamp(-1.0, 1.0);
                            if (!_crossed && _pos.abs() > 0.62) {
                              _crossed = true;
                              HapticFeedback.selectionClick();
                            }
                            if (_pos.abs() < 0.62) _crossed = false;
                          });
                        }
                        ..onEnd = (_) => _release();
                    },
                  ),
                },
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Palette.paper,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Palette.line),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned.fill(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(15),
                          child: Row(
                            children: [
                              Expanded(
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: FractionallySizedBox(
                                    widthFactor: shown < 0 ? -shown : 0.001,
                                    child: const ColoredBox(color: Palette.roseSoft),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Align(
                                  alignment: Alignment.centerRight,
                                  child: FractionallySizedBox(
                                    widthFactor: shown > 0 ? shown : 0.001,
                                    child: const ColoredBox(color: Palette.mossSoft),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Pass',
                              textAlign: TextAlign.center,
                              style: AppType.text(12, shown < -0.2 ? Palette.rose : Palette.faint, weight: FontWeight.w600),
                            ),
                          ),
                          const SizedBox(width: 36),
                          Expanded(
                            child: Text(
                              'Hire',
                              textAlign: TextAlign.center,
                              style: AppType.text(12, shown > 0.2 ? Palette.moss : Palette.faint, weight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                      Transform.translate(
                        offset: Offset(dx, 0),
                        child: Container(
                          width: thumb,
                          height: thumb,
                          decoration: BoxDecoration(
                            color: Palette.night,
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(color: Palette.copper, width: 1.4),
                          ),
                          child: Icon(
                            shown.abs() < 0.2
                                ? Icons.drag_handle_rounded
                                : shown > 0
                                    ? Icons.check_rounded
                                    : Icons.close_rounded,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _release() async {
    if (_busy) return;
    final hire = _pos > 0.62;
    final pass = _pos < -0.62;
    _from = _pos;
    _target = hire || pass ? _pos.sign : 0;
    await _settle.forward(from: 0);
    if (!mounted) return;
    setState(() => _pos = _target);
    _settle.value = 0;
    if (!hire && !pass) return;
    setState(() => _busy = true);
    final ok = await widget.onCommit(hire);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _pos = ok ? _pos : 0;
      _crossed = false;
    });
  }
}

class _EagerHorizontal extends HorizontalDragGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}

class EmptyNote extends StatelessWidget {
  const EmptyNote({super.key, required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppType.text(15, Palette.ink, weight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(body, style: AppType.text(13, Palette.mute)),
        ],
      ),
    );
  }
}

class FieldLabel extends StatelessWidget {
  const FieldLabel({super.key, required this.label, this.action});

  final String label;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, left: 2),
      child: Row(
        children: [
          Expanded(child: Text(label, style: AppType.text(12, Palette.mute, weight: FontWeight.w600))),
          ?action,
        ],
      ),
    );
  }
}

class TonePlate extends StatelessWidget {
  const TonePlate({super.key, required this.tone, this.image, this.child, this.radius = 22});

  final int tone;
  final String? image;
  final Widget? child;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final colors = switch (tone % 3) {
      0 => const [Color(0xFFD06A3A), Color(0xFF6E3016)],
      1 => const [Color(0xFF243044), Color(0xFF10151E)],
      _ => const [Color(0xFF2C8A5A), Color(0xFF123528)],
    };
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors)),
          ),
          if (image != null)
            Image.network(image!, fit: BoxFit.cover, errorBuilder: (context, error, stack) => const SizedBox.shrink()),
          if (image != null)
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0xCC10141C)],
                ),
              ),
            ),
          CustomPaint(painter: _GridPainter()),
          ?child,
        ],
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..strokeWidth = 1;
    const gap = 22.0;
    for (double x = 0; x < size.width; x += gap) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += gap) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
