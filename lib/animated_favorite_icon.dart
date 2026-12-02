import 'package:flutter/material.dart';

/// A heart icon button that animates when toggled.
///
/// - Favoriting: the heart pops with an elastic bounce and a red ring bursts
///   outward behind it.
/// - Unfavoriting: the heart briefly shrinks before settling back.
/// - [heartbeat]: when true and the icon is a favorite, the heart pulses
///   gently in a loop (used on the Favorites page).
class AnimatedFavoriteIcon extends StatefulWidget {
  const AnimatedFavoriteIcon({
    super.key,
    required this.isFavorite,
    required this.onPressed,
    this.heartbeat = false,
    this.size = 24,
  });

  final bool isFavorite;
  final VoidCallback onPressed;
  final bool heartbeat;
  final double size;

  @override
  State<AnimatedFavoriteIcon> createState() => _AnimatedFavoriteIconState();
}

class _AnimatedFavoriteIconState extends State<AnimatedFavoriteIcon>
    with TickerProviderStateMixin {
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );
  late final AnimationController _beat = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  // Pop scale: squash down, then overshoot elastically back to 1.
  late final Animation<double> _popScale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(begin: 1.0, end: 0.6)
          .chain(CurveTween(curve: Curves.easeIn)),
      weight: 15,
    ),
    TweenSequenceItem(
      tween: Tween(begin: 0.6, end: 1.0)
          .chain(CurveTween(curve: Curves.elasticOut)),
      weight: 85,
    ),
  ]).animate(_pop);

  // Shrink-and-return used when removing a favorite.
  late final Animation<double> _unpopScale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.7), weight: 40),
    TweenSequenceItem(
      tween: Tween(begin: 0.7, end: 1.0)
          .chain(CurveTween(curve: Curves.easeOutBack)),
      weight: 60,
    ),
  ]).animate(_pop);

  // Double-thump heartbeat: two quick pulses, then rest.
  late final Animation<double> _beatScale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.18), weight: 12),
    TweenSequenceItem(tween: Tween(begin: 1.18, end: 1.0), weight: 12),
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.12), weight: 10),
    TweenSequenceItem(tween: Tween(begin: 1.12, end: 1.0), weight: 14),
    TweenSequenceItem(tween: ConstantTween(1.0), weight: 52),
  ]).animate(CurvedAnimation(parent: _beat, curve: Curves.easeInOut));

  @override
  void initState() {
    super.initState();
    _syncHeartbeat();
  }

  @override
  void didUpdateWidget(covariant AnimatedFavoriteIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isFavorite != widget.isFavorite) {
      _pop.forward(from: 0);
    }
    _syncHeartbeat();
  }

  void _syncHeartbeat() {
    final shouldBeat = widget.heartbeat && widget.isFavorite;
    if (shouldBeat && !_beat.isAnimating) {
      _beat.repeat();
    } else if (!shouldBeat && _beat.isAnimating) {
      _beat.stop();
      _beat.value = 0;
    }
  }

  @override
  void dispose() {
    _pop.dispose();
    _beat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fav = widget.isFavorite;
    return IconButton(
      tooltip: fav ? 'Remove from favorites' : 'Add to favorites',
      onPressed: widget.onPressed,
      icon: AnimatedBuilder(
        animation: Listenable.merge([_pop, _beat]),
        builder: (context, _) {
          final popping = _pop.isAnimating;
          final scale = (popping
                  ? (fav ? _popScale.value : _unpopScale.value)
                  : 1.0) *
              _beatScale.value;
          final t = _pop.value;

          return SizedBox(
            width: widget.size,
            height: widget.size,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                // Burst ring, only when becoming a favorite.
                if (fav && popping)
                  Transform.scale(
                    scale: 0.4 + t * 1.4,
                    child: Container(
                      width: widget.size,
                      height: widget.size,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.red.withValues(alpha: (1 - t) * 0.8),
                          width: 3 * (1 - t) + 0.5,
                        ),
                      ),
                    ),
                  ),
                Transform.scale(
                  scale: scale,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    transitionBuilder: (child, anim) =>
                        FadeTransition(opacity: anim, child: child),
                    child: Icon(
                      fav ? Icons.favorite : Icons.favorite_border,
                      key: ValueKey(fav),
                      size: widget.size,
                      color: fav ? Colors.red : Colors.grey,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
