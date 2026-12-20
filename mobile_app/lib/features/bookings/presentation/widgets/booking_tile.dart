import 'package:flutter/material.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';

import '../../domain/entities/booking.dart';

class BookingTile extends StatelessWidget {
  const BookingTile(this.b, {super.key, this.onTap, this.trailing});
  final Booking b;
  final VoidCallback? onTap;
  final Widget? trailing;

  IconData get _icon => switch (b.type) {
        'ride' => Icons.directions_car,
        'tour' => Icons.hiking,
        _ => Icons.hotel,
      };

  @override
  Widget build(BuildContext context) {
    final when = b.checkIn ?? b.startDate ?? b.createdAt;
    return Card(
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(child: Icon(_icon)),
        title: Text(b.title.isEmpty ? b.type : b.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text([
          if (b.code.isNotEmpty) '#${b.code}',
          Fmt.date(when),
          if (b.amount > 0) Fmt.pkr(b.payable),
          if (b.guestName != null) b.guestName!,
        ].join(' · ')),
        trailing: trailing ?? StatusChip(b.status),
      ),
    );
  }
}
