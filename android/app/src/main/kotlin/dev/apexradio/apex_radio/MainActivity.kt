package dev.apexradio.apex_radio

import android.content.ActivityNotFoundException
import android.content.Intent
import android.os.Debug
import android.os.Handler
import android.os.Looper
import android.os.StatFs
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import java.security.MessageDigest
import java.util.zip.ZipFile

class MainActivity : FlutterActivity() {
    private val channelName = "dev.apexradio.apex_radio/f1db_poc"
    private val calendarChannelName = "dev.apexradio.apex_radio/calendar"
    private val permissionChannelName = "dev.apexradio.apex_radio/permissions"
    private val reminderChannelName = "dev.apexradio.apex_radio/reminders"
    private val systemChannelName = "dev.apexradio.apex_radio/system"
    private val mainHandler = Handler(Looper.getMainLooper())

    private var reminderBridge: ReminderBridge? = null
    private var permissionsBridge: PermissionsBridge? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        MethodChannel(messenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "sha256" -> runAsync(result) {
                        val path = call.argument<String>("path")
                            ?: throw IllegalArgumentException("path is required")
                        sha256(path)
                    }
                    "availableBytes" -> runAsync(result) {
                        val path = call.argument<String>("path")
                            ?: throw IllegalArgumentException("path is required")
                        StatFs(path).availableBytes
                    }
                    "pssKb" -> runAsync(result) { Debug.getPss().toInt() }
                    "extractF1db" -> runAsync(result) {
                        val zipPath = call.argument<String>("zipPath")
                            ?: throw IllegalArgumentException("zipPath is required")
                        val outputPath = call.argument<String>("outputPath")
                            ?: throw IllegalArgumentException("outputPath is required")
                        extractF1db(zipPath, outputPath)
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(messenger, systemChannelName).setMethodCallHandler { call, result ->
            when (call.method) {
                "openNetworkSettings" -> {
                    try {
                        openNetworkSettings()
                        result.success(true)
                    } catch (error: Throwable) {
                        result.error("SYSTEM_SETTINGS_ERROR", error.message, null)
                    }
                }
                else -> result.notImplemented()
            }
        }

        val reminders = ReminderBridge(applicationContext)
        reminderBridge = reminders
        val calendar = CalendarBridge(applicationContext, packageName)
        val permissions = PermissionsBridge(this, reminders)
        permissionsBridge = permissions

        MethodChannel(messenger, calendarChannelName).setMethodCallHandler(calendar)
        MethodChannel(messenger, permissionChannelName).setMethodCallHandler(permissions)
        val reminderChannel = MethodChannel(messenger, reminderChannelName)
        reminderChannel.setMethodCallHandler(reminders)
        // The same channel carries the reminder events back to the Dart layer.
        ReminderBridge.attachEventChannel(reminderChannel)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        ReminderBridge.detachEventChannel()
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        if (permissionsBridge?.onRequestPermissionsResult(requestCode, grantResults) == true) {
            return
        }
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    /**
     * Opens the network page of the system settings.
     *
     * The pages are tried one after another, because a device may know only
     * one of them. When no page can be opened the reader is told, instead of
     * being left in front of a dead end.
     */
    private fun openNetworkSettings() {
        val pages = listOf(
            Intent(Settings.ACTION_WIRELESS_SETTINGS),
            Intent(Settings.ACTION_WIFI_SETTINGS),
            Intent(Settings.ACTION_SETTINGS),
        )
        for (page in pages) {
            try {
                startActivity(page)
                return
            } catch (error: ActivityNotFoundException) {
                // Try the next page of the system settings.
            }
        }
        throw IllegalStateException("No system settings page could be opened.")
    }

    private fun <T> runAsync(result: MethodChannel.Result, block: () -> T) {
        Thread {
            try {
                val value = block()
                mainHandler.post { result.success(value) }
            } catch (error: Throwable) {
                mainHandler.post {
                    result.error("F1DB_POC_NATIVE_ERROR", error.message, null)
                }
            }
        }.start()
    }

    private fun sha256(path: String): String {
        val digest = MessageDigest.getInstance("SHA-256")
        File(path).inputStream().buffered().use { input ->
            val buffer = ByteArray(1024 * 1024)
            while (true) {
                val count = input.read(buffer)
                if (count < 0) break
                digest.update(buffer, 0, count)
            }
        }
        return digest.digest().joinToString("") { "%02x".format(it) }
    }

    private fun extractF1db(zipPath: String, outputPath: String): Map<String, Any> {
        val digest = MessageDigest.getInstance("SHA-256")
        var bytes = 0L
        ZipFile(zipPath).use { archive ->
            val entries = archive.entries().toList()
            require(entries.size == 1) { "Expected exactly one ZIP member" }
            val entry = entries.single()
            require(entry.name == "f1db.db") { "Unexpected ZIP member: ${entry.name}" }
            require(!entry.isDirectory) { "Database member must be a file" }
            archive.getInputStream(entry).buffered().use { input ->
                FileOutputStream(outputPath, false).use { output ->
                    val buffer = ByteArray(1024 * 1024)
                    while (true) {
                        val count = input.read(buffer)
                        if (count < 0) break
                        digest.update(buffer, 0, count)
                        bytes += count
                    }
                    output.flush()
                    output.fd.sync()
                }
            }
        }
        return mapOf(
            "bytes" to bytes,
            "sha256" to digest.digest().joinToString("") { "%02x".format(it) }
        )
    }
}