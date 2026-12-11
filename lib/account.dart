import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'auth.dart';
import 'detail.dart';
import 'explore.dart';
import 'models.dart';
import 'theme.dart';
import 'widgets.dart';

// ---------------------------------------------------------------- Nearby

class NearbyScreen extends StatelessWidget {
  const NearbyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final list = hotels.where((h) => h.rooms.isNotEmpty).toList();
    return SafeArea(
      bottom: false,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const PageHeader('Nearby'),
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 10, 20, 0),
          child: Row(children: [
            Icon(Icons.location_on, size: 24, color: C.ink),
            SizedBox(width: 8),
            Text('Nearby Hotels', style: tH2),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
          child: Text('${list.length} hotels found near you', style: tSmall.copyWith(fontSize: 14, color: C.ink)),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 110),
            itemCount: list.length,
            itemBuilder: (context, i) {
              final h = list[i];
              final featured = h.rooms.first;
              return FadeSlide(
                index: i,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Panel(
                    radius: 18,
                    padding: const EdgeInsets.all(10),
                    onTap: () => openRoom(context, featured),
                    child: Row(children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: SizedBox(width: 88, height: 88, child: NetImage(h.image)),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(h.name, style: tTitle.copyWith(fontSize: 17)),
                          const SizedBox(height: 8),
                          RatingText(h.rating, reviews: h.reviews),
                          const SizedBox(height: 6),
                          Row(children: [
                            const Icon(Icons.location_on_outlined, size: 16, color: C.muted),
                            const SizedBox(width: 4),
                            Text(h.city, style: tSmall),
                          ]),
                        ]),
                      ),
                      FavButton(featured.id, size: 36),
                    ]),
                  ),
                ),
              );
            },
          ),
        ),
      ]),
    );
  }
}

// ---------------------------------------------------------------- Settings

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _editName(BuildContext context) async {
    final c = TextEditingController(text: AppState.instance.userName);
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit name'),
        content: TextField(controller: c, autofocus: true, decoration: fieldDecoration('Full name')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: C.gold, foregroundColor: C.ink),
            onPressed: () => Navigator.pop(ctx, c.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty) return;
    try {
      await AppState.instance.setName(name);
    } on ApiException catch (e) {
      if (context.mounted) toast(context, e.message);
    }
  }

  Future<void> _logOut(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out?'),
        content: Text(AppState.instance.account != null
            ? 'You will need to log in again to book.'
            : 'This will reset your bookings and favorites on this device.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: C.gold, foregroundColor: C.ink),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (ok == true) {
      AppState.instance.logout();
      if (context.mounted) toast(context, 'Logged out');
    }
  }

  Future<void> _deleteAccount(BuildContext context) async {
    final pw = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete account?'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('This permanently deletes your account, your bookings and your favourites. It cannot be undone.'),
          const SizedBox(height: 16),
          TextField(controller: pw, obscureText: true, autofocus: true, decoration: fieldDecoration('Enter your password')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep account')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: C.pink),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await AppState.instance.deleteAccount(pw.text);
      if (context.mounted) toast(context, 'Your account has been deleted');
    } on ApiException catch (e) {
      if (context.mounted) toast(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListenableBuilder(
        listenable: AppState.instance,
        builder: (context, _) {
          final s = AppState.instance;
          return ListView(
            padding: const EdgeInsets.only(bottom: 110),
            children: [
              PageHeader('Setting', trailing: CircleBtn(Icons.edit_outlined, label: 'Edit name', onTap: () => _editName(context))),
              const SizedBox(height: 16),
              Center(
                child: CircleAvatar(
                  radius: 44,
                  backgroundColor: C.gold,
                  child: Text(s.userName.isEmpty ? '?' : s.userName[0].toUpperCase(),
                      style: const TextStyle(fontSize: 34, color: C.ink, fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(height: 14),
              Center(child: Text(s.userName, style: tH2)),
              const SizedBox(height: 4),
              Center(
                  child: Text(s.account?.email ?? (s.online ? 'Log in to manage your trips' : 'Offline mode'),
                      style: tSmall.copyWith(fontSize: 14))),
              const SizedBox(height: 28),
              _Tile(Icons.settings, const Color(0xFFF5B38A), 'General Setting',
                  onTap: () => Navigator.of(context).push(fadeRoute(const SwitchSettingsPage('General Setting', {
                        'Push notifications': true,
                        'Price drop alerts': true,
                        'Email receipts': false,
                      })))),
              _Tile(Icons.bookmark_border, const Color(0xFF4A9BEB), 'Bookings',
                  badge: s.bookings.where((b) => !b.cancelled).length, onTap: () => Navigator.of(context).push(fadeRoute(const BookingsScreen()))),
              _Tile(Icons.favorite, C.pink, 'Favorites',
                  badge: s.favoriteRooms.length, onTap: () => Navigator.of(context).push(fadeRoute(const FavoritesScreen()))),
              _Tile(Icons.shield_outlined, const Color(0xFF7ED39A), 'Privacy',
                  onTap: () => Navigator.of(context).push(fadeRoute(const SwitchSettingsPage('Privacy', {
                        'Share usage data': false,
                        'Personalised offers': true,
                        'Show profile to hosts': true,
                      })))),
              if (s.online && s.account == null)
                _Tile(Icons.login, C.goldText, 'Log In / Sign Up', onTap: () => Navigator.of(context).push(fadeRoute(const AuthScreen())))
              else
                _Tile(Icons.logout, C.muted, 'Log Out', onTap: () => _logOut(context)),
              if (s.online && s.account != null)
                _Tile(Icons.delete_forever_outlined, C.pink, 'Delete account', onTap: () => _deleteAccount(context)),
            ],
          );
        },
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile(this.icon, this.color, this.label, {required this.onTap, this.badge = 0});
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
      child: Panel(
        radius: 20,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        onTap: onTap,
        child: Row(children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: softShadow),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 16),
          Expanded(child: Text(label, style: const TextStyle(fontSize: 16, color: C.ink))),
          if (badge > 0)
            Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(color: C.goldSoft, borderRadius: BorderRadius.circular(12)),
              child: Text('$badge', style: const TextStyle(color: C.goldText, fontWeight: FontWeight.w600, fontSize: 13)),
            ),
          const Icon(Icons.chevron_right, color: C.muted),
        ]),
      ),
    );
  }
}

/// Storage key for one switch, e.g. `settings.Privacy.Share usage data`.
String switchSettingKey(String page, String label) => 'settings.$page.$label';

class SwitchSettingsPage extends StatefulWidget {
  const SwitchSettingsPage(this.title, this.items, {super.key});
  final String title;
  final Map<String, bool> items;
  @override
  State<SwitchSettingsPage> createState() => _SwitchPageState();
}

class _SwitchPageState extends State<SwitchSettingsPage> {
  // Starts from the defaults, then is replaced by any saved choices once loaded.
  late final Map<String, bool> _v = {...widget.items};
  SharedPreferences? _prefs;

  String _key(String label) => switchSettingKey(widget.title, label);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _prefs = prefs;
      for (final label in widget.items.keys) {
        _v[label] = prefs.getBool(_key(label)) ?? widget.items[label]!;
      }
    });
  }

  Future<void> _set(String label, bool value) async {
    setState(() => _v[label] = value);
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    await prefs.setBool(_key(label), value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          PageHeader(widget.title, back: true),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Panel(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Column(children: [
                for (final e in _v.entries)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(e.key, style: const TextStyle(fontSize: 15)),
                    value: e.value,
                    onChanged: (x) => _set(e.key, x),
                  ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

// ---------------------------------------------------------------- Bookings

class BookingsScreen extends StatefulWidget {
  const BookingsScreen({super.key});
  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> {
  @override
  void initState() {
    super.initState();
    // Always show the server's current view (bookings made or cancelled elsewhere).
    AppState.instance.refreshBookings();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          const PageHeader('My bookings', back: true),
          Expanded(
            child: RefreshIndicator(
              color: C.gold,
              onRefresh: AppState.instance.refreshBookings,
              child: ListenableBuilder(
                listenable: AppState.instance,
                builder: (context, _) {
                  final list = AppState.instance.bookings;
                  if (list.isEmpty) {
                    return ListView(children: const [
                      SizedBox(height: 120),
                      EmptyState(Icons.luggage_outlined, 'No bookings yet', 'Your upcoming stays will show up here.'),
                    ]);
                  }
                  return ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    itemCount: list.length,
                    itemBuilder: (context, i) => Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _BookingCard(list[i], key: ValueKey(list[i].ref)),
                    ),
                  );
                },
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _BookingCard extends StatefulWidget {
  const _BookingCard(this.b, {super.key});
  final Booking b;
  @override
  State<_BookingCard> createState() => _BookingCardState();
}

class _BookingCardState extends State<_BookingCard> {
  bool _busy = false;
  Booking get b => widget.b;

  Future<void> _cancel(BuildContext context) async {
    if (_busy) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel booking?'),
        content: Text('${b.room.title} · ${b.ref}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: C.pink),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cancel booking'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await AppState.instance.cancel(b.ref);
      if (context.mounted) toast(context, 'Booking ${b.ref} cancelled');
    } on ApiException catch (e) {
      if (context.mounted) toast(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (label, fg, bg) = b.cancelled
        ? ('Cancelled', C.pink, const Color(0xFFFDE8EC))
        : b.completed
            ? ('Completed', C.muted, C.bg)
            : b.inProgress
                ? ('Checked in', const Color(0xFF2F6FB5), const Color(0xFFE5F0FB))
                : ('Upcoming', const Color(0xFF3E9B52), const Color(0xFFE6F6E8));
    return Opacity(
      opacity: b.cancelled ? 0.6 : 1,
      child: Panel(
        padding: const EdgeInsets.all(14),
        child: Column(children: [
          Row(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(width: 78, height: 78, child: NetImage(b.room.images.first)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(b.room.title, style: tTitle, maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 3),
                Text('${b.room.hotel.name} · ${b.room.city}', style: tSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 6),
                Text('${fmtDate(b.checkIn)} – ${fmtDate(b.checkOut)}', style: const TextStyle(fontSize: 13, color: C.ink)),
              ]),
            ),
          ]),
          const Divider(height: 24, color: C.line),
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
              child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg)),
            ),
            const SizedBox(width: 10),
            Text(b.ref, style: tSmall),
            const Spacer(),
            Text(money(b.total, cents: true),
                style: tPrice.copyWith(
                  fontSize: 17,
                  decoration: b.cancelled ? TextDecoration.lineThrough : null,
                )),
          ]),
          if (b.canCancel) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 40,
              child: OutlinedButton(
                onPressed: _busy ? null : () => _cancel(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: C.pink,
                  side: const BorderSide(color: C.pink),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _busy
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: C.pink))
                    : const Text('Cancel booking'),
              ),
            ),
          ],
        ]),
      ),
    );
  }
}

// ---------------------------------------------------------------- Favorites

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          const PageHeader('Favorites', back: true),
          Expanded(
            child: ListenableBuilder(
              listenable: AppState.instance,
              builder: (context, _) {
                final list = AppState.instance.favoriteRooms;
                if (list.isEmpty) {
                  return const EmptyState(Icons.favorite_border, 'No favorites yet', 'Tap the heart on any room to save it here.');
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  itemCount: list.length,
                  itemBuilder: (context, i) => RoomCard(list[i], heroPrefix: 'fav'),
                );
              },
            ),
          ),
        ]),
      ),
    );
  }
}
