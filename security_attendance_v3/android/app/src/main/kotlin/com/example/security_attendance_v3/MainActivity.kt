package com.example.security_attendance_v3

import android.app.Activity
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "security_attendance_v3/device"
    private val createCsvRequest = 4103
    private var exportResult: MethodChannel.Result? = null
    private var exportText: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val preferences = getSharedPreferences("security_v3", MODE_PRIVATE)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "load" -> result.success(preferences.getString("data", null))
                    "save" -> {
                        val data = call.arguments as? String
                        if (data != null && preferences.edit().putString("data", data).commit()) {
                            result.success(null)
                        } else {
                            result.error("SAVE_FAILED", "Local data could not be saved.", null)
                        }
                    }
                    "export" -> {
                        val name = call.argument<String>("name")
                        val text = call.argument<String>("text")
                        if (name == null || text == null || exportResult != null) {
                            result.error("EXPORT_UNAVAILABLE", "CSV export is unavailable.", null)
                        } else {
                            exportCsv(name, text, result)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    // Android-ийн файл сонгогч хэрэглэгчээс хадгалах байршлыг асууна.
    @Suppress("DEPRECATION")
    private fun exportCsv(name: String, text: String, result: MethodChannel.Result) {
        exportResult = result
        exportText = text
        try {
            val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                addCategory(Intent.CATEGORY_OPENABLE)
                type = "text/csv"
                putExtra(Intent.EXTRA_TITLE, name)
            }
            startActivityForResult(intent, createCsvRequest)
        } catch (error: Exception) {
            exportResult = null
            exportText = null
            result.error("EXPORT_FAILED", error.message, null)
        }
    }

    @Deprecated("Uses FlutterActivity's activity-result dispatch.")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != createCsvRequest) return
        val result = exportResult
        val text = exportText
        exportResult = null
        exportText = null
        if (result == null || text == null) return
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(false)
            return
        }
        try {
            val destination = checkNotNull(contentResolver.openOutputStream(uri))
            destination.use { it.write(text.toByteArray(Charsets.UTF_8)) }
            result.success(true)
        } catch (error: Exception) {
            result.error("EXPORT_FAILED", error.message, null)
        }
    }
}
