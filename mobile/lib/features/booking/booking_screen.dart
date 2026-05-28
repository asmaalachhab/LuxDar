import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import 'booking_repository.dart';

class BookingScreen extends ConsumerStatefulWidget {
  const BookingScreen({super.key, required this.propertyId});
  final String propertyId;

  @override
  ConsumerState<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends ConsumerState<BookingScreen> {
  DateTime _focused = DateTime.now();
  DateTime? _checkIn;
  DateTime? _checkOut;
  int _guests = 2;
  Map<String, dynamic>? _calendar;
  Map<String, dynamic>? _quote;
  bool _loading = true;
  bool _submitting = false;
  bool _requestMode = false;
  final Set<DateTime> _unavailable = {};
  final TextEditingController _notes = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadCalendar();
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _loadCalendar() async {
    try {
      final d = await ref.read(bookingRepositoryProvider).calendar(widget.propertyId);
      final unavailable = <DateTime>{};
      for (final r in (d['availability'] as List? ?? const [])) {
        if (r['is_available'] == false) {
          final dt = DateTime.parse(r['date'] as String);
          unavailable.add(DateTime(dt.year, dt.month, dt.day));
        }
      }
      for (final b in (d['bookings'] as List? ?? const [])) {
        final inDate = DateTime.parse(b['check_in'] as String);
        final outDate = DateTime.parse(b['check_out'] as String);
        for (var dd = inDate; dd.isBefore(outDate); dd = dd.add(const Duration(days: 1))) {
          unavailable.add(DateTime(dd.year, dd.month, dd.day));
        }
      }
      if (!mounted) return;
      setState(() {
        _calendar = d;
        _unavailable
          ..clear()
          ..addAll(unavailable);
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool _isUnavailable(DateTime d) => _unavailable.contains(DateTime(d.year, d.month, d.day));

  bool _rangeHasUnavailable(DateTime start, DateTime end) {
    for (var d = start; d.isBefore(end); d = d.add(const Duration(days: 1))) {
      if (_isUnavailable(d)) return true;
    }
    return false;
  }

  Future<void> _updateQuote() async {
    if (_checkIn == null || _checkOut == null) return;
    if (_rangeHasUnavailable(_checkIn!, _checkOut!)) {
      setState(() => _quote = null);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('La période contient des dates indisponibles.')),
      );
      return;
    }
    try {
      final q = await ref.read(bookingRepositoryProvider).quote(
        widget.propertyId,
        checkIn: _checkIn!,
        checkOut: _checkOut!,
        guests: _guests,
      );
      if (!mounted) return;
      setState(() {
        _quote = q;
        if (q['instantBook'] == false) _requestMode = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _quote = null);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_friendlyError(e))));
    }
  }

  Future<void> _submit() async {
    if (_checkIn == null || _checkOut == null) return;
    setState(() => _submitting = true);
    try {
      final booking = await ref.read(bookingRepositoryProvider).book(
        widget.propertyId,
        checkIn: _checkIn!,
        checkOut: _checkOut!,
        guests: _guests,
        notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
        mode: _requestMode ? 'request' : 'instant',
      );
      if (!mounted) return;
      if (booking['status'] == 'confirmed') {
        final amount = double.tryParse(_quote?['total']?.toString() ?? '0') ?? 0.0;
        context.push('/booking/${booking['id']}/pay', extra: {'amount': amount});
      } else {
        await showDialog<void>(
          context: context,
          builder: (_) => AlertDialog(
            icon: const Icon(Icons.pending_actions, color: AppColors.gold, size: 52),
            title: const Text('Demande envoyée'),
            content: const Text('Votre demande de réservation est envoyée. L’agent doit la confirmer.'),
            actions: [
              TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('OK')),
            ],
          ),
        );
        if (mounted) context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_friendlyError(e))));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String _friendlyError(Object e) {
    final s = e.toString();
    if (s.contains('409')) return 'Ces dates ne sont plus disponibles.';
    if (s.contains('401')) return 'Connectez-vous pour réserver.';
    if (s.contains('400')) return 'Vérifiez vos dates et le nombre de voyageurs.';
    return 'Erreur. Réessayez plus tard.';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cfg = _calendar?['config'] as Map<String, dynamic>?;
    final instantAllowed = (_quote?['instantBook'] as bool?) ?? (cfg?['instant_book'] as bool? ?? true);
    final requestAllowed = (_quote?['requestBook'] as bool?) ?? (cfg?['demand_book'] as bool? ?? true);
    final maxGuests = (_quote?['maxGuests'] as num?)?.toInt() ?? (cfg?['max_guests'] as num?)?.toInt();

    return Scaffold(
      appBar: AppBar(title: const Text('Réserver')),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.gold))
          : Column(children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    Text('Calendrier et disponibilité', style: theme.textTheme.titleLarge),
                    const SizedBox(height: 8),
                    TableCalendar(
                      firstDay: DateTime.now(),
                      lastDay: DateTime.now().add(const Duration(days: 179)),
                      focusedDay: _focused,
                      rangeStartDay: _checkIn,
                      rangeEndDay: _checkOut,
                      rangeSelectionMode: RangeSelectionMode.toggledOn,
                      calendarFormat: CalendarFormat.month,
                      availableGestures: AvailableGestures.horizontalSwipe,
                      enabledDayPredicate: (d) => !_isUnavailable(d),
                      onRangeSelected: (start, end, focused) {
                        setState(() {
                          _checkIn = start;
                          _checkOut = end;
                          _focused = focused;
                          _quote = null;
                        });
                        if (start != null && end != null) _updateQuote();
                      },
                      headerStyle: const HeaderStyle(formatButtonVisible: false, titleCentered: true),
                      calendarStyle: CalendarStyle(
                        rangeHighlightColor: AppColors.gold.withValues(alpha: 0.25),
                        rangeStartDecoration: const BoxDecoration(color: AppColors.gold, shape: BoxShape.circle),
                        rangeEndDecoration: const BoxDecoration(color: AppColors.gold, shape: BoxShape.circle),
                        withinRangeDecoration: BoxDecoration(color: AppColors.gold.withValues(alpha: 0.1), shape: BoxShape.circle),
                        todayDecoration: BoxDecoration(border: Border.all(color: AppColors.gold), shape: BoxShape.circle),
                        disabledTextStyle: TextStyle(color: AppColors.gray300, decoration: TextDecoration.lineThrough),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const _Legend(),
                    const SizedBox(height: 16),
                    Row(children: [
                      Text('Voyageurs', style: theme.textTheme.titleMedium),
                      const Spacer(),
                      IconButton.outlined(
                        onPressed: _guests > 1
                            ? () => setState(() {
                                  _guests--;
                                  _updateQuote();
                                })
                            : null,
                        icon: const Icon(Icons.remove),
                      ),
                      const SizedBox(width: 12),
                      Text('$_guests', style: theme.textTheme.titleLarge),
                      const SizedBox(width: 12),
                      IconButton.outlined(
                        onPressed: maxGuests == null || _guests < maxGuests
                            ? () => setState(() {
                                  _guests++;
                                  _updateQuote();
                                })
                            : null,
                        icon: const Icon(Icons.add),
                      ),
                    ]),
                    if (maxGuests != null)
                      Text('Maximum $maxGuests voyageurs', style: theme.textTheme.bodySmall),
                    const SizedBox(height: 16),
                    if (_quote != null) ...[
                      _BookingModeCard(
                        instantAllowed: instantAllowed,
                        requestAllowed: requestAllowed,
                        requestMode: _requestMode,
                        onChanged: (value) => setState(() => _requestMode = value),
                      ),
                      const SizedBox(height: 12),
                      _QuoteCard(quote: _quote!),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _notes,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Message / demande spéciale',
                          hintText: 'Ex : arrivée tardive, besoin de parking…',
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                  ],
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: ElevatedButton(
                    onPressed: (_quote == null || _submitting || (_requestMode && !requestAllowed) || (!_requestMode && !instantAllowed))
                        ? null
                        : _submit,
                    child: Text(_submitting
                        ? 'Envoi…'
                        : _quote == null
                            ? 'Sélectionnez des dates'
                            : _requestMode
                                ? 'Envoyer demande  ·  ${PriceFormatter.dh(double.tryParse(_quote!['total']?.toString() ?? '0') ?? 0)}'
                                : 'Réserver instantanément  ·  ${PriceFormatter.dh(double.tryParse(_quote!['total']?.toString() ?? '0') ?? 0)}'),
                  ),
                ),
              ),
            ]),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.circle, size: 10, color: AppColors.gold),
        const SizedBox(width: 6),
        Text('Sélectionné', style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(width: 16),
        Icon(Icons.circle, size: 10, color: Theme.of(context).disabledColor),
        const SizedBox(width: 6),
        Text('Indisponible', style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _BookingModeCard extends StatelessWidget {
  const _BookingModeCard({
    required this.instantAllowed,
    required this.requestAllowed,
    required this.requestMode,
    required this.onChanged,
  });

  final bool instantAllowed;
  final bool requestAllowed;
  final bool requestMode;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Column(children: [
        RadioListTile<bool>(
          value: false,
          groupValue: requestMode,
          onChanged: instantAllowed ? (v) => onChanged(v ?? false) : null,
          title: const Text('Réservation instantanée'),
          subtitle: const Text('Confirmation immédiate si les dates sont disponibles'),
        ),
        const Divider(height: 0),
        RadioListTile<bool>(
          value: true,
          groupValue: requestMode,
          onChanged: requestAllowed ? (v) => onChanged(v ?? true) : null,
          title: const Text('Réservation sur demande'),
          subtitle: const Text('L’agent confirme votre demande avant paiement'),
        ),
      ]),
    );
  }
}

class _QuoteCard extends StatelessWidget {
  const _QuoteCard({required this.quote});
  final Map<String, dynamic> quote;

  @override
  Widget build(BuildContext context) {
    final nights = int.tryParse(quote['nights']?.toString() ?? '0') ?? 0;
    final subtotal = double.tryParse(quote['subtotal']?.toString() ?? '0') ?? 0.0;
    final cleaning = double.tryParse(quote['cleaningFee']?.toString() ?? '0') ?? 0.0;
    final service = double.tryParse(quote['serviceFee']?.toString() ?? '0') ?? 0.0;
    final total = double.tryParse(quote['total']?.toString() ?? '0') ?? 0.0;
    final details = quote['nightsDetails'] as List? ?? const [];
    final hasDynamic = details.any((e) => e is Map && e['source'] == 'weekend_dynamic');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.price_change_outlined, color: AppColors.gold),
          const SizedBox(width: 8),
          Text('Prix dynamique', style: Theme.of(context).textTheme.titleMedium),
        ]),
        if (hasDynamic) ...[
          const SizedBox(height: 4),
          Text('Les nuits de week-end peuvent avoir un tarif différent.', style: Theme.of(context).textTheme.bodySmall),
        ],
        const SizedBox(height: 12),
        _line('$nights nuit(s)', PriceFormatter.dh(subtotal)),
        _line('Frais de ménage', PriceFormatter.dh(cleaning)),
        _line('Frais de service', PriceFormatter.dh(service)),
        const Divider(),
        _line('Total', PriceFormatter.dh(total), bold: true),
      ]),
    );
  }

  Widget _line(String l, String r, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Text(l, style: TextStyle(fontWeight: bold ? FontWeight.w700 : FontWeight.normal)),
          const Spacer(),
          Text(r, style: TextStyle(fontWeight: bold ? FontWeight.w700 : FontWeight.w600, color: bold ? AppColors.gold : null)),
        ]),
      );
}
