// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

package com.yuuto.magcooler

import android.annotation.SuppressLint
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Rect
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.IBinder
import android.util.TypedValue
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.widget.LinearLayout
import android.widget.TextView
import kotlin.math.abs
import kotlin.math.max

/** Servicio en primer plano: mantiene vivo el proceso (y la conexión BLE) y muestra el estado. */
class CoolerService : Service() {
    companion object {
        const val ACTION_CMD = "com.yuuto.magcooler.CMD"
        const val EXTRA_CMD = "cmd"
        private const val CHANNEL_ID = "estado"
        private const val NOTIF_ID = 1

        var instance: CoolerService? = null
            private set

        fun start(ctx: Context) {
            ctx.startForegroundService(Intent(ctx, CoolerService::class.java))
        }

        fun stop(ctx: Context) {
            ctx.stopService(Intent(ctx, CoolerService::class.java))
        }

        fun cmdIntent(ctx: Context, cmd: String, code: Int): PendingIntent = PendingIntent.getService(
            ctx, code,
            Intent(ctx, CoolerService::class.java).setAction(ACTION_CMD).putExtra(EXTRA_CMD, cmd),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )

        fun openAppIntent(ctx: Context): PendingIntent = PendingIntent.getActivity(
            ctx, 0,
            Intent(ctx, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
    }

    var data: Map<String, Any?> = emptyMap()
        private set

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        instance = this
        val nm = getSystemService(NotificationManager::class.java)
        nm.createNotificationChannel(
            NotificationChannel(CHANNEL_ID, getString(R.string.channel_status), NotificationManager.IMPORTANCE_LOW).apply {
                setShowBadge(false)
            },
        )
        val n = buildNotification()
        if (Build.VERSION.SDK_INT >= 29) {
            startForeground(NOTIF_ID, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_CONNECTED_DEVICE)
        } else {
            startForeground(NOTIF_ID, n)
        }
        refreshOverlay()
        CoolerWidget.renderAll(this)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_CMD) {
            when (val cmd = intent.getStringExtra(EXTRA_CMD)) {
                "overlay:toggle" -> CoolerBridge.setOverlayEnabled(this, !CoolerBridge.overlayEnabled(this))
                null -> {}
                else -> CoolerBridge.sendAction(cmd)
            }
        }
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        hideOverlay()
        instance = null
        CoolerWidget.renderAll(this)
        super.onDestroy()
    }

    fun update(d: Map<String, Any?>) {
        if (d == data) return
        data = d
        getSystemService(NotificationManager::class.java).notify(NOTIF_ID, buildNotification())
        overlayTexts()
        CoolerWidget.renderAll(this)
    }

    // ------------------------------------------------------------ textos

    private fun temp(key: String) = (data[key] as? Number)?.let { "${it.toInt()} °C" } ?: "--"

    fun headline(): String = when (data["link"]) {
        "connected" -> "❄ ${temp("cold")} · ${data["work"] ?: ""}"
        "connecting" -> getString(R.string.status_reconnecting)
        else -> getString(R.string.status_disconnected)
    }

    fun detail(): String {
        if (data["link"] != "connected") return "MagCooler 6Pro"
        val rpm = (data["rpm"] as? Number)?.toInt()?.let { "$it rpm" } ?: "-- rpm"
        val w = (data["power"] as? Number)?.toInt()?.let { "$it W" } ?: "-- W"
        val volt = (data["volt"] as? Number)?.toInt()
        if (volt == 0) return getString(R.string.detail_no_fast_charge, rpm, w)
        val v = volt?.let { " · $it V" } ?: ""
        return getString(R.string.detail_line, rpm, w, v, temp("hot"), data["light"]?.toString() ?: "--")
    }

    private fun buildNotification(): Notification {
        fun action(title: String, cmd: String, code: Int) =
            Notification.Action.Builder(null, title, cmdIntent(this, cmd, code)).build()
        return Notification.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_cooler)
            .setContentTitle(headline())
            .setContentText(detail())
            .setContentIntent(openAppIntent(this))
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setShowWhen(false)
            .setCategory(Notification.CATEGORY_STATUS)
            .addAction(action(getString(R.string.action_next_mode), "work:next", 10))
            .addAction(action(getString(R.string.action_lights), "light:toggle", 11))
            // Android muestra como mucho 3 botones: la burbuja se activa desde la app.
            .addAction(action(getString(R.string.action_close), "close", 12))
            .build()
    }

    // ------------------------------------------------------------ burbuja

    private var overlay: LinearLayout? = null
    private var overlayTitle: TextView? = null
    private var overlayLine: TextView? = null
    private var overlayWarn: TextView? = null
    private var overlayBg: GradientDrawable? = null

    fun refreshOverlay() {
        if (CoolerBridge.overlayEnabled(this) && CoolerBridge.canDrawOverlays(this)) showOverlay() else hideOverlay()
        if (instance === this) {
            getSystemService(NotificationManager::class.java).notify(NOTIF_ID, buildNotification())
        }
    }

    private fun dp(v: Float) = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, v, resources.displayMetrics)

    @SuppressLint("ClickableViewAccessibility")
    private fun showOverlay() {
        if (overlay != null) return
        val wm = getSystemService(WindowManager::class.java)
        val prefs = getSharedPreferences("magcooler_native", MODE_PRIVATE)
        val pad = dp(10f).toInt()
        val title = TextView(this).apply {
            setTextColor(Color.parseColor("#2EE6C9"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 16f)
            paint.isFakeBoldText = true
        }
        val line = TextView(this).apply {
            setTextColor(Color.parseColor("#D0D6D9"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 11f)
        }
        val warn = TextView(this).apply {
            setTextColor(Color.parseColor("#FFB74D"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 11f)
            text = getString(R.string.bubble_no_fast_charge)
            visibility = View.GONE
        }
        val bg = GradientDrawable().apply {
            cornerRadius = dp(16f)
            setColor(Color.parseColor("#E6101418"))
        }
        val box = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(pad + pad / 2, pad, pad + pad / 2, pad)
            background = bg
            addView(title)
            addView(line)
            addView(warn)
        }
        val lp = WindowManager.LayoutParams(
            WindowManager.LayoutParams.WRAP_CONTENT,
            WindowManager.LayoutParams.WRAP_CONTENT,
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
            // Sin FLAG_LAYOUT_NO_LIMITS: al girar, Android mete en pantalla una posición que ya no cabe.
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE,
            PixelFormat.TRANSLUCENT,
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            x = prefs.getInt("overlay_x", dp(24f).toInt())
            y = prefs.getInt("overlay_y", dp(120f).toInt())
        }
        // La posición guardada puede ser de la otra orientación: se arrastra desde donde se ve.
        fun moveTo(x: Int, y: Int) {
            val area = Rect().also { box.getWindowVisibleDisplayFrame(it) }
            lp.x = x.coerceIn(0, max(0, area.width() - box.width))
            lp.y = y.coerceIn(0, max(0, area.height() - box.height))
        }
        var downX = 0f
        var downY = 0f
        var startX = 0
        var startY = 0
        box.setOnTouchListener { _, e ->
            when (e.action) {
                MotionEvent.ACTION_DOWN -> {
                    moveTo(lp.x, lp.y)
                    downX = e.rawX; downY = e.rawY; startX = lp.x; startY = lp.y
                    true
                }
                MotionEvent.ACTION_MOVE -> {
                    moveTo(startX + (e.rawX - downX).toInt(), startY + (e.rawY - downY).toInt())
                    wm.updateViewLayout(box, lp)
                    true
                }
                MotionEvent.ACTION_UP -> {
                    if (abs(e.rawX - downX) < dp(6f) && abs(e.rawY - downY) < dp(6f)) {
                        if (data["link"] != "connected") CoolerBridge.sendAction("connect")
                        openAppIntent(this).send()
                    } else {
                        prefs.edit().putInt("overlay_x", lp.x).putInt("overlay_y", lp.y).apply()
                    }
                    true
                }
                else -> false
            }
        }
        wm.addView(box, lp)
        overlay = box
        overlayTitle = title
        overlayLine = line
        overlayWarn = warn
        overlayBg = bg
        overlayTexts()
    }

    private fun overlayTexts() {
        val connected = data["link"] == "connected"
        fun deg(key: String) = (data[key] as? Number)?.let { "${it.toInt()}°" } ?: "--"
        overlayTitle?.text = if (connected) "❄ ${temp("cold")} · ${data["work"] ?: ""}" else headline()
        val tablet = getString(R.string.bubble_device_line, deg("back"), deg("cpu"), deg("battery"))
        overlayLine?.text = if (connected) {
            val rpm = (data["rpm"] as? Number)?.toInt() ?: "--"
            val w = (data["power"] as? Number)?.toInt() ?: "--"
            "$tablet\n$rpm rpm · $w W"
        } else {
            "$tablet\n${getString(R.string.tap_to_connect)}"
        }
        overlayWarn?.visibility =
            if (connected && (data["volt"] as? Number)?.toInt() == 0) View.VISIBLE else View.GONE
        // Borde según el estado térmico de Android: normal, leve/moderado, severo o peor.
        val status = (data["tstatus"] as? Number)?.toInt() ?: 0
        val (color, width) = when {
            status >= 3 -> "#FF5252" to 2f
            status >= 1 -> "#FFB74D" to 2f
            else -> "#552EE6C9" to 1f
        }
        overlayBg?.setStroke(dp(width).toInt(), Color.parseColor(color))
    }

    private fun hideOverlay() {
        overlay?.let { getSystemService(WindowManager::class.java).removeView(it) }
        overlay = null
        overlayTitle = null
        overlayLine = null
        overlayWarn = null
        overlayBg = null
    }
}
