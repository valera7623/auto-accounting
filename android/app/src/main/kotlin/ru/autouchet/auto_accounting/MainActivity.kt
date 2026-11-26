package ru.autouchet.auto_accounting

import android.app.Activity
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pendingZip: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "pickZip") {
                    pendingZip = result
                    val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = "application/zip"
                        putExtra(
                            Intent.EXTRA_MIME_TYPES,
                            arrayOf("application/zip", "application/octet-stream"),
                        )
                    }
                    startActivityForResult(intent, PICK_ZIP)
                } else {
                    result.notImplemented()
                }
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != PICK_ZIP) return
        val callback = pendingZip
        pendingZip = null
        if (callback == null) return
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            callback.success(null)
            return
        }
        try {
            contentResolver.openInputStream(uri).use { input ->
                if (input == null) {
                    callback.error("empty", "Не удалось прочитать архив", null)
                } else {
                    callback.success(input.readBytes())
                }
            }
        } catch (_: Exception) {
            callback.error("read", "Не удалось прочитать архив", null)
        }
    }

    companion object {
        private const val CHANNEL = "ru.autouchet.auto_accounting/backup"
        private const val PICK_ZIP = 48101
    }
}
