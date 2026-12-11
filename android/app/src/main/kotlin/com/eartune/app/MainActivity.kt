package com.eartune.app

import android.content.Context
import android.media.AudioDeviceCallback
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

/**
 * The bridge between the Flutter screens (Dart) and Android.
 *
 * Flutter sends messages on two "channels":
 *  - "eartune/equalizer"      : commands like "apply these slider values"
 *  - "eartune/device_events"  : a live feed of headphone connect/disconnect
 * The names must match lib/services/equalizer_channel.dart exactly.
 */
class MainActivity : FlutterActivity() {

    private val handler = Handler(Looper.getMainLooper())
    private var deviceCallback: AudioDeviceCallback? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        // ---- Commands from Flutter ----
        MethodChannel(messenger, "eartune/equalizer").setMethodCallHandler { call, result ->
            when (call.method) {
                "isSupported" -> result.success(EqEngine.isSupported())

                "apply" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    val gains = call.argument<List<Number>>("gains")
                        ?.map { it.toDouble() }?.toDoubleArray()
                        ?: DoubleArray(5)
                    result.success(apply(enabled, gains))
                }

                "currentOutput" -> result.success(AudioOutputs.current(this).toMap())

                "syncSavedDevices" -> {
                    NativeStore.saveDevicesJson(this, call.argument<String>("json") ?: "[]")
                    result.success(null)
                }

                else -> result.notImplemented()
            }
        }

        // ---- Live feed of device changes to Flutter ----
        EventChannel(messenger, "eartune/device_events").setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                    val callback = object : AudioDeviceCallback() {
                        override fun onAudioDevicesAdded(addedDevices: Array<out AudioDeviceInfo>?) =
                            events.success(AudioOutputs.current(this@MainActivity).toMap())

                        override fun onAudioDevicesRemoved(removedDevices: Array<out AudioDeviceInfo>?) =
                            events.success(AudioOutputs.current(this@MainActivity).toMap())
                    }
                    audioManager().registerAudioDeviceCallback(callback, handler)
                    deviceCallback = callback
                }

                override fun onCancel(arguments: Any?) {
                    deviceCallback?.let { audioManager().unregisterAudioDeviceCallback(it) }
                    deviceCallback = null
                }
            }
        )
    }

    override fun onDestroy() {
        deviceCallback?.let { audioManager().unregisterAudioDeviceCallback(it) }
        deviceCallback = null
        super.onDestroy()
    }

    /**
     * Applies the switch + sliders. When ON, the background service keeps it
     * working in other apps. When OFF, the service is stopped.
     * Returns false if this phone does not allow equalizer changes.
     */
    private fun apply(enabled: Boolean, gains: DoubleArray): Boolean {
        if (!EqEngine.isSupported()) return false

        NativeStore.saveLast(this, enabled, gains)
        EqEngine.update(enabled, gains)

        if (enabled) {
            EqService.start(this)
        } else {
            EqService.stop(this)
            EqEngine.releaseAll()
        }
        return true
    }

    private fun audioManager() = getSystemService(Context.AUDIO_SERVICE) as AudioManager
}
