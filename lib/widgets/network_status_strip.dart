import 'package:material_ui/material_ui.dart';

import '../data/network_status.dart';
import '../theme/apex_spacing.dart';
import '../theme/apex_theme.dart';

/// The room the red sign takes above every page.
const networkStatusStripHeight = 28.0;

/// The red bar that says the device is offline.
///
/// It sits above every page of the application, so the reader knows that
/// nothing can be refreshed no matter which page is open.
class NetworkStatusStrip extends StatelessWidget {
  const NetworkStatusStrip({
    super.key,
    required this.service,
    this.onCheckNetwork,
  });

  final NetworkStatusService service;

  /// Opens the network page of the system settings.
  final VoidCallback? onCheckNetwork;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: service,
      builder: (context, _) {
        if (!service.isOffline) return const SizedBox.shrink();
        return Container(
          key: const Key('network-offline-strip'),
          height: networkStatusStripHeight,
          width: double.infinity,
          color: ApexColors.danger,
          padding: const EdgeInsets.symmetric(horizontal: ApexSpacing.gap12),
          child: Row(
            children: [
              const Icon(Icons.wifi_off_rounded, size: 15, color: Colors.white),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  '网络连接失败',
                  key: Key('network-offline-strip-text'),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                    decoration: TextDecoration.none,
                  ),
                ),
              ),
              if (onCheckNetwork != null)
                TextButton(
                  key: const Key('network-offline-check'),
                  onPressed: onCheckNetwork,
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 28),
                    padding: const EdgeInsets.symmetric(horizontal: ApexSpacing.gap8),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    textStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      decoration: TextDecoration.none,
                    ),
                  ),
                  child: const Text('检查网络'),
                ),
            ],
          ),
        );
      },
    );
  }
}