import 'dart:math';

import 'package:flutter/material.dart';

import 'account.dart';
import 'api.dart';
import 'auth.dart';
import 'models.dart';
import 'theme.dart';
import 'widgets.dart';

class BookingDraft {
  const BookingDraft(this.room, this.checkIn, this.checkOut, this.adults, this.children, this.rooms, this.quote);
  final Room room;
  final DateTime checkIn, checkOut;
  final int adults, children, rooms;

  /// The server's price for this stay; null in offline demo mode.
  final Quote? quote;
  int get nights => nightsBetween(checkIn, checkOut);

  /// Room price only. Used offline, where taxes and fees are unknown.
  double get roomSubtotal => room.price * nights * rooms;
}

Widget _priceRow(String label, String value, {bool bold = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(label, style: bold ? tTitle : tSmall.copyWith(fontSize: 14)),
        Text(value, style: bold ? tPrice : const TextStyle(fontSize: 14, color: C.ink)),
      ]),
    );

Widget _label(String t) => Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 10),
      child: Text(t, style: tTitle),
    );

// ------------------------------------------------------- Step 1: stay

class BookingScreen extends StatefulWidget {
  const BookingScreen(this.room, {super.key});
  final Room room;
  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  late DateTime _in, _out;
  late int _adults;
  int _children = 0, _rooms = 1;
  int? _avail; // free rooms for the chosen dates (null = unknown/offline)
  Quote? _quote; // server price for the chosen dates and rooms (null = loading, failed or offline)
  bool _quoteLoading = false;
  String? _quoteError;
  int _quoteRequest = 0;

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    _in = DateTime(n.year, n.month, n.day + 1);
    _out = DateTime(n.year, n.month, n.day + 3);
    _adults = min(2, widget.room.maxGuests);
    _checkAvail();
    _quoteLoading = _online;
    _fetchQuote();
  }

  bool get _online => AppState.instance.online;

  /// Clears the old price and asks the server for a new one.
  void _loadQuote() {
    setState(() {
      _quote = null;
      _quoteError = null;
      _quoteLoading = _online;
    });
    _fetchQuote();
  }

  /// Only the latest request is kept, so quick changes to dates or rooms
  /// never show the price of an earlier choice.
  Future<void> _fetchQuote() async {
    final id = ++_quoteRequest;
    if (!_online) return;
    try {
      final q = await AppState.instance.quote(widget.room.id, _in, _out, _rooms);
      if (!mounted || id != _quoteRequest) return;
      setState(() {
        _quote = q;
        _quoteLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted || id != _quoteRequest) return;
      setState(() {
        _quoteError = e.message;
        _quoteLoading = false;
      });
    }
  }

  int get _guests => _adults + _children;
  int get _capacity => widget.room.maxGuests * _rooms;

  Future<void> _pickDates() async {
    final n = DateTime.now();
    final today = DateTime(n.year, n.month, n.day);
    final r = await showDateRangePicker(
      context: context,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
      initialDateRange: DateTimeRange(start: _in, end: _out),
      helpText: 'Select your stay',
      saveText: 'Done',
    );
    if (r == null) return;
    setState(() {
      _in = r.start;
      _out = nightsBetween(r.start, r.end) < 1 ? r.start.add(const Duration(days: 1)) : r.end;
      _avail = null;
    });
    _checkAvail();
    _loadQuote();
  }

  Future<void> _checkAvail() async {
    final ci = _in, co = _out;
    final a = await AppState.instance.availability(widget.room.id, ci, co);
    if (!mounted || ci != _in || co != _out) return;
    setState(() => _avail = a);
  }

  @override
  Widget build(BuildContext context) {
    final room = widget.room;
    final draft = BookingDraft(room, _in, _out, _adults, _children, _rooms, _quote);
    final q = _quote;
    // Online, the guest only continues once they have seen the server's price.
    final priced = !_online || q != null;
    final blocked = (_avail != null && _avail! < _rooms) || !priced;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          const PageHeader('Your stay', back: true),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Panel(
                  padding: const EdgeInsets.all(12),
                  child: Row(children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox(width: 72, height: 72, child: NetImage(room.images.first)),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(room.title, style: tTitle, maxLines: 1, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 3),
                        Text('${room.hotel.name} · ${room.city}', style: tSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 6),
                        RatingText(room.rating, reviews: room.reviews),
                      ]),
                    ),
                  ]),
                ),
                _label('Dates'),
                Panel(
                  onTap: _pickDates,
                  child: Row(children: [
                    Expanded(child: _dateCell('Check-in', _in)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(color: C.goldSoft, borderRadius: BorderRadius.circular(20)),
                      child: Text('${draft.nights} night${draft.nights > 1 ? 's' : ''}',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: C.goldText)),
                    ),
                    Expanded(child: _dateCell('Check-out', _out, end: true)),
                  ]),
                ),
                _label('Guests'),
                Panel(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: Column(children: [
                    _Counter('Adults', 'Age 13+', _adults,
                        min: 1, canAdd: _guests < _capacity, onChanged: (v) => setState(() => _adults = v)),
                    const Divider(height: 1, color: C.line),
                    _Counter('Children', 'Age 0–12', _children,
                        min: 0, canAdd: _guests < _capacity && _children < 4, onChanged: (v) => setState(() => _children = v)),
                    const Divider(height: 1, color: C.line),
                    _Counter('Rooms', '${room.maxGuests} guest${room.maxGuests > 1 ? 's' : ''} per room', _rooms,
                        min: 1,
                        canAdd: _rooms < 4,
                        onChanged: (v) {
                          setState(() {
                            _rooms = v;
                            // keep guest count within the new capacity
                            while (_guests > room.maxGuests * _rooms && _children > 0) {
                              _children--;
                            }
                            while (_guests > room.maxGuests * _rooms && _adults > 1) {
                              _adults--;
                            }
                          });
                          _loadQuote();
                        }),
                  ]),
                ),
                if (_guests >= _capacity)
                  Padding(
                    padding: const EdgeInsets.only(top: 8, left: 4),
                    child: Text('Maximum capacity for this room reached.', style: tSmall.copyWith(color: C.goldText)),
                  ),
                if (_avail != null && _avail! < _rooms)
                  Padding(
                    padding: const EdgeInsets.only(top: 10, left: 4),
                    child: Text(
                      _avail == 0
                          ? 'Sold out for these dates. Try different dates.'
                          : 'Only $_avail room${_avail == 1 ? '' : 's'} left for these dates.',
                      style: tSmall.copyWith(color: C.pink),
                    ),
                  ),
                _label('Price details'),
                Panel(child: _priceDetails(draft)),
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: PrimaryButton(
                q != null
                    ? 'Continue · ${money(q.total, cents: true)}'
                    : _online
                        ? 'Continue'
                        : 'Continue · ${money(draft.roomSubtotal, cents: true)}',
                onPressed: blocked
                    ? null
                    : () async {
                        if (!await ensureLoggedIn(context)) return;
                        if (!context.mounted) return;
                        Navigator.of(context).push(fadeRoute(GuestDetailsScreen(draft)));
                      }),
          ),
        ]),
      ),
    );
  }

  Widget _priceDetails(BookingDraft d) {
    final q = _quote;
    String stayLabel(double nightly, int nights, int rooms) =>
        '${money(nightly)} × $nights night${nights > 1 ? 's' : ''}${rooms > 1 ? ' × $rooms rooms' : ''}';

    if (q != null) {
      final pct = (q.taxRate * 1000).round() / 10; // e.g. 0.1 -> 10.0, 0.125 -> 12.5
      final pctText = pct % 1 == 0 ? pct.toStringAsFixed(0) : pct.toStringAsFixed(1);
      return Column(children: [
        _priceRow(stayLabel(q.nightlyPrice, q.nights, q.rooms), money(q.subtotal, cents: true)),
        _priceRow('Taxes ($pctText%)', money(q.taxes, cents: true)),
        _priceRow('Service fee', money(q.serviceFee, cents: true)),
        const Divider(height: 22, color: C.line),
        _priceRow('Total', money(q.total, cents: true), bold: true),
      ]);
    }
    if (_quoteLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 14),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: C.gold)),
          SizedBox(width: 12),
          Text('Getting the latest price…', style: tSmall),
        ]),
      );
    }
    if (_quoteError != null) {
      return Column(children: [
        Text(_quoteError!, style: tSmall.copyWith(color: C.pink), textAlign: TextAlign.center),
        TextButton(onPressed: _loadQuote, child: const Text('Try again', style: TextStyle(color: C.goldText))),
      ]);
    }
    // Offline demo: only the server knows taxes and fees.
    return Column(children: [
      _priceRow(stayLabel(d.room.price, d.nights, d.rooms), money(d.roomSubtotal, cents: true)),
      _priceRow('Taxes & fees', 'Shown when online'),
      const Divider(height: 22, color: C.line),
      _priceRow('Total before taxes & fees', money(d.roomSubtotal, cents: true), bold: true),
    ]);
  }

  Widget _dateCell(String label, DateTime d, {bool end = false}) => Column(
        crossAxisAlignment: end ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Text(label, style: tSmall),
          const SizedBox(height: 4),
          Text(fmtDate(d), style: tTitle),
          Text(d.year.toString(), style: tSmall),
        ],
      );
}

class _Counter extends StatelessWidget {
  const _Counter(this.title, this.sub, this.value, {required this.min, required this.canAdd, required this.onChanged});
  final String title, sub;
  final int value, min;
  final bool canAdd;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget btn(IconData i, bool enabled, VoidCallback f) => GestureDetector(
          onTap: enabled ? f : null,
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: enabled ? C.goldSoft : C.bg,
            ),
            child: Icon(i, size: 18, color: enabled ? C.gold : const Color(0xFFCFCFD4)),
          ),
        );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: tTitle),
            Text(sub, style: tSmall),
          ]),
        ),
        btn(Icons.remove, value > min, () => onChanged(value - 1)),
        SizedBox(width: 40, child: Center(child: Text('$value', style: tTitle))),
        btn(Icons.add, canAdd, () => onChanged(value + 1)),
      ]),
    );
  }
}

// ------------------------------------------------------- Step 2: details

class GuestDetailsScreen extends StatefulWidget {
  const GuestDetailsScreen(this.draft, {super.key});
  final BookingDraft draft;
  @override
  State<GuestDetailsScreen> createState() => _GuestDetailsScreenState();
}

class _GuestDetailsScreenState extends State<GuestDetailsScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(text: AppState.instance.account?.name ?? '');
  final _email = TextEditingController(text: AppState.instance.account?.email ?? '');
  final _phone = TextEditingController(text: AppState.instance.phone);
  final _notes = TextEditingController();
  String _pay = 'card';
  bool _loading = false;

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _confirm() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    final d = widget.draft;
    try {
      final booking = await AppState.instance.createBooking(
        room: d.room,
        checkIn: d.checkIn,
        checkOut: d.checkOut,
        adults: d.adults,
        children: d.children,
        rooms: d.rooms,
        name: _name.text.trim(),
        email: _email.text.trim(),
        phone: _phone.text.trim(),
        notes: _notes.text.trim(),
        payment: _pay,
      );
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(fadeRoute(ConfirmationScreen(booking)), (route) => route.isFirst);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      toast(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.draft;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          const PageHeader('Guest details', back: true),
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Form(
                key: _form,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                      '${fmtDate(d.checkIn)} – ${fmtDate(d.checkOut)} · ${d.adults + d.children} guest${d.adults + d.children > 1 ? 's' : ''}',
                      style: tSmall),
                  _label('Contact'),
                  TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: fieldDecoration('Full name', icon: Icons.person_outline),
                    validator: (v) => (v == null || v.trim().length < 2) ? 'Please enter your name' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    decoration: fieldDecoration('Email address', icon: Icons.mail_outline),
                    validator: (v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v?.trim() ?? '') ? null : 'Enter a valid email',
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    decoration: fieldDecoration('Phone number', icon: Icons.phone_outlined),
                    validator: (v) => (v ?? '').replaceAll(RegExp(r'\D'), '').length < 7 ? 'Enter a valid phone number' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _notes,
                    maxLines: 3,
                    decoration: fieldDecoration('Special requests (optional)'),
                  ),
                  _label('Payment method'),
                  _PayTile(
                    icon: Icons.credit_card,
                    title: 'Credit / debit card',
                    sub: 'Demo card •••• 4242',
                    selected: _pay == 'card',
                    onTap: () => setState(() => _pay = 'card'),
                  ),
                  const SizedBox(height: 10),
                  _PayTile(
                    icon: Icons.storefront_outlined,
                    title: 'Pay at hotel',
                    sub: 'Settle the bill when you check in',
                    selected: _pay == 'hotel',
                    onTap: () => setState(() => _pay = 'hotel'),
                  ),
                  _label('Summary'),
                  Panel(
                    child: Column(children: [
                      _priceRow('${d.room.title} · ${d.nights} night${d.nights > 1 ? 's' : ''}',
                          money(d.quote?.subtotal ?? d.roomSubtotal, cents: true)),
                      _priceRow('Taxes & fees',
                          d.quote == null ? 'Shown when online' : money(d.quote!.taxes + d.quote!.serviceFee, cents: true)),
                      const Divider(height: 22, color: C.line),
                      _priceRow(d.quote == null ? 'Total before taxes & fees' : 'Total',
                          money(d.quote?.total ?? d.roomSubtotal, cents: true),
                          bold: true),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: PrimaryButton('Confirm booking', loading: _loading, onPressed: _confirm),
          ),
        ]),
      ),
    );
  }
}

class _PayTile extends StatelessWidget {
  const _PayTile({required this.icon, required this.title, required this.sub, required this.selected, required this.onTap});
  final IconData icon;
  final String title, sub;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? C.gold : Colors.transparent, width: 1.5),
          boxShadow: softShadow,
        ),
        child: Row(children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: C.goldSoft, borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: C.goldText, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: tTitle.copyWith(fontSize: 15)),
              Text(sub, style: tSmall),
            ]),
          ),
          Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off, color: selected ? C.gold : const Color(0xFFCFCFD4)),
        ]),
      ),
    );
  }
}

// ------------------------------------------------------- Step 3: confirmation

class ConfirmationScreen extends StatelessWidget {
  const ConfirmationScreen(this.booking, {super.key});
  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final b = booking;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 36, 20, 20),
              child: Column(children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 800),
                  curve: Curves.elasticOut,
                  builder: (context, v, child) => Transform.scale(scale: v, child: child),
                  child: Container(
                    width: 92,
                    height: 92,
                    decoration: const BoxDecoration(color: C.green, shape: BoxShape.circle),
                    child: const Icon(Icons.check_rounded, color: Colors.white, size: 54),
                  ),
                ),
                const SizedBox(height: 22),
                const Text('Booking confirmed!', style: tH1),
                const SizedBox(height: 8),
                Text('A confirmation has been sent to ${b.guestName.split(' ').first}.\nHave a wonderful stay.',
                    textAlign: TextAlign.center, style: tBody),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(color: C.goldSoft, borderRadius: BorderRadius.circular(20)),
                  child: Text('Reference  ${b.ref}',
                      style: const TextStyle(color: C.goldText, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
                ),
                const SizedBox(height: 26),
                Panel(
                  padding: const EdgeInsets.all(16),
                  child: Column(children: [
                    Row(children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: SizedBox(width: 64, height: 64, child: NetImage(b.room.images.first)),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(b.room.title, style: tTitle),
                          const SizedBox(height: 3),
                          Text('${b.room.hotel.name} · ${b.room.city}', style: tSmall),
                        ]),
                      ),
                    ]),
                    const Divider(height: 28, color: C.line),
                    _priceRow('Check-in', fmtLong(b.checkIn)),
                    _priceRow('Check-out', fmtLong(b.checkOut)),
                    _priceRow('Guests', '${b.guests} · ${b.rooms} room${b.rooms > 1 ? 's' : ''}'),
                    _priceRow('Nights', '${b.nights}'),
                    const Divider(height: 22, color: C.line),
                    _priceRow('Total', money(b.total, cents: true), bold: true),
                  ]),
                ),
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              PrimaryButton('View my bookings', onPressed: () => Navigator.of(context).pushReplacement(fadeRoute(const BookingsScreen()))),
              TextButton(
                onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
                child: const Text('Back to home', style: TextStyle(color: C.muted, fontSize: 15)),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
