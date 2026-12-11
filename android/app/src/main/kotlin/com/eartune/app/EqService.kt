package com.eartune.app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.bluetooth.BluetoothDevice
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.ServiceInfo
import android.media.AudioDeviceCallback
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.media.audiofx.AudioEffect
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.app.ServiceCompat
import androidx.core.content.ContextCompat

/**
 * Keeps the equalizer working while you use other apps, and switches to a
 * device's saved setting when that device connects - even if EarTune's
 * screen is closed.
 *
 * Android only lets this kind of long-running "foreground service" exist if
 * it shows a notification, so you will see a small EarTune notification
 * while the equalizer is ON.
 */
class EqService : Service() {

    companion object {
        private const val TAG = "EqService"
        private const val CHANNEL_ID = "eartune_equalizer"
        private const val NOTIFICATION_ID = 1

        /** True while the service is running. */
        @Volatile
        var isRunning = false
            private set

        /** Starts the service (safe to call many times). */
        fun start(context: Context) {
            if (isRunning) return
            try {
                ContextCompat.startForegroundService(
                    context, Intent(context, EqService::class.java)
                )
            } catch (e: Exception) {
                // Android 12+ blocks starting from the background. The
                // equalizer still works while the app is open.
                Log.w(TAG, "Could not start service", e)
            }
        }

        fun stop(context: Context) {
            isRunning = false
            context.stopService(Intent(context, EqService::class.java))
        }
    }

    private val handler = Handler(Looper.getMainLooper())
    private var lastOutputId: String? = null

    /** Called by Android when headphones / speakers are added or removed. */
    private val deviceCallback = object : AudioDeviceCallback() {
        override fun onAudioDevicesAdded(addedDevices: Array<out AudioDeviceInfo>?) = checkOutput()
        override fun onAudioDevicesRemoved(removedDevices: Array<out AudioDeviceInfo>?) = checkOutput()
    }

    /** Listens to messages ("broadcasts") from music apps and Bluetooth. */
    private val receiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            when (intent.action) {
                // A music app (e.g. Spotify) started a new audio session.
                AudioEffect.ACTION_OPEN_AUDIO_EFFECT_CONTROL_SESSION ->
                    EqEngine.attachSession(intent.getIntExtra(AudioEffect.EXTRA_AUDIO_SESSION, 0))

                // A music app closed its audio session.
                AudioEffect.ACTION_CLOSE_AUDIO_EFFECT_CONTROL_SESSION ->
                    EqEngine.detachSession(intent.getIntExtra(AudioEffect.EXTRA_AUDIO_SESSION, 0))

                // A Bluetooth device connected. The sound route switches a
                // moment later, so we wait 1.5 seconds before checking.
                BluetoothDevice.ACTION_ACL_CONNECTED ->
                    handler.postDelayed({ checkOutput() }, 1500)
            }
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        isRunning = true

        // Apply the last setting the user chose. This matters when Android
        // restarts the service after the app was closed.
        EqEngine.update(NativeStore.lastEnabled(this), NativeStore.lastGains(this))

        // Remember what is playing now; we only react to CHANGES.
        lastOutputId = AudioOutputs.current(this).id

        val audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        audio.registerAudioDeviceCallback(deviceCallback, handler)

        val filter = IntentFilter().apply {
            addAction(AudioEffect.ACTION_OPEN_AUDIO_EFFECT_CONTROL_SESSION)
            addAction(AudioEffect.ACTION_CLOSE_AUDIO_EFFECT_CONTROL_SESSION)
            addAction(BluetoothDevice.ACTION_ACL_CONNECTED)
        }
        // EXPORTED: these messages come from other apps and from Android.
        ContextCompat.registerReceiver(this, receiver, filter, ContextCompat.RECEIVER_EXPORTED)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        // Android needs the notification within a few seconds of starting.
        startInForeground()
        // START_STICKY: if Android kills us to save memory, restart later.
        return START_STICKY
    }

    override fun onDestroy() {
        isRunning = false
        handler.removeCallbacksAndMessages(null)
        val audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        audio.unregisterAudioDeviceCallback(deviceCallback)
        try {
            unregisterReceiver(receiver)
        } catch (e: IllegalArgumentException) {
            // Was not registered; nothing to do.
        }
        // Only free the equalizer if the user switched it off.
        if (!EqEngine.enabled) EqEngine.releaseAll()
        super.onDestroy()
    }

    /**
     * If the output changed to a device the user saved, load its setting.
     */
    private fun checkOutput() {
        val output = AudioOutputs.current(this)
        if (output.id == lastOutputId) return
        lastOutputId = output.id

        val savedGains = NativeStore.gainsForDevice(this, output.id) ?: return
        EqEngine.update(EqEngine.enabled, savedGains)
        NativeStore.saveLast(this, EqEngine.enabled, savedGains)
        updateNotification("Using your setting for ${output.name}")
    }

    // ---------------- Notification ----------------

    private fun startInForeground() {
        createChannel()
        val type = if (Build.VERSION.SDK_INT >= 34) {
            ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
        } else {
            0
        }
        ServiceCompat.startForeground(
            this, NOTIFICATION_ID, buildNotification("Equalizer is on"), type
        )
    }

    private fun updateNotification(text: String) {
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        manager.notify(NOTIFICATION_ID, buildNotification(text))
    }

    private fun buildNotification(text: String): Notification {
        // Tapping the notification opens EarTune.
        val openApp = PendingIntent.getActivity(
            this, 0,
            Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_equalizer)
            .setContentTitle("EarTune")
            .setContentText(text)
            .setContentIntent(openApp)
            .setOngoing(true)
            .setSilent(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .build()
    }

    private fun createChannel() {
        // Notification channels exist from Android 8 (API 26), our minimum.
        val channel = NotificationChannel(
            CHANNEL_ID, "Equalizer running", NotificationManager.IMPORTANCE_LOW
        ).apply { description = "Shown while EarTune's equalizer is on" }
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        manager.createNotificationChannel(channel)
    }
}
