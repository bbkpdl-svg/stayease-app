import 'dart:math';

import 'package:flutter/material.dart';

import 'booking.dart';
import 'models.dart';
import 'theme.dart';
import 'widgets.dart';

void openRoom(BuildContext context, Room room, [String? heroTag]) {
  Navigator.of(context).push(fadeRoute(RoomDetailScreen(room, heroTag: heroTag != null ? '$heroTag-${room.id}' : null)));
}

class RoomDetailScreen extends StatefulWidget {
  const RoomDetailScreen(this.room, {super.key, this.heroTag});
  final Room room;
  final String? heroTag;
  @override
  State<RoomDetailScreen> createState() => _RoomDetailScreenState();
}

class _RoomDetailScreenState extends State<RoomDetailScreen> {
  final _pc = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.room;
    final h = MediaQuery.sizeOf(context).height;
    final imgH = (h * 0.42).clamp(250.0, 400.0);
    final top = MediaQuery.paddingOf(context).top;

    return Scaffold(
      // StackFit.expand makes the Stack fill the screen, so the sheet below
      // the image (Positioned to bottom: 0) gets the full remaining height.
      body: Stack(fit: StackFit.expand, children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: imgH + 40,
          child: PageView.builder(
            controller: _pc,
            itemCount: r.images.length,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (context, i) =>
                (i == 0 && widget.heroTag != null) ? Hero(tag: widget.heroTag!, child: NetImage(r.images[i])) : NetImage(r.images[i]),
          ),
        ),
        Positioned(
          top: imgH,
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            decoration: const BoxDecoration(
              color: C.bg,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
                  child: _content(r),
                ),
              ),
              _bottomBar(context, r),
            ]),
          ),
        ),
        Positioned(
            top: top + 8, left: 16, child: CircleBtn(Icons.chevron_left, label: 'Back', onTap: () => Navigator.of(context).maybePop())),
        Positioned(
          top: imgH - 22,
          left: 0,
          right: 0,
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < r.images.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == _page ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: i == _page ? C.gold : Colors.white70,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
          ]),
        ),
        Positioned(top: imgH - 22, right: 24, child: FavButton(r.id, size: 44)),
      ]),
    );
  }

  Widget _content(Room r) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(r.title, style: tH2.copyWith(fontSize: 22)),
            const SizedBox(height: 6),
            Row(children: [
              const Icon(Icons.location_on_outlined, size: 16, color: C.muted),
              const SizedBox(width: 4),
              Flexible(child: Text('${r.hotel.name}, ${r.city}', style: tSmall, overflow: TextOverflow.ellipsis)),
            ]),
          ]),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(money(r.price), style: tPrice.copyWith(fontSize: 22)),
          const SizedBox(height: 4),
          const Text('per night', style: tSmall),
        ]),
      ]),
      const SizedBox(height: 18),
      Panel(
        radius: 18,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.star_rounded, size: 20, color: Color(0xFFFFC94D)),
              const SizedBox(width: 6),
              Text(r.rating.toStringAsFixed(1), style: tTitle),
            ]),
            const SizedBox(height: 2),
            Text('${r.reviews} reviews', style: tSmall),
          ]),
          const Spacer(),
          _AvatarStack(extra: max(0, r.reviews - 4)),
        ]),
      ),
      const SizedBox(height: 24),
      const Text('What they offer', style: tTitle),
      const SizedBox(height: 12),
      SizedBox(
        height: 92,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: r.amenities.length,
          separatorBuilder: (context, i) => const SizedBox(width: 12),
          itemBuilder: (context, i) {
            final a = r.amenities[i];
            return SizedBox(
              width: 92,
              child: Panel(
                radius: 16,
                padding: const EdgeInsets.all(8),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(amenityIcons[a] ?? Icons.check_circle_outline, color: C.muted, size: 26),
                  const SizedBox(height: 8),
                  Text(a, style: tSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                ]),
              ),
            );
          },
        ),
      ),
      const SizedBox(height: 24),
      Wrap(spacing: 10, runSpacing: 10, children: [
        _InfoChip(Icons.people_outline, 'Up to ${r.maxGuests} guest${r.maxGuests > 1 ? 's' : ''}'),
        const _InfoChip(Icons.event_available_outlined, 'Free cancellation'),
        _InfoChip(Icons.bed_outlined, r.type),
      ]),
      const SizedBox(height: 24),
      const Text('Description', style: tTitle),
      const SizedBox(height: 8),
      Text(r.description, style: tBody),
      const SizedBox(height: 8),
    ]);
  }

  Widget _bottomBar(BuildContext context, Room r) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: Row(children: [
          CircleBtn(
            Icons.phone_outlined,
            size: 54,
            color: C.green,
            iconColor: C.ink,
            label: 'Call the hotel',
            onTap: () => toast(context, 'Calling ${r.hotel.name}… (demo)'),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: PrimaryButton('Book Now', onPressed: () => Navigator.of(context).push(fadeRoute(BookingScreen(r)))),
          ),
        ]),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip(this.icon, this.label);
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: C.goldSoft, borderRadius: BorderRadius.circular(12)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 16, color: C.goldText),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 13, color: C.ink)),
      ]),
    );
  }
}

class _AvatarStack extends StatelessWidget {
  const _AvatarStack({required this.extra});
  final int extra;

  static const _colors = [Color(0xFFE6B566), Color(0xFF7FB7E6), Color(0xFFF08FA0), Color(0xFF9AD6A5)];
  static const _initials = ['A', 'M', 'S', 'K'];

  Widget _circle(Color color, Widget child) => Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
        child: child,
      );

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 22.0 * 3 + 32 + (extra > 0 ? 40 : 0),
      height: 32,
      child: Stack(children: [
        for (var i = 0; i < 4; i++)
          Positioned(
            left: i * 22.0,
            child: _circle(
                _colors[i], Text(_initials[i], style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600))),
          ),
        if (extra > 0)
          Positioned(
            left: 22.0 * 3 + 38,
            child: _circle(const Color(0xFFF1F1F3), Text('+$extra', style: const TextStyle(fontSize: 11, color: C.muted))),
          ),
      ]),
    );
  }
}
