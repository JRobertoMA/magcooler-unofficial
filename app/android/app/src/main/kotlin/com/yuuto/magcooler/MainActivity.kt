// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

package com.yuuto.magcooler

import android.content.Context
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    // El motor sobrevive a la actividad: si se cierra la ventana, la conexión sigue en el servicio.
    override fun provideFlutterEngine(context: Context): FlutterEngine = CoolerBridge.engine(context)

    override fun shouldDestroyEngineWithHost() = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        CoolerBridge.activity = this
    }

    override fun onDestroy() {
        if (CoolerBridge.activity === this) CoolerBridge.activity = null
        super.onDestroy()
    }
}
