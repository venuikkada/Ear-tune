package com.eartune.app

import android.media.audiofx.AudioEffect
import android.media.audiofx.Equalizer
import android.util.Log
import kotlin.math.ln

/**
 * The part that actually changes the sound, using Android's built-in
 * Equalizer (android.media.audiofx.Equalizer).
 *
 * It is an "object", which means there is only ever one of it in the app.
 * Both the screen (MainActivity) and the background service (EqService)
 * use this same one.
 *
 * How it reaches other apps' sound:
 *  1. A "global" equalizer on audio session 0 (the phone's main output).
 *  2. Music apps like Spotify and YouTube Music announce their own audio
 *     sessions; EqService catches those and we attach an equalizer to each.
 */
object EqEngine {
    private const val TAG = "EqEngine"

    /** Higher priority wins if another equalizer app is also running. */
    private const val PRIORITY = 1000

    /** The 5 band centres shown in the app, in Hz. Must match the Dart side. */
    private val APP_BANDS_HZ = doubleArrayOf(60.0, 230.0, 910.0, 3600.0, 14000.0)

    /** Current slider values in dB, one per app band. */
    var gainsDb = DoubleArray(APP_BANDS_HZ.size)
        private set

    var enabled = false
        private set

    private var globalEq: Equalizer? = null
    private val sessionEqs = mutableMapOf<Int, Equalizer>()
    private var supportedCache: Boolean? = null

    /**
     * Can this phone run an equalizer on the main output?
     * We find out by simply trying to create one.
     */
    @Synchronized
    fun isSupported(): Boolean {
        supportedCache?.let { return it }
        val hasEqEffect = try {
            AudioEffect.queryEffects()?.any { it.type == AudioEffect.EFFECT_TYPE_EQUALIZER } ?: false
        } catch (e: Exception) {
            false
        }
        val result = hasEqEffect && try {
            Equalizer(0, 0).release()
            true
        } catch (e: Exception) {
            // Some phones block session 0 or have no equalizer at all.
            Log.w(TAG, "Equalizer not available", e)
            false
        }
        supportedCache = result
        return result
    }

    /** Sets the switch and slider values, then applies them everywhere. */
    @Synchronized
    fun update(newEnabled: Boolean, newGainsDb: DoubleArray) {
        enabled = newEnabled
        gainsDb = newGainsDb.copyOf()

        if (enabled) {
            if (globalEq == null) globalEq = create(0)
        }
        globalEq?.let { applyTo(it) }
        sessionEqs.values.forEach { applyTo(it) }
    }

    /** A music app started playing: attach an equalizer to its session. */
    @Synchronized
    fun attachSession(sessionId: Int) {
        if (sessionId <= 0 || sessionEqs.containsKey(sessionId)) return
        create(sessionId)?.let {
            sessionEqs[sessionId] = it
            applyTo(it)
        }
    }

    /** A music app stopped: release its equalizer. */
    @Synchronized
    fun detachSession(sessionId: Int) {
        sessionEqs.remove(sessionId)?.release()
    }

    /** Frees every equalizer. Called when the service stops. */
    @Synchronized
    fun releaseAll() {
        globalEq?.release()
        globalEq = null
        sessionEqs.values.forEach { it.release() }
        sessionEqs.clear()
    }

    // ------------------------------------------------------------------

    private fun create(sessionId: Int): Equalizer? = try {
        Equalizer(PRIORITY, sessionId)
    } catch (e: Exception) {
        Log.w(TAG, "Could not create equalizer for session $sessionId", e)
        null
    }

    /**
     * Copies our 5 slider values onto the phone's equalizer.
     *
     * Phones do not all have the same bands (some have 5, some 10), so for
     * each phone band we work out a value from our 5 sliders. Frequencies
     * are compared on a log scale, the way our ears hear them.
     */
    private fun applyTo(eq: Equalizer) {
        try {
            val range = eq.bandLevelRange // in millibels, e.g. [-1500, 1500]
            val minLevel = range[0].toInt()
            val maxLevel = range[1].toInt()

            for (band in 0 until eq.numberOfBands) {
                val centreHz = eq.getCenterFreq(band.toShort()) / 1000.0 // milliHz -> Hz
                val db = gainAt(centreHz)
                val level = (db * 100).toInt().coerceIn(minLevel, maxLevel) // dB -> millibels
                eq.setBandLevel(band.toShort(), level.toShort())
            }
            eq.enabled = enabled
        } catch (e: Exception) {
            // Happens if another app took control of the equalizer.
            Log.w(TAG, "Could not apply equalizer settings", e)
        }
    }

    /** Works out the gain for any frequency from our 5 slider values. */
    private fun gainAt(hz: Double): Double {
        if (hz <= APP_BANDS_HZ.first()) return gainsDb.first()
        if (hz >= APP_BANDS_HZ.last()) return gainsDb.last()
        for (i in 0 until APP_BANDS_HZ.size - 1) {
            val lo = APP_BANDS_HZ[i]
            val hi = APP_BANDS_HZ[i + 1]
            if (hz in lo..hi) {
                // How far between the two sliders are we? (0.0 to 1.0)
                val t = (ln(hz) - ln(lo)) / (ln(hi) - ln(lo))
                return gainsDb[i] + t * (gainsDb[i + 1] - gainsDb[i])
            }
        }
        return 0.0
    }
}
