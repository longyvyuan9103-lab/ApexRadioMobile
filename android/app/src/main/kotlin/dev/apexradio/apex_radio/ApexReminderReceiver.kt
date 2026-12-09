package dev.apexradio.apex_radio

import android.app.Notification
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log

/** Posts the reminder notification when an alarm fires. */
class ApexNotificationReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != ReminderBridge.ACTION_SHOW_REMINDER) return
        val reminderId = intent.getStringExtra(ReminderBridge.EXTRA_REMINDER_ID) ?: return
        val title = intent.getStringExtra(ReminderBridge.EXTRA_TITLE) ?: "Apex Radio 赛事提醒"
        val body = intent.getStringExtra(ReminderBridge.EXTRA_BODY) ?: ""
        val channelId =
            intent.getStringExtra(ReminderBridge.EXTRA_CHANNEL_ID)
                ?: ReminderBridge.DEFAULT_CHANNEL_ID
        val manager =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
        val launchIntent = context.packageManager.getLaunchIntentForPackage(context.packageName)
        val contentIntent = launchIntent?.let {
            val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            } else {
                PendingIntent.FLAG_UPDATE_CURRENT
            }
            PendingIntent.getActivity(context, reminderId.hashCode(), it, flags)
        }
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, channelId)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context)
        }
        builder.setSmallIcon(context.applicationInfo.icon)
            .setContentTitle(title)
            .setContentText(body)
            .setAutoCancel(true)
        if (contentIntent != null) {
            builder.setContentIntent(contentIntent)
        }
        manager.notify(reminderId.hashCode(), builder.build())

        // The notification is already posted: the report back to the Dart layer
        // is best effort and must never break the notification.
        try {
            ReminderBridge.reportReminderFired(reminderId)
        } catch (error: Throwable) {
            Log.w("ApexNotificationReceiver", "回报提醒触发状态失败：${error.message}")
        }
    }
}

/**
 * Rebuilds local reminders after the device restarts or the clock changes.
 *
 * Reminder triggers are stored as UTC instants, so a time zone change does not
 * move them; the alarms are simply re-registered.
 */
class ApexReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        if (action != Intent.ACTION_BOOT_COMPLETED &&
            action != Intent.ACTION_TIME_CHANGED &&
            action != Intent.ACTION_TIMEZONE_CHANGED &&
            action != Intent.ACTION_MY_PACKAGE_REPLACED
        ) {
            return
        }
        ReminderBridge(context).rescheduleAll()
    }
}