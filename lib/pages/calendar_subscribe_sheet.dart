import 'package:material_ui/material_ui.dart';

import '../data/calendar_service.dart';
import '../domain/race.dart';
import 'subscribe_flow_view.dart';

/// The subscription flow in a sheet.
///
/// The calendar page opens the flow in a sheet at the bottom of the screen.
/// The schedule page opens the same flow in a page of its own. Both use
/// the same body, so the steps and the wording are the same everywhere.
class CalendarSubscribeSheet extends StatelessWidget {
  const CalendarSubscribeSheet({
    super.key,
    required this.service,
    required this.data,
    this.nextSeason,
    this.onPrepareNextSeason,
    this.now,
  });

  /// The calendar service the subscription is written to.
  final CalendarService service;

  /// The season the subscription covers.
  final SeasonData data;

  /// The season after the one the flow starts with, when it is known.
  final SeasonData? nextSeason;

  /// Prepares the season that comes next and returns it.
  final Future<SeasonData?> Function()? onPrepareNextSeason;

  /// The clock the flow judges the season with.
  final DateTime Function()? now;

  /// Opens the flow in a sheet and returns the configuration the user
  /// confirmed.
  static Future<SubscribeFlowResult?> show(
    BuildContext context, {
    required CalendarService service,
    required SeasonData data,
    SeasonData? nextSeason,
    Future<SeasonData?> Function()? onPrepareNextSeason,
    DateTime Function()? now,
  }) {
    return showModalBottomSheet<SubscribeFlowResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => CalendarSubscribeSheet(
        service: service,
        data: data,
        nextSeason: nextSeason,
        onPrepareNextSeason: onPrepareNextSeason,
        now: now,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.82,
        maxChildSize: 0.95,
        minChildSize: 0.5,
        builder: (context, controller) => SubscribeFlowView(
          service: service,
          data: data,
          nextSeason: nextSeason,
          onPrepareNextSeason: onPrepareNextSeason,
          now: now,
        ),
      ),
    );
  }
}
