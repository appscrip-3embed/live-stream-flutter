package com.example.appscrip_live_stream_component

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.provider.Settings
import android.view.OrientationEventListener
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result

/** AppscripLiveStreamComponentPlugin */
class AppscripLiveStreamComponentPlugin : FlutterPlugin, MethodCallHandler {
  private lateinit var channel: MethodChannel
  private lateinit var orientationChannel: EventChannel
  private lateinit var appContext: Context

  override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
    appContext = flutterPluginBinding.applicationContext
    channel = MethodChannel(flutterPluginBinding.binaryMessenger, "appscrip_live_stream_component")
    channel.setMethodCallHandler(this)
    orientationChannel =
            EventChannel(
                    flutterPluginBinding.binaryMessenger,
                    "appscrip_live_stream_component/device_orientation"
            )
    orientationChannel.setStreamHandler(DeviceOrientationStreamHandler(appContext))
  }

  override fun onMethodCall(call: MethodCall, result: Result) {
    when (call.method) {
      "getPlatformVersion" -> result.success("Android ${android.os.Build.VERSION.RELEASE}")
      "heartTapFeedback" -> {
        performHeartTapFeedback(result)
      }
      "openAppSettings" -> {
        openAppSettings(result)
      }
      else -> result.notImplemented()
    }
  }

  override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
    channel.setMethodCallHandler(null)
    orientationChannel.setStreamHandler(null)
  }

  private fun openAppSettings(result: Result) {
    try {
      val intent =
              Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = Uri.fromParts("package", appContext.packageName, null)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
              }
      appContext.startActivity(intent)
      result.success(true)
    } catch (_: Throwable) {
      result.success(false)
    }
  }

  @Suppress("DEPRECATION")
  private fun getVibrator(context: Context): Vibrator? {
    return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
      val vm = context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
      vm?.defaultVibrator
    } else {
      context.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
    }
  }

  private fun performHeartTapFeedback(result: Result) {
    try {
      val vibrator = getVibrator(appContext)
      if (vibrator != null && vibrator.hasVibrator()) {
        vibrateHeartTap(vibrator)
      }
    } catch (_: Throwable) {
      // Never crash on vibration: NoSuchMethodError on some API 31+ OEM images, etc.
    }

    result.success(null)
  }

  /**
   * Medium-strength UI tap: [EFFECT_DOUBLE_CLICK] on API 30+, moderate one-shots below.
   *
   * Uses [Vibrator.vibrate] single-arg overload when the API 31+ two-arg overload is missing (some
   * devices report SDK 31+ but throw [NoSuchMethodError] for vibrate+attributes).
   */
  private fun vibrateHeartTap(vibrator: Vibrator) {
    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
      @Suppress("DEPRECATION") vibrator.vibrate(45)
      return
    }

    val effect: VibrationEffect =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
              VibrationEffect.createPredefined(VibrationEffect.EFFECT_DOUBLE_CLICK)
            } else {
              val amplitude =
                      if (vibrator.hasAmplitudeControl()) {
                        160
                      } else {
                        VibrationEffect.DEFAULT_AMPLITUDE
                      }
              VibrationEffect.createOneShot(50, amplitude)
            }

    try {
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
        try {
          val attrs =
                  VibrationAttributes.Builder().setUsage(VibrationAttributes.USAGE_TOUCH).build()
          vibrator.vibrate(effect, attrs)
        } catch (_: Throwable) {
          vibrator.vibrate(effect)
        }
      } else {
        vibrator.vibrate(effect)
      }
    } catch (_: Throwable) {
      try {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
          vibrator.vibrate(VibrationEffect.createOneShot(55, 160))
        } else {
          @Suppress("DEPRECATION") vibrator.vibrate(50)
        }
      } catch (_: Throwable) {}
    }
  }
}

/**
 * Streams the *physical* device orientation from the accelerometer, independent of the activity's
 * locked screen orientation, so the SDK can prompt a publisher holding the phone sideways.
 *
 * Uses hysteresis bands: the value only changes once the device is clearly inside a new
 * orientation, so it does not flap around the 45 degree boundaries.
 */
private class DeviceOrientationStreamHandler(private val context: Context) :
        EventChannel.StreamHandler {
  private var listener: OrientationEventListener? = null
  private var lastSent: String? = null

  override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
    listener?.disable()
    lastSent = null
    val created =
            object : OrientationEventListener(context) {
              override fun onOrientationChanged(degrees: Int) {
                // ORIENTATION_UNKNOWN: device is flat; keep the previous value.
                if (degrees == ORIENTATION_UNKNOWN) return
                val value = classify(degrees) ?: return
                if (value == lastSent) return
                lastSent = value
                events?.success(value)
              }
            }
    if (created.canDetectOrientation()) {
      created.enable()
      listener = created
    } else {
      // No accelerometer: report portrait so the SDK never blocks the stream.
      events?.success("portraitUp")
    }
  }

  override fun onCancel(arguments: Any?) {
    listener?.disable()
    listener = null
    lastSent = null
  }

  /** Returns null while the device sits between orientation bands. */
  private fun classify(degrees: Int): String? =
          when (degrees) {
            in 0..30, in 330..359 -> "portraitUp"
            in 60..120 -> "landscapeRight"
            in 150..210 -> "portraitDown"
            in 240..300 -> "landscapeLeft"
            else -> null
          }
}
