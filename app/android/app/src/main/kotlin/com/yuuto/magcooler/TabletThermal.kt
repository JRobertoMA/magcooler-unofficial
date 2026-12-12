// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

package com.yuuto.magcooler

import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.BatteryManager
import android.os.Build
import android.os.PowerManager
import java.io.File

/**
 * Temperaturas de la propia tablet sin permisos especiales:
 * - batería (ACTION_BATTERY_CHANGED, siempre disponible),
 * - estado térmico y margen hasta el límite (PowerManager),
 * - zonas de /sys/class/thermal que SELinux deje leer a una app normal (depende del fabricante).
 */
object TabletThermal {
    private class Zone(val type: String, val file: File)

    private var zones: List<Zone>? = null
    private var lastHeadroomAt = 0L
    private var lastHeadroom: Float? = null

    private fun scan(): List<Zone> {
        val dirs = File("/sys/class/thermal").listFiles { f -> f.name.startsWith("thermal_zone") } ?: emptyArray()
        return dirs.mapNotNull { d ->
            try {
                val type = File(d, "type").readText().trim()
                val temp = File(d, "temp")
                temp.readText()
                Zone(type, temp)
            } catch (_: Exception) {
                null
            }
        }
    }

    private fun read(z: Zone): Double? = try {
        val v = z.file.readText().trim().toDouble()
        // La mayoría están en miligrados; algunas (p. ej. socd) son otra magnitud y se descartan.
        if (v > 1000) v / 1000.0 else null
    } catch (_: Exception) {
        null
    }

    /** Promedio de los núcleos: el máximo salta a 70–100 °C en ráfagas de un par de segundos. */
    private fun avgOf(prefixes: List<String>): Double? =
        // "cpu-hw-trip-*" no es un sensor: es el umbral de apagado (105 °C).
        zones!!.filter { z -> prefixes.any { z.type.startsWith(it) } && !z.type.contains("trip") }
            .mapNotNull(::read).filter { it in -40.0..150.0 }.takeIf { it.isNotEmpty() }?.average()

    private fun first(types: List<String>): Double? {
        for (t in types) {
            zones!!.firstOrNull { it.type == t }?.let(::read)?.let { return it }
        }
        return null
    }

    fun sample(ctx: Context): Map<String, Any?> {
        if (zones == null) zones = scan()
        val battery = ctx.registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
            ?.getIntExtra(BatteryManager.EXTRA_TEMPERATURE, Int.MIN_VALUE)
            ?.takeIf { it != Int.MIN_VALUE }?.let { it / 10.0 }
        val pm = ctx.getSystemService(PowerManager::class.java)
        // getThermalHeadroom no debe llamarse más de una vez por segundo.
        val now = System.currentTimeMillis()
        if (Build.VERSION.SDK_INT >= 30 && now - lastHeadroomAt >= 1500) {
            lastHeadroomAt = now
            lastHeadroom = pm.getThermalHeadroom(0).takeIf { !it.isNaN() }
        }
        return mapOf(
            "battery" to battery,
            "status" to pm.currentThermalStatus,
            "headroom" to lastHeadroom?.toDouble(),
            "cpu" to avgOf(listOf("cpu-", "cpullc")),
            "gpu" to avgOf(listOf("gpuss")),
            "back" to first(listOf("user_back_temp")),
            "skin" to first(listOf("user_front_temp", "user_temp", "skin-therm", "quiet-therm", "ap-therm")),
            "screen" to first(listOf("lcm-thermal")),
            "zones" to zones!!.size,
        )
    }
}
