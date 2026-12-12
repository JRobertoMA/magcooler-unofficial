// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

package com.yuuto.magcooler

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.widget.RemoteViews

/** Widget 4×2: estado y botones de modo / luces. Sin conexión, cualquier toque abre la app. */
class CoolerWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        renderAll(context)
    }

    companion object {
        private val workButtons = listOf(
            R.id.w_oc to 0, R.id.w_smart to 1, R.id.w_silent to 2, R.id.w_custom to 3,
        )

        fun renderAll(ctx: Context) {
            val manager = AppWidgetManager.getInstance(ctx)
            val ids = manager.getAppWidgetIds(ComponentName(ctx, CoolerWidget::class.java))
            if (ids.isEmpty()) return
            val service = CoolerService.instance
            val data = service?.data ?: emptyMap()
            val connected = service != null && data["link"] == "connected"
            val views = RemoteViews(ctx.packageName, R.layout.widget_cooler)
            views.setTextViewText(R.id.w_title, service?.headline() ?: ctx.getString(R.string.status_disconnected))
            views.setTextViewText(
                R.id.w_detail,
                if (service == null) ctx.getString(R.string.tap_to_open) else service.detail(),
            )
            val open = CoolerService.openAppIntent(ctx)
            views.setOnClickPendingIntent(R.id.w_root, open)
            val workWire = (data["workWire"] as? Number)?.toInt()
            for ((i, pair) in workButtons.withIndex()) {
                val (id, wire) = pair
                views.setInt(
                    id, "setBackgroundResource",
                    if (connected && wire == workWire) R.drawable.widget_btn_on else R.drawable.widget_btn,
                )
                views.setOnClickPendingIntent(
                    id, if (connected) CoolerService.cmdIntent(ctx, "work:$wire", 20 + i) else open,
                )
            }
            val lightsOff = (data["lightWire"] as? Number)?.toInt() == 3
            views.setInt(
                R.id.w_light, "setBackgroundResource",
                if (connected && !lightsOff) R.drawable.widget_btn_on else R.drawable.widget_btn,
            )
            views.setOnClickPendingIntent(
                R.id.w_light, if (connected) CoolerService.cmdIntent(ctx, "light:toggle", 30) else open,
            )
            manager.updateAppWidget(ids, views)
        }
    }
}
