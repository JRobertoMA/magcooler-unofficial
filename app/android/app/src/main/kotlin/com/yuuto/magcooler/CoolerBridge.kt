// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

package com.yuuto.magcooler

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Mantiene un único motor Flutter (y con él la conexión BLE, que vive en Dart con universal_ble) aunque se cierre
 * la actividad, y comunica Dart con el servicio, la notificación, la burbuja y el widget.
 */
object CoolerBridge {
    private const val ENGINE_ID = "main"
    private const val CHANNEL = "magcooler/status"
    private const val PREFS = "magcooler_native"
    private const val KEY_OVERLAY = "overlay"

    private var channel: MethodChannel? = null
    private lateinit var appContext: Context
    var activity: Activity? = null
    private val main = Handler(Looper.getMainLooper())
    private val io = java.util.concurrent.Executors.newSingleThreadExecutor()

    fun engine(context: Context): FlutterEngine {
        FlutterEngineCache.getInstance().get(ENGINE_ID)?.let { return it }
        appContext = context.applicationContext
        val engine = FlutterEngine(appContext)
        channel = MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL).also {
            it.setMethodCallHandler(::onCall)
        }
        com.yuuto.magcooler.update.AppUpdater.attach(engine, appContext)
        engine.dartExecutor.executeDartEntrypoint(DartExecutor.DartEntrypoint.createDefault())
        FlutterEngineCache.getInstance().put(ENGINE_ID, engine)
        return engine
    }

    /** Orden de la notificación, el widget o la burbuja para Dart (p. ej. "work:next"). */
    fun sendAction(cmd: String) = main.post { channel?.invokeMethod("action", cmd) }

    fun overlayEnabled(ctx: Context) =
        ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getBoolean(KEY_OVERLAY, false)

    fun setOverlayEnabled(ctx: Context, on: Boolean) {
        ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putBoolean(KEY_OVERLAY, on).apply()
        CoolerService.instance?.refreshOverlay()
        main.post { channel?.invokeMethod("overlay", on) }
    }

    fun canDrawOverlays(ctx: Context) = Settings.canDrawOverlays(ctx)

    /** Nombre que el usuario ve en Ajustes (p. ej. «Lenovo Tab P12»); si no hay, fabricante + modelo. */
    private fun deviceName(ctx: Context): String {
        val custom = Settings.Global.getString(ctx.contentResolver, Settings.Global.DEVICE_NAME)
        if (!custom.isNullOrBlank()) return custom.trim()
        val maker = Build.MANUFACTURER.replaceFirstChar { it.uppercase() }
        return if (Build.MODEL.startsWith(Build.MANUFACTURER, ignoreCase = true)) Build.MODEL else "$maker ${Build.MODEL}"
    }

    private fun onCall(call: MethodCall, result: MethodChannel.Result) {
        val ctx = appContext
        when (call.method) {
            "start" -> {
                CoolerService.start(ctx)
                result.success(null)
            }
            "stop" -> {
                CoolerService.stop(ctx)
                result.success(null)
            }
            "update" -> {
                @Suppress("UNCHECKED_CAST")
                val data = (call.arguments as? Map<String, Any?>) ?: emptyMap()
                CoolerService.instance?.update(data)
                result.success(null)
            }
            "getOverlay" -> result.success(overlayEnabled(ctx) && canDrawOverlays(ctx))
            "setOverlay" -> {
                val on = call.arguments == true
                if (on && !canDrawOverlays(ctx)) {
                    val i = Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, Uri.parse("package:${ctx.packageName}"))
                        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    ctx.startActivity(i)
                    result.success(false)
                } else {
                    setOverlayEnabled(ctx, on)
                    result.success(on)
                }
            }
            "requestNotifications" -> {
                val a = activity
                if (Build.VERSION.SDK_INT >= 33 && a != null) {
                    a.requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 41)
                }
                result.success(null)
            }
            "toast" -> {
                android.widget.Toast.makeText(ctx, call.arguments as? String ?: "", android.widget.Toast.LENGTH_LONG).show()
                result.success(null)
            }
            "deviceName" -> result.success(deviceName(ctx))
            "appVersion" -> result.success(
                ctx.packageManager.getPackageInfo(ctx.packageName, 0).versionName ?: ""
            )
            "openUrl" -> {
                val url = call.arguments as? String
                if (url != null && (url.startsWith("https://") || url.startsWith("http://"))) {
                    val i = Intent(Intent.ACTION_VIEW, Uri.parse(url)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    try {
                        ctx.startActivity(i)
                    } catch (_: android.content.ActivityNotFoundException) {}
                }
                result.success(null)
            }
            "thermal" -> io.execute {
                val data = TabletThermal.sample(ctx)
                main.post { result.success(data) }
            }
            else -> result.notImplemented()
        }
    }
}
