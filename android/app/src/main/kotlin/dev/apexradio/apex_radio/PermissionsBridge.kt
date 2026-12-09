package dev.apexradio.apex_radio

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Runtime permission bridge for the calendar and reminder features.
 *
 * Permissions are requested on demand only, from the action the user actually
 * triggered. The bridge keeps track of which permissions were already asked
 * for, so a permanently denied permission can be reported as such instead of
 * showing a system dialog that will never appear again.
 */
class PermissionsBridge(
    private val activity: Activity,
    private val reminderBridge: ReminderBridge,
) : MethodChannel.MethodCallHandler {

    private var pendingResult: MethodChannel.Result? = null
    private var pendingPermissions: List<String> = emptyList()

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "checkPermissions" -> result.success(checkPermissions())
            "canScheduleExactAlarms" -> result.success(
                mapOf("granted" to reminderBridge.canScheduleExactAlarms()),
            )
            "requestCalendarPermission" -> requestPermissions(
                listOf(
                    Manifest.permission.READ_CALENDAR,
                    Manifest.permission.WRITE_CALENDAR,
                ),
                REQUEST_CALENDAR,
                result,
            )
            "requestNotificationPermission" -> requestPermissions(
                listOf(Manifest.permission.POST_NOTIFICATIONS),
                REQUEST_NOTIFICATIONS,
                result,
            )
            "requestExactAlarmPermission" -> requestExactAlarm(result)
            "openAppSettings" -> openAppSettings(result)
            else -> result.notImplemented()
        }
    }

    /**
     * Reports the current state of every permission.
     *
     * Each entry carries the granted flag, whether the permission was already
     * requested, and whether the system would still show a request dialog.
     */
    private fun checkPermissions(): Map<String, Any?> = mapOf(
        "calendarRead" to state(Manifest.permission.READ_CALENDAR),
        "calendarWrite" to state(Manifest.permission.WRITE_CALENDAR),
        "notifications" to state(Manifest.permission.POST_NOTIFICATIONS),
        "canScheduleExactAlarms" to reminderBridge.canScheduleExactAlarms(),
    )

    private fun state(permission: String): Map<String, Any?> {
        // The runtime notification permission only exists from Android 13.
        // On older releases the notification is granted at install time, so
        // there is nothing to ask for and nothing that can be revoked.
        if (permission == Manifest.permission.POST_NOTIFICATIONS &&
            Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU
        ) {
            return mapOf(
                "granted" to true,
                "requested" to true,
                "canAskAgain" to false,
            )
        }
        val granted = isGranted(permission)
        // The permission counts as asked for only after the user answered a
        // system dialog. Before that the system would still show the dialog,
        // so asking again is allowed.
        val requested = preferences.getBoolean(REQUESTED_KEY + permission, false)
        val canAskAgain = granted ||
            !requested ||
            activity.shouldShowRequestPermissionRationale(permission)
        return mapOf(
            "granted" to granted,
            "requested" to requested,
            "canAskAgain" to canAskAgain,
        )
    }

    private fun isGranted(permission: String): Boolean =
        activity.checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED

    private fun requestPermissions(
        permissions: List<String>,
        requestCode: Int,
        result: MethodChannel.Result,
    ) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
            result.success(mapOf("granted" to true))
            return
        }
        val missing = permissions.filterNot { isGranted(it) }
            .filterNot {
                // Notifications are always allowed before Android 13.
                it == Manifest.permission.POST_NOTIFICATIONS &&
                    Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU
            }
        if (missing.isEmpty()) {
            result.success(mapOf("granted" to true))
            return
        }
        // A permanently denied permission must not trigger another system
        // dialog. The caller sends the user to the system settings instead.
        val blocked = missing.filter { !(state(it)["canAskAgain"] as Boolean) }
        if (blocked.isNotEmpty()) {
            result.success(
                mapOf(
                    "granted" to false,
                    "needsSettings" to true,
                    "permissions" to blocked,
                ),
            )
            return
        }
        val previous = pendingResult
        if (previous != null) {
            previous.error("PERMISSION_IN_PROGRESS", "已有权限请求正在处理。", null)
        }
        pendingPermissions = missing
        pendingResult = result
        activity.requestPermissions(missing.toTypedArray(), requestCode)
    }

    /** Completes a pending permission request with the system result. */
    fun onRequestPermissionsResult(
        requestCode: Int,
        grantResults: IntArray,
    ): Boolean {
        val result = pendingResult ?: return false
        if (requestCode != REQUEST_CALENDAR && requestCode != REQUEST_NOTIFICATIONS) {
            return false
        }
        pendingResult = null
        // The user answered the system dialog, so the permission counts as
        // asked for from now on.
        for (permission in pendingPermissions) {
            preferences.edit().putBoolean(REQUESTED_KEY + permission, true).apply()
        }
        pendingPermissions = emptyList()
        val granted = grantResults.isNotEmpty() &&
            grantResults.all { it == PackageManager.PERMISSION_GRANTED }
        result.success(mapOf("granted" to granted))
        return true
    }

    /**
     * Opens the "Alarms & reminders" special access page.
     *
     * Exact alarms are not pre-granted on Android 14 and can be revoked by the
     * user, so the app checks the state before every scheduling attempt.
     */
    private fun requestExactAlarm(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
            result.success(mapOf("granted" to true))
            return
        }
        try {
            val intent = Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM).apply {
                data = Uri.parse("package:${activity.packageName}")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            activity.startActivity(intent)
        } catch (error: Exception) {
            result.error("NO_SETTINGS", "无法打开系统闹钟设置。", error)
            return
        }
        result.success(mapOf("granted" to reminderBridge.canScheduleExactAlarms()))
    }

    /** Opens the application details page in the system settings. */
    private fun openAppSettings(result: MethodChannel.Result) {
        try {
            val intent = Intent(
                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                Uri.parse("package:${activity.packageName}"),
            ).apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) }
            activity.startActivity(intent)
            result.success(true)
        } catch (error: Exception) {
            result.error("NO_SETTINGS", "无法打开应用设置。", error)
        }
    }

    private val preferences
        get() = activity.getSharedPreferences("apex_permissions", Activity.MODE_PRIVATE)

    companion object {
        private const val REQUEST_CALENDAR = 4201
        private const val REQUEST_NOTIFICATIONS = 4202
        private const val REQUESTED_KEY = "requested_"
    }
}
