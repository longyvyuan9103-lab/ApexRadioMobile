import 'package:flutter/services.dart';

/// The channel that opens the pages of the system settings.
const _systemChannel = MethodChannel('dev.apexradio.apex_radio/system');

/// Opens the network page of the system settings.
///
/// The page is opened by the platform, because a settings page is not a
/// web page and a browser cannot show it. The answer says whether the
/// page was opened, so the reader can be told when it was not.
Future<bool> openNetworkSettings() async {
  try {
    final opened = await _systemChannel.invokeMethod<bool>(
      'openNetworkSettings',
    );
    return opened ?? false;
  } on MissingPluginException {
    return false;
  } on PlatformException {
    return false;
  }
}