import 'package:material_ui/material_ui.dart';

import '../data/calendar_service.dart';
import '../domain/calendar.dart';
import '../theme/apex_spacing.dart';
import '../theme/apex_theme.dart';
import '../widgets/ui_primitives.dart';
import '../widgets/data_states.dart';

/// Permission overview inside the app.
///
/// The page only reports the real system state and offers the matching next
/// step. It never shows a fake system dialog: requesting a permission always
/// goes through the platform, and a permanently denied permission sends the
/// user to the system settings.
class PermissionSettingsPage extends StatefulWidget {
  const PermissionSettingsPage({super.key, required this.service});

  final CalendarService service;

  @override
  State<PermissionSettingsPage> createState() =>
      _PermissionSettingsPageState();
}

class _PermissionSettingsPageState extends State<PermissionSettingsPage>
    with WidgetsBindingObserver {
  PlatformCapabilities _capabilities = const PlatformCapabilities.unavailable();
  bool _loading = true;
  String? _message;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The user may have changed the permissions in the system settings.
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    try {
      final capabilities = await widget.service.gateway.capabilities();
      if (!mounted) return;
      setState(() {
        _capabilities = capabilities;
        _loading = false;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _message = error.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('权限管理')),
      body: SafeArea(
        child: ContentSurface(
          child: ListView(
            padding: ApexInsets.pageHeader,
            children: [
              const SectionHeader('权限状态'),
              const SizedBox(height: 8),
              if (_loading)
                const Center(child: CircularProgressIndicator())
              else ...[
                _row(
                  context,
                  '系统日历（读取）',
                  _capabilities.calendarRead,
                  () => widget.service.gateway.requestCalendarPermission(),
                ),
                _row(
                  context,
                  '系统日历（写入）',
                  _capabilities.calendarWrite,
                  () => widget.service.gateway.requestCalendarPermission(),
                ),
                _row(
                  context,
                  '发送通知',
                  _capabilities.notifications,
                  () => widget.service.gateway.requestNotificationPermission(),
                ),
                _row(
                  context,
                  '精确闹钟',
                  _capabilities.canScheduleExactAlarms
                      ? const PermissionStatus(
                          state: PermissionState.granted,
                          canAskAgain: true,
                        )
                      : const PermissionStatus(
                          state: PermissionState.denied,
                          canAskAgain: true,
                        ),
                  () => widget.service.gateway.requestExactAlarmPermission(),
                ),
                const SizedBox(height: 16),
                const DataStateBanner(
                  title: '按需申请',
                  message: '权限只在你开启对应功能时申请。拒绝授权不会影响其他功能，'
                      '永久拒绝后请在系统设置中开启。',
                  icon: Icons.shield_outlined,
                  tone: DataStateTone.info,
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  key: const Key('permission-open-app-settings'),
                  onPressed: () => widget.service.gateway.openAppSettings(),
                  icon: const Icon(Icons.settings_rounded),
                  label: const Text('打开应用系统设置'),
                ),
              ],
              if (_message != null) ...[
                const SizedBox(height: 12),
                DataStateBanner(
                  title: '读取权限状态失败',
                  message: _message!,
                  icon: Icons.cloud_off_rounded,
                  tone: DataStateTone.danger,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(
    BuildContext context,
    String label,
    PermissionStatus status,
    Future<void> Function() onRequest,
  ) {
    final semantic = context.apexSemanticColors;
    final Color color;
    if (status.granted) {
      color = semantic.success;
    } else if (status.permanentlyDenied) {
      color = semantic.warning;
    } else {
      color = semantic.muted;
    }
    return ListTile(
      key: Key('permission-row-$label'),
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        status.granted ? Icons.check_circle_rounded : Icons.shield_outlined,
        color: color,
      ),
      title: Text(label),
      subtitle: Text(status.state.label),
      trailing: status.granted
          ? null
          : TextButton(
              onPressed: () async {
                await onRequest();
                await _load();
              },
              child: Text(
                status.permanentlyDenied
                    ? '前往设置'
                    : status.state == PermissionState.denied
                    ? '重新授权'
                    : '授权',
              ),
            ),
    );
  }
}