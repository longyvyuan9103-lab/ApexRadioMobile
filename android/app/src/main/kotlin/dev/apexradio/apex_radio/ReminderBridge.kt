package dev.apexradio.apex_radio

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject

/**
 * Local reminder bridge backed by AlarmManager.
 *
 * Trigger times are absolute UTC instants, so a time zone change does not
 * move a reminder. The shadow copy in shared preferences only exists so the
 * operating system can rebuild the alarms after a reboot; the authoritative
 * reminder state lives in the application database.
 */
class ReminderBridge(
    private val context: Context,
) : MethodChannel.MethodCallHandler {

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "scheduleReminders" -> scheduleReminders(call, result)
            "cancelReminders" -> cancelReminders(call, result)
            else -> result.notImplemented()
        }
    }

    private val alarmManager: AlarmManager?
        get() = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager

    fun canScheduleExactAlarms(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return true
        val manager = alarmManager ?: return false
        return manager.canScheduleExactAlarms()
    }

    /**
     * Rebuilds every stored alarm. Called after reboot or a clock change.
     *
     * A stored reminder whose trigger has already passed is **not** armed
     * again: the platform fires such an alarm right away, which would show
     * a reminder for a session that is already over. Those entries are
     * cancelled and dropped from the shadow copy instead. The decision
     * itself lives in [ReminderRebuildPolicy], which carries no Android
     * types and is covered by unit tests.
     */
    fun rescheduleAll(): Int {
        val manager = alarmManager ?: return 0
        val now = System.currentTimeMillis()
        var scheduled = 0
        val stored = readShadow()
        val expiredIds = mutableSetOf<String>()
        for (entry in stored) {
            val reminder = entry.toStoredReminder()
            when (ReminderRebuildPolicy.actionFor(reminder, now)) {
                ReminderRebuildPolicy.Action.ARM -> {
                    val pending = buildPendingIntent(
                        reminder.reminderId,
                        reminder.title,
                        reminder.body,
                        reminder.channelId,
                    )
                    if (pending == null) continue
                    setAlarm(manager, pending, reminder.triggerUtcMillis)
                    scheduled++
                }
                ReminderRebuildPolicy.Action.EXPIRE -> {
                    // The trigger has passed. Arming it would fire an
                    // overdue reminder immediately, so the pending alarm is
                    // cancelled and the entry leaves the shadow copy.
                    cancelAlarm(manager, reminder.reminderId)
                    expiredIds.add(reminder.reminderId)
                }
                ReminderRebuildPolicy.Action.KEEP -> Unit
            }
        }
        if (expiredIds.isNotEmpty()) {
            writeShadow(stored.filterNot { expiredIds.contains(it.optString("reminderId")) })
        }
        return scheduled
    }

    /** Cancels the pending alarm of one reminder, if there is one. */
    private fun cancelAlarm(manager: AlarmManager, reminderId: String) {
        val pending = buildPendingIntent(reminderId, "", "", DEFAULT_CHANNEL_ID)
        if (pending != null) manager.cancel(pending)
    }

    private fun scheduleReminders(call: MethodCall, result: MethodChannel.Result) {
        val reminders = call.argument<List<Map<String, Any?>>>("reminders") ?: emptyList()
        val manager = alarmManager
        if (manager == null) {
            result.error("NO_ALARM_MANAGER", "系统未提供闹钟服务。", null)
            return
        }
        // One reference time for the whole batch, so every request of the
        // batch is judged against the same moment.
        val now = System.currentTimeMillis()
        val outcomes = mutableListOf<Map<String, Any?>>()
        val shadow = readShadow().toMutableList()
        for (reminder in reminders) {
            val reminderId = reminder["reminderId"] as? String ?: ""
            val trigger = (reminder["triggerUtcMillis"] as? Number)?.toLong() ?: 0L
            val title = reminder["title"] as? String ?: "Apex Radio 赛事提醒"
            val body = reminder["body"] as? String ?: ""
            val channelId = reminder["channelId"] as? String ?: DEFAULT_CHANNEL_ID
            when (ReminderRebuildPolicy.scheduleAction(reminderId, trigger, now)) {
                ReminderRebuildPolicy.ScheduleAction.INVALID -> {
                    outcomes.add(
                        mapOf<String, Any?>(
                            "reminderId" to reminderId,
                            "success" to false,
                            "exact" to false,
                            "scheduleId" to null,
                            "error" to "提醒参数无效。",
                        ),
                    )
                    continue
                }
                ReminderRebuildPolicy.ScheduleAction.EXPIRED -> {
                    // The moment of the reminder has already passed. Arming
                    // it would fire an overdue reminder right away, so the
                    // request is refused and nothing is written to the
                    // shadow copy.
                    outcomes.add(
                        mapOf<String, Any?>(
                            "reminderId" to reminderId,
                            "success" to false,
                            "exact" to false,
                            "scheduleId" to null,
                            "error" to "触发时间已过，未安排提醒。",
                        ),
                    )
                    continue
                }
                ReminderRebuildPolicy.ScheduleAction.SCHEDULE -> Unit
            }
            try {
                ensureChannel(channelId)
                val pending = buildPendingIntent(reminderId, title, body, channelId)
                if (pending == null) {
                    outcomes.add(
                        mapOf(
                            "reminderId" to reminderId,
                            "success" to false,
                            "exact" to false,
                            "scheduleId" to null,
                            "error" to "无法创建提醒通知。",
                        ),
                    )
                    continue
                }
                val exact = setAlarm(manager, pending, trigger)
                shadow.removeAll { it.optString("reminderId") == reminderId }
                shadow.add(
                    JSONObject().apply {
                        put("reminderId", reminderId)
                        put("triggerUtcMillis", trigger)
                        put("title", title)
                        put("body", body)
                        put("channelId", channelId)
                    },
                )
                writeShadow(shadow)
                outcomes.add(
                    mapOf<String, Any?>(
                        "reminderId" to reminderId,
                        "success" to true,
                        "exact" to exact,
                        "scheduleId" to reminderId,
                        "error" to null,
                    ),
                )
            } catch (error: Exception) {
                outcomes.add(
                    mapOf<String, Any?>(
                        "reminderId" to reminderId,
                        "success" to false,
                        "exact" to false,
                        "scheduleId" to null,
                        "error" to (error.message ?: "安排提醒失败。"),
                    ),
                )
            }
        }
        result.success(outcomes)
    }

    private fun cancelReminders(call: MethodCall, result: MethodChannel.Result) {
        val ids = call.argument<List<Any?>>("reminderIds") ?: emptyList()
        val manager = alarmManager
        val shadow = readShadow().toMutableList()
        for (raw in ids) {
            val reminderId = raw as? String ?: continue
            val pending = buildPendingIntent(reminderId, "", "", DEFAULT_CHANNEL_ID)
            if (manager != null && pending != null) {
                manager.cancel(pending)
            }
            shadow.removeAll { it.optString("reminderId") == reminderId }
        }
        writeShadow(shadow)
        result.success(true)
    }

    /**
     * Schedules one alarm.
     *
     * Returns true when the platform accepted an exact alarm. When exact
     * alarms are not permitted the call degrades to an inexact alarm, which
     * the operating system may deliver late.
     */
    private fun setAlarm(
        manager: AlarmManager,
        pending: PendingIntent,
        triggerAtMillis: Long,
    ): Boolean {
        return try {
            if (canScheduleExactAlarms()) {
                manager.setExactAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    triggerAtMillis,
                    pending,
                )
                true
            } else {
                manager.setAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    triggerAtMillis,
                    pending,
                )
                false
            }
        } catch (error: SecurityException) {
            manager.setAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                triggerAtMillis,
                pending,
            )
            false
        }
    }

    private fun buildPendingIntent(
        reminderId: String,
        title: String,
        body: String,
        channelId: String,
    ): PendingIntent? {
        val intent = Intent(context, ApexNotificationReceiver::class.java).apply {
            action = ACTION_SHOW_REMINDER
            putExtra(EXTRA_REMINDER_ID, reminderId)
            putExtra(EXTRA_TITLE, title)
            putExtra(EXTRA_BODY, body)
            putExtra(EXTRA_CHANNEL_ID, channelId)
        }
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        return PendingIntent.getBroadcast(
            context,
            ReminderRebuildPolicy.requestCode(reminderId),
            intent,
            flags,
        )
    }

    private fun ensureChannel(channelId: String) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
        if (manager.getNotificationChannel(channelId) != null) return
        val channel = NotificationChannel(
            channelId,
            "赛事提醒",
            NotificationManager.IMPORTANCE_HIGH,
        )
        channel.description = "Apex Radio 赛事开始前的本地提醒"
        manager.createNotificationChannel(channel)
    }

    private fun readShadow(): List<JSONObject> {
        val raw = context.reminderPreferences.getString(KEY_SHADOW, null) ?: return emptyList()
        return try {
            val array = JSONArray(raw)
            (0 until array.length()).map { array.getJSONObject(it) }
        } catch (error: Exception) {
            emptyList()
        }
    }

    private fun writeShadow(entries: List<JSONObject>) {
        val array = JSONArray()
        for (entry in entries) {
            array.put(entry)
        }
        context.reminderPreferences.edit().putString(KEY_SHADOW, array.toString()).apply()
    }

    companion object {
        const val DEFAULT_CHANNEL_ID = "race_reminders"
        const val ACTION_SHOW_REMINDER = "dev.apexradio.apex_radio.SHOW_REMINDER"
        const val EXTRA_REMINDER_ID = "reminderId"
        const val EXTRA_TITLE = "title"
        const val EXTRA_BODY = "body"
        const val EXTRA_CHANNEL_ID = "channelId"
        private const val KEY_SHADOW = "apex_reminder_shadow"

        /** Method the native layer uses to report a fired reminder. */
        const val METHOD_ON_REMINDER_FIRED = "onReminderFired"

        private const val TAG = "ApexReminderBridge"

        /**
         * Channel that carries reminder events from the native layer to Dart.
         *
         * It is attached while the Flutter engine is alive and detached when
         * the engine goes away, so a report never targets a dead engine.
         */
        @Volatile
        private var eventChannel: MethodChannel? = null

        /** Attaches the channel used to report reminder events to Dart. */
        fun attachEventChannel(channel: MethodChannel) {
            eventChannel = channel
        }

        /** Detaches the reminder event channel. */
        fun detachEventChannel() {
            eventChannel = null
        }

        /**
         * Reports that the notification of one reminder was posted.
         *
         * The report is best effort: when the Flutter engine is not running,
         * or the call fails, the notification still stands and the reminder row
         * keeps its previous state. A failed report never breaks the
         * notification, so the caller does not have to guard the call.
         */
        fun reportReminderFired(reminderId: String): Boolean {
            val channel = eventChannel ?: return false
            return try {
                channel.invokeMethod(
                    METHOD_ON_REMINDER_FIRED,
                    mapOf("reminderId" to reminderId),
                )
                true
            } catch (error: Throwable) {
                Log.w(TAG, "无法向 Dart 层回报提醒触发状态：${error.message}")
                false
            }
        }
    }
}

/** Reads one shadow entry as the plain model the rebuild rules work on. */
private fun JSONObject.toStoredReminder(): ReminderRebuildPolicy.StoredReminder =
    ReminderRebuildPolicy.StoredReminder(
        reminderId = optString("reminderId"),
        triggerUtcMillis = optLong("triggerUtcMillis"),
        title = optString("title"),
        body = optString("body"),
        channelId = optString("channelId"),
    )

private val Context.reminderPreferences
    get() = getSharedPreferences("apex_reminders", Context.MODE_PRIVATE)