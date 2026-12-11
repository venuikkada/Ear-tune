package com.eartune.app

import android.content.Context
import org.json.JSONArray

/**
 * A small copy of the user's settings kept on the Android side.
 *
 * Flutter is the main owner of the settings, but when the app is closed
 * Flutter is not running. The background service reads this copy so it can
 * still switch settings when headphones connect.
 */
object NativeStore {
    private const val FILE = "eartune_native"
    private const val KEY_DEVICES = "devices_json"
    private const val KEY_GAINS = "last_gains"
    private const val KEY_ENABLED = "last_enabled"

    private fun prefs(context: Context) =
        context.getSharedPreferences(FILE, Context.MODE_PRIVATE)

    fun saveDevicesJson(context: Context, json: String) {
        prefs(context).edit().putString(KEY_DEVICES, json).apply()
    }

    /** Returns the saved gains for a device id, or null if not saved. */
    fun gainsForDevice(context: Context, deviceId: String): DoubleArray? {
        val json = prefs(context).getString(KEY_DEVICES, null) ?: return null
        return try {
            val list = JSONArray(json)
            for (i in 0 until list.length()) {
                val item = list.getJSONObject(i)
                if (item.optString("id") == deviceId) {
                    val gains = item.getJSONArray("gains")
                    return DoubleArray(gains.length()) { gains.getDouble(it) }
                }
            }
            null
        } catch (e: Exception) {
            null
        }
    }

    fun saveLast(context: Context, enabled: Boolean, gains: DoubleArray) {
        prefs(context).edit()
            .putBoolean(KEY_ENABLED, enabled)
            .putString(KEY_GAINS, gains.joinToString(","))
            .apply()
    }

    fun lastEnabled(context: Context): Boolean = prefs(context).getBoolean(KEY_ENABLED, false)

    fun lastGains(context: Context): DoubleArray {
        val text = prefs(context).getString(KEY_GAINS, null) ?: return DoubleArray(5)
        val parts = text.split(",").mapNotNull { it.toDoubleOrNull() }
        return if (parts.size == 5) parts.toDoubleArray() else DoubleArray(5)
    }
}
