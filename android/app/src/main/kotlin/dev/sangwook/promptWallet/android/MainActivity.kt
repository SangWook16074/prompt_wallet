package dev.sangwook.promptWallet.android

import android.content.Intent
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import dev.sangwook.promptWallet.android.keyboard.SnapshotStore
import java.io.File

class MainActivity : FlutterActivity() {
    private val snapshotChannelName = "dev.sangwook.promptwallet/snapshot"
    private val keyboardSettingsChannelName = "dev.sangwook.promptwallet/keyboard_settings"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, keyboardSettingsChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "open" -> {
                        try {
                            val intent = Intent(Settings.ACTION_INPUT_METHOD_SETTINGS)
                            intent.flags = Intent.FLAG_ACTIVITY_NEW_TASK
                            startActivity(intent)
                            result.success(null)
                        } catch (t: Throwable) {
                            result.error("no_settings", t.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, snapshotChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "write" -> {
                        val json = call.arguments as? String
                        if (json == null) {
                            result.error("bad_args", "expected String json", null)
                            return@setMethodCallHandler
                        }
                        try {
                            val file = File(applicationContext.filesDir, SnapshotStore.SNAPSHOT_FILE)
                            val tmp = File(applicationContext.filesDir, "${SnapshotStore.SNAPSHOT_FILE}.tmp")
                            tmp.writeText(json, Charsets.UTF_8)
                            if (!tmp.renameTo(file)) {
                                file.writeText(json, Charsets.UTF_8)
                                tmp.delete()
                            }
                            result.success(null)
                        } catch (t: Throwable) {
                            result.error("io_error", t.message, null)
                        }
                    }
                    "drain_usage" -> {
                        val file = File(applicationContext.filesDir, SnapshotStore.USAGE_INBOX_FILE)
                        if (!file.exists()) {
                            result.success(emptyList<String>())
                            return@setMethodCallHandler
                        }
                        val lines = try {
                            file.readLines(Charsets.UTF_8).filter { it.isNotBlank() }
                        } catch (_: Throwable) {
                            emptyList()
                        }
                        file.delete()
                        result.success(lines)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
