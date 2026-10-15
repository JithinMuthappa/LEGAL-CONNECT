import 'package:flutter/material.dart';
import '../../constants/api_constants.dart';
import '../../constants/app_colors.dart';
import '../../services/api_service.dart';
import '../../services/notification_service.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _selectedDay = DateTime.now();
  List<Map<String, dynamic>> _events = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadEvents();
  }

  DateTime _day(DateTime value) => DateTime(value.year, value.month, value.day);
  bool _sameDay(DateTime one, DateTime two) => _day(one) == _day(two);
  DateTime _eventDate(Map<String, dynamic> event) =>
      DateTime.parse(event['event_at']).toLocal();

  Future<void> _loadEvents() async {
    final response = await ApiService.get(ApiConstants.calendarEvents);
    if (!mounted) return;
    setState(() {
      _events = response['success'] == true
          ? List<Map<String, dynamic>>.from(response['events'] ?? [])
          : [];
      _loading = false;
    });
  }

  List<Map<String, dynamic>> get _selectedEvents => _events
      .where((event) => _sameDay(_eventDate(event), _selectedDay))
      .toList();

  Future<void> _saveEvent({Map<String, dynamic>? existing}) async {
    final titleController =
        TextEditingController(text: existing?['title'] ?? '');
    final descriptionController =
        TextEditingController(text: existing?['description'] ?? '');
    DateTime eventAt = existing == null
        ? DateTime(_selectedDay.year, _selectedDay.month, _selectedDay.day, 9)
        : _eventDate(existing);
    bool remind = existing == null || existing['reminder_at'] != null;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: AppColors.cardBackground,
          title: Text(existing == null ? 'Add event' : 'Edit event',
              style: const TextStyle(color: AppColors.textGold)),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                  controller: titleController,
                  autofocus: true,
                  decoration: const InputDecoration(labelText: 'Event title')),
              TextField(
                  controller: descriptionController,
                  decoration:
                      const InputDecoration(labelText: 'Notes (optional)')),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.schedule, color: AppColors.accent),
                title: Text(MaterialLocalizations.of(context)
                    .formatMediumDate(eventAt)),
                subtitle: Text(MaterialLocalizations.of(context)
                    .formatTimeOfDay(TimeOfDay.fromDateTime(eventAt))),
                onTap: () async {
                  final date = await showDatePicker(
                      context: context,
                      initialDate: eventAt,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2100));
                  if (date == null) return;
                  final time = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay.fromDateTime(eventAt));
                  if (time != null)
                    setDialogState(() => eventAt = DateTime(date.year,
                        date.month, date.day, time.hour, time.minute));
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: remind,
                onChanged: (value) => setDialogState(() => remind = value),
                title: const Text('Notify me at event time'),
              ),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                if (titleController.text.trim().isNotEmpty)
                  Navigator.pop(context, true);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (saved != true) return;
    final body = {
      'title': titleController.text.trim(),
      'description': descriptionController.text.trim(),
      'event_at': eventAt.toUtc().toIso8601String(),
      'reminder_at': remind ? eventAt.toUtc().toIso8601String() : null,
    };
    final response = existing == null
        ? await ApiService.post(ApiConstants.calendarEvents, body,
            requiresAuth: true)
        : await ApiService.put(
            ApiConstants.calendarEvent(existing['id'] as int), body);
    if (!mounted) return;
    if (response['success'] == true) {
      final event = Map<String, dynamic>.from(response['event']);
      await NotificationService.cancelCalendarReminder(event['id'] as int);
      if (remind)
        await NotificationService.scheduleCalendarReminder(
            eventId: event['id'] as int,
            title: event['title'] as String,
            scheduledFor: eventAt);
      if (!mounted) return;
      setState(() {
        _selectedDay = _day(eventAt);
        _month = DateTime(eventAt.year, eventAt.month);
      });
      await _loadEvents();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(response['message'] ?? 'Could not save event')));
    }
  }

  Future<void> _deleteEvent(Map<String, dynamic> event) async {
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
                title: const Text('Delete event?'),
                content: Text('Remove ${event['title']} from your calendar?'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel')),
                  TextButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Delete'))
                ]));
    if (confirmed != true) return;
    final response =
        await ApiService.delete(ApiConstants.calendarEvent(event['id'] as int));
    if (response['success'] == true) {
      await NotificationService.cancelCalendarReminder(event['id'] as int);
      await _loadEvents();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
            title: const Text('My Calendar'),
            backgroundColor: AppColors.cardBackground,
            foregroundColor: AppColors.textGold),
        floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _saveEvent(),
            icon: const Icon(Icons.add),
            label: const Text('Add event')),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _loadEvents,
                child: ListView(padding: const EdgeInsets.all(16), children: [
                  _calendarCard(),
                  const SizedBox(height: 24),
                  Text(
                      'Events on ${MaterialLocalizations.of(context).formatMediumDate(_selectedDay)}',
                      style: const TextStyle(
                          color: AppColors.textGold,
                          fontSize: 17,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  if (_selectedEvents.isEmpty)
                    const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(
                            child: Text('No events for this date.',
                                style:
                                    TextStyle(color: AppColors.textSecondary))))
                  else
                    ..._selectedEvents.map(_eventCard)
                ]),
              ),
      );

  Widget _calendarCard() {
    final first = DateTime(_month.year, _month.month, 1);
    final days = DateTime(_month.year, _month.month + 1, 0).day;
    final leading = first.weekday % 7;
    final cells = <Widget>[
      ...List.generate(leading, (_) => const SizedBox(height: 48)),
      ...List.generate(days, (index) {
        final date = DateTime(_month.year, _month.month, index + 1);
        final hasEvents =
            _events.any((event) => _sameDay(_eventDate(event), date));
        final selected = _sameDay(date, _selectedDay);
        return InkWell(
            onTap: () => setState(() => _selectedDay = date),
            borderRadius: BorderRadius.circular(24),
            child: Container(
                alignment: Alignment.center,
                decoration: selected
                    ? const BoxDecoration(
                        color: AppColors.accent, shape: BoxShape.circle)
                    : null,
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('${date.day}',
                          style: TextStyle(
                              color: selected
                                  ? Colors.white
                                  : AppColors.textPrimary)),
                      if (hasEvents)
                        Container(
                            width: 5,
                            height: 5,
                            margin: const EdgeInsets.only(top: 3),
                            decoration: BoxDecoration(
                                color: selected
                                    ? Colors.white
                                    : AppColors.textGold,
                                shape: BoxShape.circle))
                    ])));
      })
    ];
    return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            gradient: AppColors.cardGradient,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.accent.withOpacity(.3))),
        child: Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            IconButton(
                onPressed: () => setState(
                    () => _month = DateTime(_month.year, _month.month - 1)),
                icon: const Icon(Icons.chevron_left)),
            Text(MaterialLocalizations.of(context).formatMonthYear(_month),
                style: const TextStyle(
                    color: AppColors.textGold,
                    fontWeight: FontWeight.bold,
                    fontSize: 18)),
            IconButton(
                onPressed: () => setState(
                    () => _month = DateTime(_month.year, _month.month + 1)),
                icon: const Icon(Icons.chevron_right))
          ]),
          Row(children: [
            for (final day in ['S', 'M', 'T', 'W', 'T', 'F', 'S'])
              Expanded(
                  child: Center(
                      child: Text(day,
                          style: TextStyle(color: AppColors.textSecondary))))
          ]),
          const SizedBox(height: 6),
          GridView.count(
              crossAxisCount: 7,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: cells)
        ]));
  }

  Widget _eventCard(Map<String, dynamic> event) {
    final date = _eventDate(event);
    final description = event['description']?.toString() ?? '';
    return Card(
      color: AppColors.cardBackground,
      child: ListTile(
        onTap: () => _saveEvent(existing: event),
        leading: const Icon(Icons.event, color: AppColors.accent),
        title: Text(event['title'],
            style: const TextStyle(
                color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
        subtitle: Text(
            '${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(date))}${description.isEmpty ? '' : '\n$description'}',
            style: const TextStyle(color: AppColors.textSecondary)),
        isThreeLine: description.isNotEmpty,
        trailing: IconButton(
            icon: const Icon(Icons.delete_outline),
            color: Colors.redAccent,
            onPressed: () => _deleteEvent(event)),
      ),
    );
  }
}
