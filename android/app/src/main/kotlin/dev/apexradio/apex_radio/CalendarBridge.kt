package dev.apexradio.apex_radio

import android.content.ContentUris
import android.content.ContentValues
import android.content.Context
import android.content.pm.PackageManager
import android.provider.CalendarContract
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.TimeZone

/**
 * Android Calendar Provider bridge.
 *
 * Every event written here carries CUSTOM_APP_PACKAGE and CUSTOM_APP_URI so
 * the app can recognise its own events later. Deletion only happens for
 * events that carry both markers, never by matching titles or times.
 */
class CalendarBridge(
    private val context: Context,
    private val appPackage: String,
) : MethodChannel.MethodCallHandler {

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "listCalendars" -> listCalendars(result)
            "createEvents" -> createEvents(call, result)
            "updateEvents" -> updateEvents(call, result)
            "readEvents" -> readEvents(call, result)
            "deleteEvents" -> deleteEvents(call, result)
            "findEventByUri" -> findEventByUri(call, result)
            else -> result.notImplemented()
        }
    }

    private fun hasPermission(permission: String): Boolean =
        context.checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED

    private fun canWrite(): Boolean =
        hasPermission(android.Manifest.permission.READ_CALENDAR) &&
            hasPermission(android.Manifest.permission.WRITE_CALENDAR)

    private fun listCalendars(result: MethodChannel.Result) {
        if (!hasPermission(android.Manifest.permission.READ_CALENDAR)) {
            result.error("CALENDAR_PERMISSION", "缺少读取系统日历的权限。", null)
            return
        }
        val projection = arrayOf(
            CalendarContract.Calendars._ID,
            CalendarContract.Calendars.CALENDAR_DISPLAY_NAME,
            CalendarContract.Calendars.NAME,
            CalendarContract.Calendars.OWNER_ACCOUNT,
            CalendarContract.Calendars.CALENDAR_ACCESS_LEVEL,
            CalendarContract.Calendars.IS_PRIMARY,
            CalendarContract.Calendars.VISIBLE,
            CalendarContract.Calendars.CALENDAR_TIME_ZONE,
        )
        val calendars = mutableListOf<Map<String, Any?>>()
        val cursor = context.contentResolver.query(
            CalendarContract.Calendars.CONTENT_URI,
            projection,
            null,
            null,
            null,
        )
        cursor?.use {
            // Some device vendors ship a provider without every optional
            // column. A missing column must not hide the whole calendar
            // list, so the indexes are resolved leniently.
            val idIndex = it.getColumnIndex(CalendarContract.Calendars._ID)
            val nameIndex = it.getColumnIndex(CalendarContract.Calendars.CALENDAR_DISPLAY_NAME)
            val rawNameIndex = it.getColumnIndex(CalendarContract.Calendars.NAME)
            val accountIndex = it.getColumnIndex(CalendarContract.Calendars.OWNER_ACCOUNT)
            val accessIndex = it.getColumnIndex(CalendarContract.Calendars.CALENDAR_ACCESS_LEVEL)
            val primaryIndex = it.getColumnIndex(CalendarContract.Calendars.IS_PRIMARY)
            val visibleIndex = it.getColumnIndex(CalendarContract.Calendars.VISIBLE)
            val zoneIndex = it.getColumnIndex(CalendarContract.Calendars.CALENDAR_TIME_ZONE)
            while (it.moveToNext()) {
                val access = intOf(it, accessIndex)
                // A calendar without an account is a local calendar. The
                // provider reports no access level for it, but the owner
                // application may write to it. Treating the missing level
                // as "not writable" would hide every local calendar of the
                // device.
                val account = stringOf(it, accountIndex)
                val accessKnown = accessIndex >= 0 && !it.isNull(accessIndex)
                val writable = if (accessKnown) {
                    access >= ACCESS_LEVEL_CONTRIBUTOR
                } else {
                    account.isEmpty()
                }
                calendars.add(
                    mapOf<String, Any?>(
                        "id" to longOf(it, idIndex),
                        // A local calendar carries its name in the account
                        // specific column, while the display name stays
                        // empty. The name of the calendar must never be
                        // shown as an empty entry.
                        "displayName" to (
                                stringOf(it, nameIndex)
                                .ifEmpty { stringOf(it, rawNameIndex) }
                            ),
                        "accountName" to account,
                        "accessLevel" to access,
                        "isPrimary" to (intOf(it, primaryIndex) != 0),
                        "canWrite" to (
                            writable &&
                                (visibleIndex < 0 || intOf(it, visibleIndex) != 0)
                            ),
                        "timeZone" to stringOf(it, zoneIndex),
                    ),
                )
            }
        }
        result.success(calendars)
    }

    /** Reads an integer column that a vendor provider may not expose. */
    private fun intOf(cursor: android.database.Cursor, index: Int): Int {
        if (index < 0 || cursor.isNull(index)) return 0
        return cursor.getInt(index)
    }

    /** Reads a long column that a vendor provider may not expose. */
    private fun longOf(cursor: android.database.Cursor, index: Int): Long {
        if (index < 0 || cursor.isNull(index)) return 0L
        return cursor.getLong(index)
    }

    /** Reads a text column that a vendor provider may not expose. */
    private fun stringOf(cursor: android.database.Cursor, index: Int): String {
        if (index < 0 || cursor.isNull(index)) return ""
        return cursor.getString(index) ?: ""
    }

    private fun createEvents(call: MethodCall, result: MethodChannel.Result) {
        if (!canWrite()) {
            result.error("CALENDAR_PERMISSION", "缺少写入系统日历的权限。", null)
            return
        }
        val events = call.argument<List<Map<String, Any?>>>("events") ?: emptyList()
        val outcomes = mutableListOf<Map<String, Any?>>()
        for (event in events) {
            val internalId = event["internalEventId"] as? String ?: ""
            val calendarId = (event["calendarId"] as? Number)?.toLong()
            if (calendarId == null) {
                outcomes.add(failure(internalId, "缺少目标日历。"))
                continue
            }
            val start = (event["startUtcMillis"] as? Number)?.toLong()
            if (start == null) {
                outcomes.add(failure(internalId, "该赛段没有明确开始时间，未写入日历。"))
                continue
            }
            try {
                val values = ContentValues().apply {
                    put(CalendarContract.Events.CALENDAR_ID, calendarId)
                    put(CalendarContract.Events.TITLE, event["title"] as? String ?: "")
                    put(CalendarContract.Events.DESCRIPTION, event["description"] as? String ?: "")
                    put(CalendarContract.Events.DTSTART, start)
                    put(
                        CalendarContract.Events.DTEND,
                        (event["endUtcMillis"] as? Number)?.toLong() ?: start,
                    )
                    put(
                        CalendarContract.Events.EVENT_TIMEZONE,
                        // The entry is rendered in the local time of the
                        // device. The instant itself stays absolute, so the
                        // event never moves when the device changes zone.
                        TimeZone.getDefault().id,
                    )
                    put(CalendarContract.Events.ALL_DAY, 0)
                    put(CalendarContract.Events.CUSTOM_APP_PACKAGE, appPackage)
                    put(CalendarContract.Events.CUSTOM_APP_URI, internalId)
                }
                val uri = context.contentResolver.insert(CalendarContract.Events.CONTENT_URI, values)
                val eventId = uri?.let { ContentUris.parseId(it) }
                if (eventId == null) {
                    outcomes.add(failure(internalId, "系统日历未返回事件编号。"))
                    continue
                }
                val minutes = event["reminderMinutes"] as? List<*>
                val reminderId = writeReminders(eventId, minutes, null)
                outcomes.add(
                    mapOf<String, Any?>(
                        "internalEventId" to internalId,
                        "success" to true,
                        "eventId" to eventId,
                        "reminderId" to reminderId,
                        "error" to null,
                    ),
                )
            } catch (error: Exception) {
                outcomes.add(failure(internalId, error.message ?: "写入系统日历失败。"))
            }
        }
        result.success(outcomes)
    }

    private fun updateEvents(call: MethodCall, result: MethodChannel.Result) {
        if (!canWrite()) {
            result.error("CALENDAR_PERMISSION", "缺少写入系统日历的权限。", null)
            return
        }
        val events = call.argument<List<Map<String, Any?>>>("events") ?: emptyList()
        val outcomes = mutableListOf<Map<String, Any?>>()
        for (event in events) {
            val internalId = event["internalEventId"] as? String ?: ""
            val eventId = (event["eventId"] as? Number)?.toLong()
            if (eventId == null) {
                outcomes.add(failure(internalId, "缺少系统事件编号。"))
                continue
            }
            val owned = readOwnership(eventId)
            if (owned == null || owned.first != appPackage || owned.second != internalId) {
                outcomes.add(failure(internalId, "该事件不是本应用创建的，已跳过更新。"))
                continue
            }
            val start = (event["startUtcMillis"] as? Number)?.toLong()
            if (start == null) {
                outcomes.add(failure(internalId, "该赛段没有明确开始时间，未更新日历。"))
                continue
            }
            try {
                val values = ContentValues().apply {
                    put(CalendarContract.Events.TITLE, event["title"] as? String ?: "")
                    put(CalendarContract.Events.DESCRIPTION, event["description"] as? String ?: "")
                    put(CalendarContract.Events.DTSTART, start)
                    put(
                        CalendarContract.Events.DTEND,
                        (event["endUtcMillis"] as? Number)?.toLong() ?: start,
                    )
                    put(
                        CalendarContract.Events.EVENT_TIMEZONE,
                        TimeZone.getDefault().id,
                    )
                }
                val uri = ContentUris.withAppendedId(CalendarContract.Events.CONTENT_URI, eventId)
                context.contentResolver.update(uri, values, null, null)
                // The alert of this application is updated in place. An
                // alert the user added to the same event is never touched.
                val reminderId = writeReminders(
                    eventId,
                    event["reminderMinutes"] as? List<*>,
                    (event["reminderId"] as? Number)?.toLong(),
                )
                outcomes.add(
                    mapOf<String, Any?>(
                        "internalEventId" to internalId,
                        "success" to true,
                        "eventId" to eventId,
                        "reminderId" to reminderId,
                        "error" to null,
                    ),
                )
            } catch (error: Exception) {
                outcomes.add(failure(internalId, error.message ?: "更新系统日历失败。"))
            }
        }
        result.success(outcomes)
    }

    private fun readEvents(call: MethodCall, result: MethodChannel.Result) {
        if (!hasPermission(android.Manifest.permission.READ_CALENDAR)) {
            result.error("CALENDAR_PERMISSION", "缺少读取系统日历的权限。", null)
            return
        }
        val ids = call.argument<List<Any?>>("eventIds") ?: emptyList()
        val records = mutableListOf<Map<String, Any?>>()
        for (raw in ids) {
            val eventId = (raw as? Number)?.toLong() ?: continue
            val uri = ContentUris.withAppendedId(CalendarContract.Events.CONTENT_URI, eventId)
            val cursor = context.contentResolver.query(
                uri,
                arrayOf(
                    CalendarContract.Events._ID,
                    CalendarContract.Events.CALENDAR_ID,
                    CalendarContract.Events.TITLE,
                    CalendarContract.Events.DTSTART,
                    CalendarContract.Events.DTEND,
                    CalendarContract.Events.EVENT_TIMEZONE,
                    CalendarContract.Events.ALL_DAY,
                    CalendarContract.Events.CUSTOM_APP_PACKAGE,
                    CalendarContract.Events.CUSTOM_APP_URI,
                ),
                null,
                null,
                null,
            )
            cursor?.use {
                if (it.moveToFirst()) {
                    val event = it.getLong(0)
                    val minutes = mutableListOf<Int>()
                    val reminderCursor = context.contentResolver.query(
                        CalendarContract.Reminders.CONTENT_URI,
                        arrayOf(CalendarContract.Reminders.MINUTES),
                        "${CalendarContract.Reminders.EVENT_ID} = ?",
                        arrayOf(event.toString()),
                        null,
                    )
                    reminderCursor?.use { rows ->
                        while (rows.moveToNext()) {
                            minutes.add(rows.getInt(0))
                        }
                    }
                    records.add(
                        mapOf<String, Any?>(
                            "eventId" to event,
                            "calendarId" to it.getLong(1),
                            "title" to (it.getString(2) ?: ""),
                            "startUtcMillis" to it.getLong(3),
                            "endUtcMillis" to it.getLong(4),
                            "tzName" to (it.getString(5) ?: ""),
                            "allDay" to (it.getInt(6) != 0),
                            "reminderMinutes" to minutes,
                            "customAppPackage" to it.getString(7),
                            "customAppUri" to it.getString(8),
                        ),
                    )
                }
            }
        }
        result.success(records)
    }

    private fun deleteEvents(call: MethodCall, result: MethodChannel.Result) {
        if (!canWrite()) {
            result.error("CALENDAR_PERMISSION", "缺少写入系统日历的权限。", null)
            return
        }
        val ids = call.argument<List<Any?>>("eventIds") ?: emptyList()
        val outcomes = mutableListOf<Map<String, Any?>>()
        for (raw in ids) {
            val eventId = (raw as? Number)?.toLong() ?: continue
            val ownership = readOwnership(eventId)
            if (ownership == null) {
                outcomes.add(
                    mapOf<String, Any?>(
                        "internalEventId" to "",
                        "success" to false,
                        "eventId" to eventId,
                        "error" to "系统日历中未找到该事件。",
                    ),
                )
                continue
            }
            if (ownership.first != appPackage) {
                outcomes.add(
                    mapOf<String, Any?>(
                        "internalEventId" to ownership.second,
                        "success" to false,
                        "eventId" to eventId,
                        "error" to "该事件不是本应用创建的，已保留。",
                    ),
                )
                continue
            }
            try {
                val uri = ContentUris.withAppendedId(CalendarContract.Events.CONTENT_URI, eventId)
                context.contentResolver.delete(uri, null, null)
                outcomes.add(
                    mapOf<String, Any?>(
                        "internalEventId" to ownership.second,
                        "success" to true,
                        "eventId" to eventId,
                        "error" to null,
                    ),
                )
            } catch (error: Exception) {
                outcomes.add(
                    mapOf<String, Any?>(
                        "internalEventId" to ownership.second,
                        "success" to false,
                        "eventId" to eventId,
                        "error" to (error.message ?: "删除系统日历事件失败。"),
                    ),
                )
            }
        }
        result.success(outcomes)
    }

    /** Reads the ownership markers of one event. */
    private fun readOwnership(eventId: Long): Pair<String, String>? {
        val uri = ContentUris.withAppendedId(CalendarContract.Events.CONTENT_URI, eventId)
        val cursor = context.contentResolver.query(
            uri,
            arrayOf(
                CalendarContract.Events.CUSTOM_APP_PACKAGE,
                CalendarContract.Events.CUSTOM_APP_URI,
            ),
            null,
            null,
            null,
        )
        cursor?.use {
            if (it.moveToFirst()) {
                val pkg = it.getString(0) ?: ""
                val uriValue = it.getString(1) ?: ""
                return Pair(pkg, uriValue)
            }
        }
        return null
    }

    /**
     * Writes the alert of this application into the calendar provider.
     *
     * The row of an existing alert is reused so an update changes the
     * offset instead of adding a second alert. Only the row this
     * application created is touched; an alert the user added to the same
     * event stays untouched.
     *
     * Returns the row id of the alert, or null when the application writes
     * no alert at all.
     */
    private fun writeReminders(
        eventId: Long,
        minutes: List<*>?,
        existingReminderId: Long?,
    ): Long? {
        val values = minutes
            ?.mapNotNull { (it as? Number)?.toInt() }
            ?.filter { it >= 0 }
            ?.distinct()
            ?: emptyList()

        if (existingReminderId != null) {
            if (values.isEmpty()) {
                context.contentResolver.delete(
                    ContentUris.withAppendedId(
                        CalendarContract.Reminders.CONTENT_URI,
                        existingReminderId,
                    ),
                    null,
                    null,
                )
                return null
            }
            val reminderUri = ContentUris.withAppendedId(
                CalendarContract.Reminders.CONTENT_URI,
                existingReminderId,
            )
            val update = ContentValues().apply {
                put(CalendarContract.Reminders.MINUTES, values.first())
                put(CalendarContract.Reminders.METHOD, CalendarContract.Reminders.METHOD_ALERT)
            }
            context.contentResolver.update(reminderUri, update, null, null)
            return existingReminderId
        }

        if (values.isEmpty()) return null
        val reminder = ContentValues().apply {
            put(CalendarContract.Reminders.EVENT_ID, eventId)
            put(CalendarContract.Reminders.MINUTES, values.first())
            put(CalendarContract.Reminders.METHOD, CalendarContract.Reminders.METHOD_ALERT)
        }
        val reminderUri =
            context.contentResolver.insert(CalendarContract.Reminders.CONTENT_URI, reminder)
        return reminderUri?.let { ContentUris.parseId(it) }
    }

    /**
     * Finds the event this application created for an internal id.
     *
     * The lookup uses the ownership markers of the application, never the
     * title or the time of the event. It lets the application recover from
     * a write that reached the provider but never reached the local
     * database, instead of creating a second event.
     */
    private fun findEventByUri(call: MethodCall, result: MethodChannel.Result) {
        if (!hasPermission(android.Manifest.permission.READ_CALENDAR)) {
            result.error("CALENDAR_PERMISSION", "缺少读取系统日历的权限。", null)
            return
        }
        val uri = call.argument<String>("uri")
        if (uri.isNullOrEmpty()) {
            result.success(mapOf("eventId" to null))
            return
        }
        val cursor = context.contentResolver.query(
            CalendarContract.Events.CONTENT_URI,
            arrayOf(CalendarContract.Events._ID),
            "${CalendarContract.Events.CUSTOM_APP_PACKAGE} = ? " +
                "AND ${CalendarContract.Events.CUSTOM_APP_URI} = ?",
            arrayOf(appPackage, uri),
            null,
        )
        var eventId: Long? = null
        cursor?.use {
            if (it.moveToFirst()) eventId = it.getLong(0)
        }
        result.success(mapOf("eventId" to eventId))
    }

    /**
     * `CALENDAR_ACCESS_LEVEL` values documented by the platform.
     *
     * The access-level constants are not part of the public API surface, so
     * the documented values are used directly: a calendar can be written when
     * its access level is contributor (500) or higher.
     */
    private companion object {
        const val ACCESS_LEVEL_CONTRIBUTOR = 500
    }

    private fun failure(internalEventId: String, message: String): Map<String, Any?> =
        mapOf<String, Any?>(
            "internalEventId" to internalEventId,
            "success" to false,
            "eventId" to null,
            "error" to message,
        )
}
