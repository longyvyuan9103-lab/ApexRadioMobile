package dev.apexradio.apex_radio

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Unit tests for the reminder rebuild rules.
 *
 * The rules are pure, so they are checked here without an Android runtime,
 * a device or an emulator.
 */
class ReminderRebuildPolicyTest {

    private val now = 1_700_000_000_000L

    private fun reminder(
        reminderId: String,
        triggerUtcMillis: Long,
    ): ReminderRebuildPolicy.StoredReminder =
        ReminderRebuildPolicy.StoredReminder(
            reminderId = reminderId,
            triggerUtcMillis = triggerUtcMillis,
            title = "title",
            body = "body",
            channelId = "race_reminders",
        )

    @Test
    fun `a reminder in the future is armed again`() {
        val stored = reminder("rem:a", now + 60_000L)
        assertEquals(
            ReminderRebuildPolicy.Action.ARM,
            ReminderRebuildPolicy.actionFor(stored, now),
        )
    }

    @Test
    fun `a reminder whose trigger has passed is expired`() {
        val stored = reminder("rem:a", now - 60_000L)
        assertEquals(
            ReminderRebuildPolicy.Action.EXPIRE,
            ReminderRebuildPolicy.actionFor(stored, now),
        )
    }

    @Test
    fun `a reminder whose trigger equals now is expired`() {
        // The Dart layer treats trigger <= now as expired, so the native
        // side has to use the same boundary.
        val stored = reminder("rem:a", now)
        assertEquals(
            ReminderRebuildPolicy.Action.EXPIRE,
            ReminderRebuildPolicy.actionFor(stored, now),
        )
    }

    @Test
    fun `a reminder without an id is never armed`() {
        val stored = reminder("", now + 60_000L)
        assertEquals(
            ReminderRebuildPolicy.Action.KEEP,
            ReminderRebuildPolicy.actionFor(stored, now),
        )
    }

    @Test
    fun `a reminder without a trigger is never armed`() {
        val stored = reminder("rem:a", 0L)
        assertEquals(
            ReminderRebuildPolicy.Action.KEEP,
            ReminderRebuildPolicy.actionFor(stored, now),
        )
    }

    @Test
    fun `a negative trigger is never armed`() {
        val stored = reminder("rem:a", -1L)
        assertEquals(
            ReminderRebuildPolicy.Action.KEEP,
            ReminderRebuildPolicy.actionFor(stored, now),
        )
    }

    @Test
    fun `the plan groups the stored reminders by action`() {
        val stored = listOf(
            reminder("rem:future", now + 60_000L),
            reminder("rem:past", now - 60_000L),
            reminder("rem:empty", 0L),
        )
        val plan = ReminderRebuildPolicy.plan(stored, now)
        assertEquals(1, plan[ReminderRebuildPolicy.Action.ARM]?.size)
        assertEquals(1, plan[ReminderRebuildPolicy.Action.EXPIRE]?.size)
        assertEquals(1, plan[ReminderRebuildPolicy.Action.KEEP]?.size)
        assertEquals(
            "rem:future",
            plan[ReminderRebuildPolicy.Action.ARM]?.single()?.reminderId,
        )
        assertEquals(
            "rem:past",
            plan[ReminderRebuildPolicy.Action.EXPIRE]?.single()?.reminderId,
        )
    }

    @Test
    fun `an expired reminder is not armed by the plan`() {
        // The regression this covers: rescheduleAll used to re-arm every
        // stored entry whose trigger was larger than zero, so an overdue
        // reminder fired right after a reboot.
        val stored = listOf(reminder("rem:past", now - 1L))
        val plan = ReminderRebuildPolicy.plan(stored, now)
        assertTrue(plan[ReminderRebuildPolicy.Action.ARM].isNullOrEmpty())
        assertEquals(1, plan[ReminderRebuildPolicy.Action.EXPIRE]?.size)
    }

    @Test
    fun `the request code of one reminder never changes`() {
        // The same id has to map to the same request code, otherwise a new
        // schedule would add a second alarm instead of replacing the first.
        val first = ReminderRebuildPolicy.requestCode("rem:apex:session:1")
        val second = ReminderRebuildPolicy.requestCode("rem:apex:session:1")
        assertEquals(first, second)
        assertEquals("rem:apex:session:1".hashCode(), first)
    }

    @Test
    fun `the request code of the empty id is stable`() {
        assertEquals(
            ReminderRebuildPolicy.requestCode(""),
            ReminderRebuildPolicy.requestCode(""),
        )
    }

    @Test
    fun `a request in the future is scheduled`() {
        assertEquals(
            ReminderRebuildPolicy.ScheduleAction.SCHEDULE,
            ReminderRebuildPolicy.scheduleAction("rem:a", now + 60_000L, now),
        )
    }

    @Test
    fun `a request whose trigger has passed is expired`() {
        // The scheduling entry point used to accept every trigger that was
        // larger than zero, so an overdue request was armed and fired right
        // away.
        assertEquals(
            ReminderRebuildPolicy.ScheduleAction.EXPIRED,
            ReminderRebuildPolicy.scheduleAction("rem:a", now - 60_000L, now),
        )
    }

    @Test
    fun `a request whose trigger equals now is expired`() {
        // The Dart layer treats trigger <= now as expired, so the native
        // scheduling entry point has to use the same boundary.
        assertEquals(
            ReminderRebuildPolicy.ScheduleAction.EXPIRED,
            ReminderRebuildPolicy.scheduleAction("rem:a", now, now),
        )
    }

    @Test
    fun `a request without an id is invalid`() {
        assertEquals(
            ReminderRebuildPolicy.ScheduleAction.INVALID,
            ReminderRebuildPolicy.scheduleAction("", now + 60_000L, now),
        )
    }

    @Test
    fun `a request without a trigger is invalid`() {
        assertEquals(
            ReminderRebuildPolicy.ScheduleAction.INVALID,
            ReminderRebuildPolicy.scheduleAction("rem:a", 0L, now),
        )
    }

    @Test
    fun `the scheduling entry point and the rebuild share the expired boundary`() {
        // Both entry points have to judge one trigger the same way, so a
        // reminder is never refused by one path and armed by the other.
        val triggers = listOf(now - 60_000L, now, now + 1L, now + 60_000L)
        for (trigger in triggers) {
            val expired = ReminderRebuildPolicy.isExpired(trigger, now)
            assertEquals(
                expired,
                ReminderRebuildPolicy.scheduleAction("rem:a", trigger, now) ==
                    ReminderRebuildPolicy.ScheduleAction.EXPIRED,
            )
            assertEquals(
                expired,
                ReminderRebuildPolicy.actionFor(reminder("rem:a", trigger), now) ==
                    ReminderRebuildPolicy.Action.EXPIRE,
            )
        }
    }
}
