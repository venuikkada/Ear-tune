package com.eartune.app

import android.content.Context
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.os.Build

/** The headphones or speaker sound is playing on. */
data class AudioOutput(val id: String, val name: String, val kind: String) {
    /** Turned into a map so it can be sent to Flutter. */
    fun toMap(): Map<String, String> = mapOf("id" to id, "name" to name, "kind" to kind)

    companion object {
        val PHONE_SPEAKER = AudioOutput("speaker", "Phone speaker", "speaker")
    }
}

/** Finds out which audio output is in use right now. */
object AudioOutputs {

    // TYPE_BLE_HEADSET / TYPE_BLE_SPEAKER only exist on Android 12+,
    // so we use their raw numbers to stay compatible with Android 8.
    private const val TYPE_BLE_HEADSET = 26
    private const val TYPE_BLE_SPEAKER = 27

    private val BLUETOOTH_TYPES = setOf(
        AudioDeviceInfo.TYPE_BLUETOOTH_A2DP,
        TYPE_BLE_HEADSET,
        TYPE_BLE_SPEAKER,
    )

    private val WIRED_TYPES = setOf(
        AudioDeviceInfo.TYPE_WIRED_HEADPHONES,
        AudioDeviceInfo.TYPE_WIRED_HEADSET,
        AudioDeviceInfo.TYPE_USB_HEADSET,
        AudioDeviceInfo.TYPE_USB_DEVICE,
    )

    /**
     * Android sends music to Bluetooth first, then wired headphones,
     * then the speaker. We check in the same order.
     */
    fun current(context: Context): AudioOutput {
        val audio = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val outputs = audio.getDevices(AudioManager.GET_DEVICES_OUTPUTS)

        outputs.firstOrNull { it.type in BLUETOOTH_TYPES }?.let {
            val name = nameOf(it, "Bluetooth device")
            // The id is based on the name, so it stays the same every time.
            return AudioOutput("bt:$name", name, "bluetooth")
        }
        outputs.firstOrNull { it.type in WIRED_TYPES }?.let {
            val name = wiredName(it)
            return AudioOutput("wired:$name", name, "wired")
        }
        return AudioOutput.PHONE_SPEAKER
    }

    private fun nameOf(device: AudioDeviceInfo, fallback: String): String {
        val name = device.productName?.toString()?.trim().orEmpty()
        // Some phones report the phone's own model name for built-in jacks.
        return if (name.isEmpty() || name == Build.MODEL) fallback else name
    }

    private fun wiredName(device: AudioDeviceInfo): String = when (device.type) {
        AudioDeviceInfo.TYPE_USB_HEADSET, AudioDeviceInfo.TYPE_USB_DEVICE ->
            nameOf(device, "USB headphones")
        else -> nameOf(device, "Wired headphones")
    }
}
