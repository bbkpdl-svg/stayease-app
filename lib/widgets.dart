import 'package:flutter/material.dart';

import 'models.dart';
import 'theme.dart';

const amenityIcons = <String, IconData>{
  'Twin Bed': Icons.single_bed_outlined,
  'King Bed': Icons.king_bed_outlined,
  'Queen Bed': Icons.bed_outlined,
  'Wifi': Icons.wifi,
  'Parking': Icons.local_parking,
  'Pool': Icons.pool,
  'Breakfast': Icons.free_breakfast_outlined,
  'Air con': Icons.ac_unit,
  'Gym': Icons.fitness_center,
  'Spa': Icons.spa_outlined,
  'Bathtub': Icons.bathtub_outlined,
  'Balcony': Icons.balcony,
  'TV': Icons.tv,
  'Kitchen': Icons.kitchen_outlined,
  'Bar': Icons.local_bar_outlined,
};

Route<T> fadeRoute<T>(Widget page) => PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 350),
      reverseTransitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, animation, secondary) => page,
      transitionsBuilder: (context, animation, secondary, child) {
        final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween(begin: const Offset(0, 0.03), end: Offset.zero).animate(curved),
            child: child,
          ),
        );
      },
    );

void toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(message),
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 2),
    ));
}

InputDecoration fieldDecoration(String hint, {IconData? icon}) {
  OutlineInputBorder b(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: c, width: w),
      );
  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: C.muted),
    prefixIcon: icon == null ? null : Icon(icon, color: C.muted, size: 20),
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    border: b(Colors.transparent),
    enabledBorder: b(Colors.transparent),
    focusedBorder: b(C.gold, 1.5),
    errorBorder: b(C.pink),
    focusedErrorBorder: b(C.pink, 1.5),
  );
}

class NetImage extends StatelessWidget {
  const NetImage(this.url, {super.key, this.fit = BoxFit.cover});
  final String url;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return Image.network(
      url,
      fit: fit,
      loadingBuilder: (context, child, progress) => progress == null ? child : const ColoredBox(color: Color(0xFFEFE8DA)),
      errorBuilder: (context, error, stack) => const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFF3E3C3), Color(0xFFE6B566)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(child: Icon(Icons.hotel_rounded, color: Colors.white, size: 36)),
      ),
    );
  }
}

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.radius = 20,
  });
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(color: Colors.white, borderRadius: r, boxShadow: softShadow),
      child: Material(
        color: Colors.transparent,
        borderRadius: r,
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
      ),
    );
  }
}

class CircleBtn extends StatelessWidget {
  const CircleBtn(
    this.icon, {
    super.key,
    required this.onTap,
    this.size = 40,
    this.color = Colors.white,
    this.iconColor = C.ink,
    this.label,
  });
  final IconData icon;

  /// Spoken by screen readers and shown as a tooltip; icon-only buttons need one.
  final String? label;
  final VoidCallback onTap;
  final double size;
  final Color color, iconColor;

  @override
  Widget build(BuildContext context) {
    final btn = DecoratedBox(
      decoration: BoxDecoration(shape: BoxShape.circle, color: color, boxShadow: softShadow),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(width: size, height: size, child: Icon(icon, size: size * 0.5, color: iconColor)),
        ),
      ),
    );
    return label == null ? btn : Tooltip(message: label!, child: Semantics(button: true, label: label, child: btn));
  }
}

class FavButton extends StatelessWidget {
  const FavButton(this.id, {super.key, this.size = 36});
  final String id;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.instance,
      builder: (context, _) {
        final fav = AppState.instance.isFav(id);
        return Semantics(
          button: true,
          label: fav ? 'Remove from favourites' : 'Save to favourites',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => AppState.instance.toggleFav(id),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: fav ? C.pink : Colors.white,
                shape: BoxShape.circle,
                boxShadow: softShadow,
              ),
              child: Icon(
                fav ? Icons.favorite : Icons.favorite_border,
                size: size * 0.5,
                color: fav ? Colors.white : C.goldText,
              ),
            ),
          ),
        );
      },
    );
  }
}

class RatingText extends StatelessWidget {
  const RatingText(this.rating, {super.key, this.reviews});
  final double rating;
  final int? reviews;

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.star_rounded, size: 18, color: Color(0xFFFFC94D)),
      const SizedBox(width: 4),
      Text(rating.toStringAsFixed(1), style: tSmall),
      if (reviews != null) Text(' ($reviews)', style: tSmall),
    ]);
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton(this.label, {super.key, required this.onPressed, this.loading = false});
  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: C.gold,
          foregroundColor: C.ink,
          disabledBackgroundColor: const Color(0xFFEBCF9F),
          disabledForegroundColor: C.ink,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        onPressed: loading ? null : onPressed,
        child: loading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.5, color: C.ink),
              )
            : Text(label),
      ),
    );
  }
}

class PageHeader extends StatelessWidget {
  const PageHeader(this.title, {super.key, this.trailing, this.back = false});
  final String title;
  final Widget? trailing;
  final bool back;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
      child: Row(children: [
        if (back) ...[
          CircleBtn(Icons.chevron_left, label: 'Back', onTap: () => Navigator.of(context).maybePop()),
          const SizedBox(width: 14),
        ],
        Expanded(child: Text(title, style: tH1.copyWith(fontSize: back ? 22 : 28))),
        if (trailing != null) trailing!,
      ]),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState(this.icon, this.title, this.message, {super.key});
  final IconData icon;
  final String title, message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(color: C.goldSoft, shape: BoxShape.circle),
            child: Icon(icon, color: C.goldText, size: 32),
          ),
          const SizedBox(height: 16),
          Text(title, style: tTitle),
          const SizedBox(height: 6),
          Text(message, textAlign: TextAlign.center, style: tBody),
        ]),
      ),
    );
  }
}

/// Fades and slides its child in on first build.
class FadeSlide extends StatelessWidget {
  const FadeSlide({super.key, required this.child, this.index = 0});
  final Widget child;
  final int index;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 350 + (index > 5 ? 5 : index) * 70),
      curve: Curves.easeOutCubic,
      builder: (context, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, 18 * (1 - v)), child: child),
      ),
      child: child,
    );
  }
}
