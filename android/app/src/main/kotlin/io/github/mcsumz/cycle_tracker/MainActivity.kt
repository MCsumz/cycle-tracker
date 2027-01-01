package io.github.mcsumz.cycle_tracker

import android.app.ActivityManager
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.view.WindowManager.LayoutParams
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterFragmentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Bis die App sagt, dass keine Sperre an ist.
        showPreview(false)
        closeOthers()
    }

    /**
     * Nach einem Update kann „Öffnen“ im Installationsprogramm die App neben dem
     * Fenster starten, in dem das Update begann. Das alte geht dann zu, sonst
     * wäre sie zweimal offen.
     */
    @Suppress("DEPRECATION") // taskId gibt es erst ab Android 10
    private fun closeOthers() {
        for (task in getSystemService(ActivityManager::class.java).appTasks) {
            try {
                val info = task.taskInfo
                if (info.persistentId != taskId &&
                    info.baseIntent.component?.className == javaClass.name
                ) task.finishAndRemoveTask()
            } catch (e: IllegalArgumentException) {
                // Inzwischen von selbst zu.
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "cycle_tracker/preview")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "show" -> {
                        showPreview(call.arguments == true)
                        result.success(null)
                    }
                    "secure" -> {
                        if (call.arguments == true) window.addFlags(LayoutParams.FLAG_SECURE)
                        else window.clearFlags(LayoutParams.FLAG_SECURE)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "cycle_tracker/update")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "folder" -> result.success(updates.apply { mkdirs() }.path)
                        "install" -> {
                            install(call.arguments as String)
                            result.success(null)
                        }
                        "open" -> {
                            startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(call.arguments as String)))
                            result.success(null)
                        }
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("update", e.message, null)
                }
            }
    }

    private val updates get() = File(cacheDir, "updates")

    /** Öffnet die Installation von Android für die geladene Datei. */
    private fun install(path: String) {
        val file = File(path)
        require(file.parentFile?.canonicalFile == updates.canonicalFile)
        val uri = FileProvider.getUriForFile(this, "$packageName.updates", file)
        startActivity(
            Intent(Intent.ACTION_VIEW)
                .setDataAndType(uri, "application/vnd.android.package-archive")
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
        )
    }

    /** Vorschaubild in der Übersicht der offenen Apps. */
    private fun showPreview(show: Boolean) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            setRecentsScreenshotEnabled(show)
        }
    }
}
