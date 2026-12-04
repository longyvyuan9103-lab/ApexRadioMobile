package dev.apexradio.apex_radio

import android.os.Debug
import android.os.Handler
import android.os.Looper
import android.os.StatFs
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import java.security.MessageDigest
import java.util.zip.ZipFile

class MainActivity : FlutterActivity() {
    private val channelName = "dev.apexradio.apex_radio/f1db_poc"
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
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
                        output.write(buffer, 0, count)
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
