import 'package:skardu_travel/core/utils/json.dart';

import '../../domain/entities/planned_trip.dart';

class PlannerMapper {
  PlannerMapper._();

  static PlannedTrip trip(Map<String, dynamic> j) => PlannedTrip(
        id: asInt(j['id']),
        ownerId: asInt(j['owner_id']),
        title: asString(j['title']),
        startDate: asDateTime(j['start_date']),
        endDate: asDateTime(j['end_date']),
        people: asInt(j['people'], 1),
        notes: asStringOrNull(j['notes']),
        items: asMapList(j['items'])
            .map((i) => TripPlanItem(
                  id: asInt(i['id']),
                  day: asInt(i['day'], 1),
                  time: asStringOrNull(i['time']),
                  title: asString(i['title']),
                  placeId: asIntOrNull(i['place_id']),
                  hotelId: asIntOrNull(i['hotel_id']),
                  notes: asStringOrNull(i['notes']),
                ))
            .toList(),
        members: asMapList(j['members']).map((m) => TripMemberInfo(asInt(m['user_id']), asString(m['name']))).toList(),
        expenses: asMapList(j['expenses'])
            .map((e) => TripExpense(
                  id: asInt(e['id']),
                  title: asString(e['title']),
                  amount: asDouble(e['amount']),
                  paidByUserId: asInt(e['paid_by_user_id']),
                ))
            .toList(),
      );

  static TripSplit split(Map<String, dynamic> j) => TripSplit(
        total: asDouble(j['total']),
        perPerson: asDouble(j['per_person']),
        balances: asMapList(j['balances'])
            .map((b) => SplitBalance(asInt(b['user_id']), asString(b['name']), asDouble(b['balance'])))
            .toList(),
      );
}
