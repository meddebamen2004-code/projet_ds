import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';

import 'app_colors.dart';

/// Calendrier mensuel pour choisir la date d'un rendez-vous (package table_calendar).
class BookingCalendar extends StatelessWidget {
  final DateTime selectedDay;
  final ValueChanged<DateTime> onDaySelected;

  const BookingCalendar({
    super.key,
    required this.selectedDay,
    required this.onDaySelected,
  });

  @override
  Widget build(BuildContext context) {
    // On ne peut pas réserver dans le passé : le calendrier commence aujourd'hui.
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: TableCalendar(
        locale: 'fr_FR',
        firstDay: today,
        lastDay: today.add(const Duration(days: 90)), // 3 mois maximum
        focusedDay: selectedDay,
        startingDayOfWeek: StartingDayOfWeek.monday,
        availableCalendarFormats: const {CalendarFormat.month: 'Mois'},
        headerStyle:
            const HeaderStyle(titleCentered: true, formatButtonVisible: false),
        selectedDayPredicate: (day) => isSameDay(day, selectedDay),
        // table_calendar renvoie des dates en UTC : on garde seulement jour/mois/année.
        onDaySelected: (selected, focused) => onDaySelected(
            DateTime(selected.year, selected.month, selected.day)),
        calendarStyle: const CalendarStyle(
          selectedDecoration:
              BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
          todayDecoration:
              BoxDecoration(color: AppColors.lightBg, shape: BoxShape.circle),
          todayTextStyle:
              TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}