package com.example.spmusic

import android.app.Activity
import android.app.RecoverableSecurityException
import android.content.ContentUris
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.MediaStore
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    private var pendingResult: MethodChannel.Result? = null

    // Android 10 only: files still to delete once the user grants access.
    private var pendingQ: List<Uri> = emptyList()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Lets TaskKillService receive onTaskRemoved when the app is swiped away.
        startService(Intent(this, TaskKillService::class.java))
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DELETE_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method != "deleteAudio") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val ids = call.argument<List<String>>("ids")?.mapNotNull { it.toLongOrNull() }
                if (ids.isNullOrEmpty()) {
                    result.success(false)
                    return@setMethodCallHandler
                }
                deleteAudio(ids, result)
            }
    }

    private fun deleteAudio(ids: List<Long>, result: MethodChannel.Result) {
        if (pendingResult != null) {
            result.error("busy", "Another delete is already in progress", null)
            return
        }
        val uris = ids.map { ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, it) }
        try {
            when {
                // Android 11+: one system dialog covers every file, even ones
                // owned by other apps.
                Build.VERSION.SDK_INT >= Build.VERSION_CODES.R -> {
                    val request = MediaStore.createDeleteRequest(contentResolver, uris)
                    pendingResult = result
                    startIntentSenderForResult(request.intentSender, DELETE_REQUEST, null, 0, 0, 0)
                }
                Build.VERSION.SDK_INT == Build.VERSION_CODES.Q -> deleteOnQ(uris, result)
                else -> {
                    uris.forEach { contentResolver.delete(it, null, null) }
                    result.success(true)
                }
            }
        } catch (e: Exception) {
            pendingResult = null
            result.error("delete_failed", e.message, null)
        }
    }

    // Android 10: deleting a file this app does not own throws
    // RecoverableSecurityException; the user grants access, then we retry.
    private fun deleteOnQ(uris: List<Uri>, result: MethodChannel.Result) {
        for ((i, uri) in uris.withIndex()) {
            try {
                contentResolver.delete(uri, null, null)
            } catch (e: RecoverableSecurityException) {
                pendingResult = result
                pendingQ = uris.drop(i)
                startIntentSenderForResult(
                    e.userAction.actionIntent.intentSender, DELETE_REQUEST_Q, null, 0, 0, 0,
                )
                return
            }
        }
        result.success(true)
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        val result = pendingResult ?: return
        when (requestCode) {
            DELETE_REQUEST -> {
                pendingResult = null
                result.success(resultCode == Activity.RESULT_OK)
            }
            DELETE_REQUEST_Q -> {
                pendingResult = null
                if (resultCode != Activity.RESULT_OK) {
                    result.success(false)
                    return
                }
                val remaining = pendingQ
                pendingQ = emptyList()
                try {
                    deleteOnQ(remaining, result)
                } catch (e: Exception) {
                    result.error("delete_failed", e.message, null)
                }
            }
        }
    }

    private companion object {
        const val DELETE_CHANNEL = "dev.sunny.spmusic/media_delete"
        const val DELETE_REQUEST = 7001
        const val DELETE_REQUEST_Q = 7002
    }
}
