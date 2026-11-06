import 'package:flutter/material.dart';

import 'detail.dart';
import 'models.dart';
import 'theme.dart';
import 'widgets.dart';

// ---------------------------------------------------------------- Home

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onSearch});
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final featured = [...allRooms]..sort((a, b) => b.rating.compareTo(a.rating));
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
        children: [
          const _OfflineBanner(),
          ListenableBuilder(
            listenable: AppState.instance,
            builder: (context, _) => Text('Hello, ${AppState.instance.userName.split(' ').first}', style: tSmall.copyWith(fontSize: 15)),
          ),
          const SizedBox(height: 4),
          const Text('Find your perfect stay', style: tH1),
          const SizedBox(height: 20),
          Panel(
            onTap: onSearch,
            radius: 18,
            child: const Row(children: [
              Icon(Icons.search, color: C.muted),
              SizedBox(width: 12),
              Expanded(child: Text('Where do you want to stay?', style: TextStyle(color: C.muted, fontSize: 15))),
              Icon(Icons.tune_rounded, color: C.gold),
            ]),
          ),
          const SizedBox(height: 28),
          const Text('Featured stays', style: tH2),
          const SizedBox(height: 14),
          SizedBox(
            height: 280,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              itemCount: featured.length < 6 ? featured.length : 6,
              separatorBuilder: (context, i) => const SizedBox(width: 14),
              itemBuilder: (context, i) => _FeaturedCard(featured[i]),
            ),
          ),
          const SizedBox(height: 28),
          const Text('Popular in London', style: tH2),
          const SizedBox(height: 14),
          for (final (i, r) in allRooms.indexed)
            FadeSlide(index: i, child: RoomCard(r, heroPrefix: 'home')),
        ],
      ),
    );
  }
}

class _FeaturedCard extends StatelessWidget {
  const _FeaturedCard(this.room);
  final Room room;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 232,
      child: Panel(
        padding: EdgeInsets.zero,
        onTap: () => openRoom(context, room, 'feat'),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Image takes whatever height the text leaves, so the card never overflows.
          Expanded(
            child: Stack(fit: StackFit.expand, children: [
              Hero(tag: 'feat-${room.id}', child: NetImage(room.images.first)),
              Positioned(right: 10, top: 10, child: FavButton(room.id, size: 32)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(room.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: tTitle),
              const SizedBox(height: 4),
              Text('${room.hotel.name} · ${room.city}', maxLines: 1, overflow: TextOverflow.ellipsis, style: tSmall),
              const SizedBox(height: 8),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                RatingText(room.rating),
                const SizedBox(width: 8),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text.rich(TextSpan(children: [
                      TextSpan(text: money(room.price), style: tPrice.copyWith(fontSize: 17)),
                      const TextSpan(text: ' / night', style: tSmall),
                    ])),
                  ),
                ),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

// ---------------------------------------------------------------- Card

class RoomCard extends StatelessWidget {
  const RoomCard(this.room, {super.key, required this.heroPrefix});
  final Room room;
  final String heroPrefix;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Panel(
        padding: EdgeInsets.zero,
        onTap: () => openRoom(context, room, heroPrefix),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Stack(children: [
            AspectRatio(
              aspectRatio: 16 / 10,
              child: Hero(tag: '$heroPrefix-${room.id}', child: NetImage(room.images.first)),
            ),
            Positioned(right: 12, bottom: 12, child: FavButton(room.id)),
          ]),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(room.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: tTitle.copyWith(fontSize: 18)),
                  const SizedBox(height: 4),
                  Text(room.type, style: tSmall),
                  const SizedBox(height: 8),
                  Row(children: [
                    const Icon(Icons.location_on_outlined, size: 17, color: C.muted),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text('${room.hotel.name}, ${room.city}',
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: tSmall),
                    ),
                  ]),
                ]),
              ),
              const SizedBox(width: 12),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text.rich(TextSpan(children: [
                  TextSpan(text: money(room.price), style: tPrice),
                  const TextSpan(text: ' / night', style: tSmall),
                ])),
                const SizedBox(height: 10),
                RatingText(room.rating),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

// ---------------------------------------------------------------- Explore

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});
  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  static const _sorts = ['Recommended', 'Price: low to high', 'Top rated'];

  String _query = '';
  String _category = 'All';
  double _maxPrice = 400;
  String _sort = _sorts.first;
  DateTimeRange? _range;
  Set<String>? _freeIds; // rooms available for _range (server-checked)

  List<Room> get _results {
    final q = _query.toLowerCase();
    final list = allRooms.where((r) {
      final text = '${r.title} ${r.hotel.name} ${r.city} ${r.type}'.toLowerCase();
      return (_category == 'All' || r.type == _category) &&
          r.price <= _maxPrice &&
          text.contains(q) &&
          (_freeIds == null || _freeIds!.contains(r.id));
    }).toList();
    if (_sort == _sorts[1]) list.sort((a, b) => a.price.compareTo(b.price));
    if (_sort == _sorts[2]) list.sort((a, b) => b.rating.compareTo(a.rating));
    return list;
  }

  Future<void> _pickRange() async {
    final n = DateTime.now();
    final today = DateTime(n.year, n.month, n.day);
    final r = await showDateRangePicker(
      context: context,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
      initialDateRange: _range,
      helpText: 'When are you staying?',
      saveText: 'Done',
    );
    if (r == null) return;
    final end = nightsBetween(r.start, r.end) < 1 ? r.start.add(const Duration(days: 1)) : r.end;
    final ids = await AppState.instance.availableRoomIds(r.start, end);
    if (!mounted) return;
    setState(() {
      _range = DateTimeRange(start: r.start, end: end);
      _freeIds = ids;
    });
  }

  void _openFilters() {
    var price = _maxPrice;
    var sort = _sort;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Container(
          padding: EdgeInsets.fromLTRB(24, 12, 24, 24 + MediaQuery.paddingOf(ctx).bottom),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: C.line, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 20),
            const Text('Filters', style: tH2),
            const SizedBox(height: 22),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Max price per night', style: tTitle),
              Text(money(price), style: tPrice.copyWith(fontSize: 17)),
            ]),
            Slider(
              value: price,
              min: 50,
              max: 400,
              divisions: 7,
              activeColor: C.gold,
              onChanged: (v) => setSheet(() => price = v),
            ),
            const SizedBox(height: 12),
            const Text('Sort by', style: tTitle),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final o in _sorts)
                ChoiceChip(
                  label: Text(o),
                  selected: sort == o,
                  showCheckmark: false,
                  selectedColor: C.gold,
                  backgroundColor: C.bg,
                  side: BorderSide.none,
                  labelStyle: TextStyle(color: sort == o ? Colors.white : C.ink),
                  onSelected: (_) => setSheet(() => sort = o),
                ),
            ]),
            const SizedBox(height: 24),
            Row(children: [
              TextButton(
                onPressed: () => setSheet(() {
                  price = 400;
                  sort = _sorts.first;
                }),
                child: const Text('Reset', style: TextStyle(color: C.muted)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: PrimaryButton('Show results', onPressed: () {
                  setState(() {
                    _maxPrice = price;
                    _sort = sort;
                  });
                  Navigator.pop(ctx);
                }),
              ),
            ]),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final results = _results;
    final filtered = _maxPrice < 400 || _sort != _sorts.first;
    return SafeArea(
      bottom: false,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const PageHeader('Explore'),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
          child: Row(children: [
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), boxShadow: softShadow),
                child: TextField(
                  onChanged: (v) => setState(() => _query = v.trim()),
                  textInputAction: TextInputAction.search,
                  decoration: fieldDecoration('Search', icon: Icons.search),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Stack(clipBehavior: Clip.none, children: [
              CircleBtn(Icons.tune_rounded, onTap: _openFilters, size: 48, color: C.gold, iconColor: Colors.white),
              if (filtered)
                Positioned(
                  right: 0,
                  top: 0,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: C.pink,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
            ]),
          ]),
        ),
        if (AppState.instance.online)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Row(children: [
              GestureDetector(
                onTap: _pickRange,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: _range == null ? Colors.white : C.goldSoft,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: softShadow,
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.calendar_month_outlined, size: 18, color: C.gold),
                    const SizedBox(width: 8),
                    Text(
                      _range == null ? 'Any dates' : '${fmtDate(_range!.start)} – ${fmtDate(_range!.end)}',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                    ),
                  ]),
                ),
              ),
              if (_range != null)
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 20, color: C.muted),
                  onPressed: () => setState(() {
                    _range = null;
                    _freeIds = null;
                  }),
                ),
            ]),
          ),
        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: roomTypes.length + 1,
            separatorBuilder: (context, i) => const SizedBox(width: 10),
            itemBuilder: (context, i) {
              final label = i == 0 ? 'All' : roomTypes[i - 1];
              final selected = _category == label;
              return GestureDetector(
                onTap: () => setState(() => _category = label),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  decoration: BoxDecoration(
                    color: selected ? C.gold : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: softShadow,
                  ),
                  child: Text(label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: selected ? Colors.white : C.ink,
                      )),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: results.isEmpty
              ? const EmptyState(Icons.search_off_rounded, 'No rooms found', 'Try a different search or adjust your filters.')
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 110),
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  itemCount: results.length,
                  itemBuilder: (context, i) => FadeSlide(
                    key: ValueKey(results[i].id),
                    index: i,
                    child: RoomCard(results[i], heroPrefix: 'explore'),
                  ),
                ),
        ),
      ]),
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.instance,
      builder: (context, _) => AppState.instance.online
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Panel(
                radius: 14,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                onTap: () => AppState.instance.bootstrap(),
                child: const Row(children: [
                  Icon(Icons.cloud_off_outlined, color: C.gold, size: 20),
                  SizedBox(width: 10),
                  Expanded(child: Text('Offline demo mode. Tap to retry the server.', style: TextStyle(fontSize: 13, color: C.ink))),
                ]),
              ),
            ),
    );
  }
}
