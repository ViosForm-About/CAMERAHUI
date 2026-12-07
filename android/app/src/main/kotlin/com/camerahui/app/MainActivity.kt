package com.camerahui.app

import android.content.Context
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlin.math.atan

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.camerahui.app/native_camera"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getAvailableLenses" -> {
                        result.success(detectPhysicalLenses())
                    }
                    "getDeviceInfo" -> {
                        result.success(
                            mapOf(
                                "manufacturer" to Build.MANUFACTURER,
                                "model" to Build.MODEL,
                                "sdkInt" to Build.VERSION.SDK_INT,
                                "platform" to "android"
                            )
                        )
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /**
     * Mendeteksi lensa fisik (0.5x Ultra-Wide, 1x Wide, 2x/3x Telephoto)
     * di berbagai manufaktur Android (Samsung, Xiaomi, Oppo, Vivo, Pixel, dll).
     */
    private fun detectPhysicalLenses(): List<Map<String, Any>> {
        val lenses = mutableListOf<Map<String, Any>>()
        try {
            val manager = getSystemService(Context.CAMERA_SERVICE) as CameraManager
            for (cameraId in manager.cameraIdList) {
                val chars = manager.getCameraCharacteristics(cameraId)
                val facing = chars.get(CameraCharacteristics.LENS_FACING)
                val focalLengths = chars.get(CameraCharacteristics.LENS_INFO_AVAILABLE_FOCAL_LENGTHS)
                val sensorSize = chars.get(CameraCharacteristics.SENSOR_INFO_PHYSICAL_SIZE)

                var equivFocalMm = 26.0
                if (focalLengths != null && focalLengths.isNotEmpty() && sensorSize != null && sensorSize.width > 0f) {
                    val f = focalLengths[0].toDouble()
                    val fov = 2.0 * atan(sensorSize.width.toDouble() / (2.0 * f))
                    equivFocalMm = 36.0 / (2.0 * kotlin.math.tan(fov / 2.0))
                }

                val lensType = when {
                    facing == CameraCharacteristics.LENS_FACING_FRONT -> "front"
                    equivFocalMm < 19.0 -> "ultrawide_0.5x"
                    equivFocalMm > 42.0 -> "telephoto"
                    else -> "wide_1x"
                }

                lenses.add(
                    mapOf(
                        "id" to cameraId,
                        "facing" to (facing ?: -1),
                        "equivFocalMm" to equivFocalMm,
                        "type" to lensType,
                        "hasFlash" to (chars.get(CameraCharacteristics.FLASH_INFO_AVAILABLE) ?: false)
                    )
                )
            }
        } catch (e: Exception) {
            // Fallback handled in Dart layer
        }
        return lenses
    }
}
