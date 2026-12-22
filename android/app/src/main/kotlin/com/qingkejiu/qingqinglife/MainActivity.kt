package com.qingkejiu.qingqinglife

import android.Manifest
import android.content.ContentValues
import android.content.pm.PackageManager
import android.graphics.BitmapFactory
import android.media.MediaScannerConnection
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL_NAME = "qingqinglife/image_saver"
        private const val METHOD_SAVE_IMAGE = "saveImage"
        private const val REQUEST_WRITE_STORAGE = 1001
        private const val ALBUM_NAME = "QingQingLife"
        private const val ERROR_PERMISSION_DENIED = "PERMISSION_DENIED"
        private const val ERROR_INVALID_IMAGE = "INVALID_IMAGE"
        private const val ERROR_SAVE_FAILED = "SAVE_FAILED"
    }

    private val executor = Executors.newSingleThreadExecutor()
    private var pendingSaveRequest: Triple<ByteArray, String, MethodChannel.Result>? = null

    private class InvalidImageException : Exception("图片格式无效")

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_NAME).setMethodCallHandler { call, result ->
            handleMethodCall(call, result)
        }
    }

    private fun handleMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != METHOD_SAVE_IMAGE) {
            result.notImplemented()
            return
        }
        val bytes = call.argument<ByteArray>("bytes")
        val fileName = call.argument<String>("fileName")
        if (bytes == null || bytes.isEmpty() || fileName.isNullOrBlank()) {
            result.error(ERROR_INVALID_IMAGE, "图片数据无效", null)
            return
        }
        // Android 10 以下写入公共相册目录需要存储权限，运行时申请后再保存。
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q && checkSelfPermission(Manifest.permission.WRITE_EXTERNAL_STORAGE) != PackageManager.PERMISSION_GRANTED) {
            if (pendingSaveRequest != null) {
                result.error(ERROR_SAVE_FAILED, "正在保存上一张图片", null)
                return
            }
            pendingSaveRequest = Triple(bytes, fileName, result)
            requestPermissions(arrayOf(Manifest.permission.WRITE_EXTERNAL_STORAGE), REQUEST_WRITE_STORAGE)
            return
        }
        saveImageAsync(bytes, fileName, result)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != REQUEST_WRITE_STORAGE) return
        val request = pendingSaveRequest ?: return
        pendingSaveRequest = null
        if (grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED) {
            saveImageAsync(request.first, request.second, request.third)
        } else {
            request.third.error(ERROR_PERMISSION_DENIED, "未授予存储权限", null)
        }
    }

    private fun saveImageAsync(bytes: ByteArray, fileName: String, result: MethodChannel.Result) {
        executor.execute {
            val error = try {
                saveImage(bytes, fileName)
                null
            } catch (e: Exception) {
                e
            }
            runOnUiThread {
                when (error) {
                    null -> result.success(null)
                    is InvalidImageException -> result.error(ERROR_INVALID_IMAGE, error.message, null)
                    else -> result.error(ERROR_SAVE_FAILED, error.message ?: "保存失败", null)
                }
            }
        }
    }

    private fun saveImage(bytes: ByteArray, fileName: String) {
        val options = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeByteArray(bytes, 0, bytes.size, options)
        val mimeType = options.outMimeType
        if (options.outWidth <= 0 || options.outHeight <= 0 || mimeType.isNullOrBlank()) {
            throw InvalidImageException()
        }
        val extension = when (mimeType) {
            "image/png" -> "png"
            "image/webp" -> "webp"
            "image/gif" -> "gif"
            "image/bmp" -> "bmp"
            else -> "jpg"
        }
        val displayName = "$fileName.$extension"

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val values = ContentValues().apply {
                put(MediaStore.Images.Media.DISPLAY_NAME, displayName)
                put(MediaStore.Images.Media.MIME_TYPE, mimeType)
                put(MediaStore.Images.Media.RELATIVE_PATH, "${Environment.DIRECTORY_PICTURES}/$ALBUM_NAME")
                put(MediaStore.Images.Media.IS_PENDING, 1)
            }
            val resolver = contentResolver
            val uri = resolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values) ?: throw IllegalStateException("无法创建相册文件")
            try {
                resolver.openOutputStream(uri)?.use { it.write(bytes) } ?: throw IllegalStateException("无法写入相册文件")
                val done = ContentValues().apply { put(MediaStore.Images.Media.IS_PENDING, 0) }
                resolver.update(uri, done, null, null)
            } catch (e: Exception) {
                resolver.delete(uri, null, null)
                throw e
            }
            return
        }

        @Suppress("DEPRECATION")
        val albumDir = File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_PICTURES), ALBUM_NAME)
        if (!albumDir.exists() && !albumDir.mkdirs()) {
            throw IllegalStateException("无法创建相册目录")
        }
        val file = File(albumDir, displayName)
        FileOutputStream(file).use { it.write(bytes) }
        MediaScannerConnection.scanFile(applicationContext, arrayOf(file.absolutePath), arrayOf(mimeType), null)
    }

    override fun onDestroy() {
        executor.shutdown()
        super.onDestroy()
    }
}
