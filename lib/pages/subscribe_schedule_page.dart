import 'package:material_ui/material_ui.dart';

import '../data/calendar_service.dart';
import '../domain/race.dart';
import 'subscribe_flow_view.dart';

/// The subscription flow in a page of its own.
///
/// The schedule page opens this page, because the flow is long and the
/// schedule page is already full of races. The page has its own title and
/// its own way back, so the user always knows where the flow is.
class SubscribeSchedulePage extends StatelessWidget {
  const SubscribeSchedulePage({
    super.key,
    required this.service,
    required this.data,
    this.initialSelection,
    this.onCompleted,
    this.nextSeason,
    this.onPrepareNextSeason,
    this.now,
  });

  /// The calendar service the subscription is written to.
  final CalendarService service;

  /// The season the subscription covers.
  final SeasonData data;

  /// The scope the flow starts with.
  final SubscribeSelection? initialSelection;

  /// Called when the user confirms the subscription.
  final Future<void> Function(SubscribeFlowResult result)? onCompleted;

  /// The season after the one this page starts with, when it is known.
  final SeasonData? nextSeason;

  /// Prepares the season that comes next and returns it.
  final Future<SeasonData?> Function()? onPrepareNextSeason;

  /// The clock the flow judges the season with.
  final DateTime Function()? now;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('订阅赛程'),
        leading: IconButton(
          key: const Key('subscribe-page-back'),
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
      ),
      body: SafeArea(
        child: SubscribeFlowView(
          service: service,
          data: data,
          initialSelection: initialSelection,
          onCompleted: onCompleted,
          asSheet: false,
          nextSeason: nextSeason,
          onPrepareNextSeason: onPrepareNextSeason,
          now: now,
        ),
      ),
    );
  }
}
