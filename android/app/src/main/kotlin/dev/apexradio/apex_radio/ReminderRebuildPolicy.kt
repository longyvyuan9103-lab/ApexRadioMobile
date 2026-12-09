package dev.apexradio.apex_radio

/**
 * The decision rules of the local reminder rebuild.
 *
 * The rules are free of Android types on purpose: they are the part that
 * decides whether a stored reminder is armed again, expired or left alone,
 * and they can be checked by plain JVM unit tests without a device.
 */
internal object ReminderRebuildPolicy {

    /** What the rebuild has to do with one stored reminder. */
    internal enum class Action {
        /** The trigger is still in the future: arm the alarm again. */
        ARM,

        /** The trigger has already passed: the reminder is expired. */
        EXPIRE,

        /** The entry carries no usable reminder: keep it, never arm it. */
        KEEP,
    }

    /**
     * What the scheduling entry point does with one request.
     */
    internal enum class ScheduleAction {
        /** The request carries no usable reminder: reject it. */
        INVALID,

        /** The trigger has already passed: reject it, never arm it. */
        EXPIRED,

        /** The trigger is still in the future: arm the alarm. */
        SCHEDULE,
    }

    /**
     * One stored reminder, without the Android types of the shadow copy.
     */
    internal data class StoredReminder(
        val reminderId: String,
        val triggerUtcMillis: Long,
        val title: String = "",
        val body: String = "",
        val channelId: String = "",
    )

    /**
     * A trigger that is not in the future any more is expired.
     *
     * The boundary is the same as the one the Dart layer uses, so a trigger
     * that equals the current time counts as expired on both sides.
     */
    fun isExpired(triggerUtcMillis: Long, nowUtcMillis: Long): Boolean =
        triggerUtcMillis <= nowUtcMillis

    /**
     * Decides what happens with one request of the scheduling entry point.
     *
     * The expired boundary is the same as the one the Dart layer uses, so a
     * trigger that equals the current time counts as expired on both sides.
     * A request whose moment has passed must never be armed: the operating
     * system fires such an alarm right away.
     */
    fun scheduleAction(
        reminderId: String,
        triggerUtcMillis: Long,
        nowUtcMillis: Long,
    ): ScheduleAction {
        if (reminderId.isEmpty() || triggerUtcMillis <= 0L) {
            return ScheduleAction.INVALID
        }
        return if (isExpired(triggerUtcMillis, nowUtcMillis)) {
            ScheduleAction.EXPIRED
        } else {
            ScheduleAction.SCHEDULE
        }
    }

    /**
     * The request code that identifies the alarm of one reminder.
     *
     * The same reminder always maps to the same request code, so a new
     * schedule overwrites the previous alarm instead of adding a second one.
     * The notification receiver derives its own identifiers from the same
     * value, so the two sides have to agree.
     */
    fun requestCode(reminderId: String): Int = reminderId.hashCode()

    /**
     * Decides what happens with one stored reminder.
     */
    fun actionFor(reminder: StoredReminder, nowUtcMillis: Long): Action {
        if (reminder.reminderId.isEmpty() || reminder.triggerUtcMillis <= 0L) {
            return Action.KEEP
        }
        return if (isExpired(reminder.triggerUtcMillis, nowUtcMillis)) {
            Action.EXPIRE
        } else {
            Action.ARM
        }
    }

    /**
     * Groups the stored reminders by the action the rebuild has to take.
     */
    fun plan(
        stored: List<StoredReminder>,
        nowUtcMillis: Long,
    ): Map<Action, List<StoredReminder>> {
        val plan = mutableMapOf<Action, MutableList<StoredReminder>>()
        for (reminder in stored) {
            val action = actionFor(reminder, nowUtcMillis)
            plan.getOrPut(action) { mutableListOf() }.add(reminder)
        }
        return plan
    }
}
