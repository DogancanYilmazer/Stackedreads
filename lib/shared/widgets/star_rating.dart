import 'package:flutter/material.dart';

class StarRating extends StatelessWidget {
  final double rating;
  final double starSize;
  final Color? color;
  final bool showValue;
  final MainAxisAlignment alignment;

  const StarRating({
    super.key,
    required this.rating,
    this.starSize = 20,
    this.color,
    this.showValue = false,
    this.alignment = MainAxisAlignment.start,
  });

  @override
  Widget build(BuildContext context) {
    final starColor = color ?? Theme.of(context).colorScheme.primary;
    final stars = <Widget>[];

    for (int i = 1; i <= 5; i++) {
      final double fill = _starFill(i, rating);
      stars.add(
        SizedBox(
          width: starSize,
          height: starSize,
          child: Stack(
            children: [
              Icon(
                Icons.star_border_rounded,
                size: starSize,
                color: starColor.withValues(alpha: 0.3),
              ),
              ClipRect(
                clipper: _StarClipper(fill),
                child: Icon(
                  Icons.star_rounded,
                  size: starSize,
                  color: starColor,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Row(
      mainAxisAlignment: alignment,
      mainAxisSize: MainAxisSize.min,
      children: [
        ...stars,
        if (showValue) ...[
          const SizedBox(width: 6),
          Text(
            rating.toStringAsFixed(1),
            style: TextStyle(
              fontSize: starSize * 0.75,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ],
      ],
    );
  }

  double _starFill(int starIndex, double rating) {
    final double diff = rating - (starIndex - 1);
    if (diff >= 1) return 1.0;
    if (diff <= 0) return 0.0;
    return diff;
  }
}

class _StarClipper extends CustomClipper<Rect> {
  final double fill;

  _StarClipper(this.fill);

  @override
  Rect getClip(Size size) {
    return Rect.fromLTRB(0, 0, size.width * fill, size.height);
  }

  @override
  bool shouldReclip(covariant CustomClipper<Rect> oldClipper) => true;
}

class InteractiveStarRating extends StatefulWidget {
  final double rating;
  final double starSize;
  final Color? color;
  final ValueChanged<double> onChanged;

  const InteractiveStarRating({
    super.key,
    required this.rating,
    this.starSize = 32,
    this.color,
    required this.onChanged,
  });

  @override
  State<InteractiveStarRating> createState() => _InteractiveStarRatingState();
}

class _InteractiveStarRatingState extends State<InteractiveStarRating> {
  double _hoverRating = 0;

  @override
  Widget build(BuildContext context) {
    final starColor = widget.color ?? Theme.of(context).colorScheme.primary;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        final starValue = index + 1;
        final displayRating = _hoverRating > 0 ? _hoverRating : widget.rating;
        final isFilled = displayRating >= starValue;
        final isHalf = displayRating >= starValue - 0.5 && displayRating < starValue;

        return GestureDetector(
          onTap: () => widget.onChanged(starValue.toDouble()),
          onHorizontalDragUpdate: (details) {
            final RenderBox box = context.findRenderObject() as RenderBox;
            final localPosition = box.globalToLocal(details.globalPosition);
            final newRating = ((localPosition.dx / (widget.starSize + 4)).clamp(0.0, 5.0));
            final rounded = (newRating * 2).round() / 2;
            widget.onChanged(rounded.clamp(0.0, 5.0));
          },
          onTapDown: (details) {
            final RenderBox box = context.findRenderObject() as RenderBox;
            final localPosition = box.globalToLocal(details.globalPosition);
            final newRating = ((localPosition.dx / (widget.starSize + 4)).clamp(0.0, 5.0));
            final rounded = (newRating * 2).round() / 2;
            widget.onChanged(rounded.clamp(0.0, 5.0));
          },
          child: MouseRegion(
            onEnter: (_) => setState(() => _hoverRating = starValue.toDouble()),
            onExit: (_) => setState(() => _hoverRating = 0),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Icon(
                isFilled
                    ? Icons.star_rounded
                    : isHalf
                        ? Icons.star_half_rounded
                        : Icons.star_border_rounded,
                size: widget.starSize,
                color: isFilled || isHalf ? starColor : starColor.withValues(alpha: 0.3),
              ),
            ),
          ),
        );
      }),
    );
  }
}
