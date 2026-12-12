// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

package com.yuuto.magcooler.update

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageInfo
import android.content.pm.PackageInstaller
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import com.yuuto.magcooler.MainActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL
import java.security.MessageDigest
import kotlin.concurrent.thread

/** Error del actualizador con un código que Dart traduce (lib/update/update_controller.dart). */
class UpdateError(val code: String, val detail: String = "") : Exception("$code $detail")

/**
 * Descarga, verificación e instalación de versiones nuevas de la propia app desde GitHub Releases. La búsqueda de la
 * versión la hace Dart (lib/update/); aquí llega la APK elegida. Antes de instalar se comprueba el SHA‑256 que publica
 * GitHub, el paquete, el certificado de firma y el versionCode: una APK que no sea MagCooler firmada con la misma clave
 * nunca llega al instalador.
 */
object AppUpdater {
    private const val CHANNEL = "magcooler/update"
    private const val PREFS = "magcooler_update"
    private const val KEY_RELAUNCH = "relaunch"
    private const val ACTION_STATUS = "com.yuuto.magcooler.update.INSTALL_STATUS"

    private var channel: MethodChannel? = null
    private lateinit var appContext: Context
    private val main = Handler(Looper.getMainLooper())
    @Volatile private var cancelled = false

    fun attach(engine: FlutterEngine, context: Context) {
        appContext = context.applicationContext
        channel = MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL).also { it.setMethodCallHandler(::onCall) }
    }

    private fun emit(method: String, args: Any?) = main.post { channel?.invokeMethod(method, args) }

    private fun onCall(call: MethodCall, result: MethodChannel.Result) {
        val ctx = appContext
        when (call.method) {
            // La versión de depuración se firma con otra clave: puede buscar, pero no instalar.
            "canSelfUpdate" -> result.success(ctx.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE == 0)
            "appVersion" -> result.success(ctx.packageManager.getPackageInfo(ctx.packageName, 0).versionName ?: "")
            "canInstall" -> result.success(ctx.packageManager.canRequestPackageInstalls())
            "openPermissionSettings" -> { openPermissionSettings(ctx); result.success(null) }
            "cancel" -> { cancelled = true; result.success(null) }
            "download" -> {
                val url = call.argument<String>("url").orEmpty()
                val name = call.argument<String>("name").orEmpty()
                val size = call.argument<Number>("size")?.toLong() ?: 0L
                val sha = call.argument<String>("sha256").orEmpty().lowercase()
                cancelled = false
                thread(name = "actualizador") {
                    val r = runCatching {
                        val file = download(ctx, url, name, size)
                        emit("verifying", null)
                        verify(ctx, file, sha)
                        file.path
                    }
                    main.post {
                        r.onSuccess { result.success(it) }.onFailure {
                            val e = it as? UpdateError ?: UpdateError("io", it.message ?: it.javaClass.simpleName)
                            result.error(e.code, e.detail, null)
                        }
                    }
                }
            }
            "install" -> {
                val file = File(call.arguments as? String ?: "")
                when {
                    !file.isFile -> result.error("missing", "", null)
                    !ctx.packageManager.canRequestPackageInstalls() -> {
                        openPermissionSettings(ctx)
                        result.success("needsPermission")
                    }
                    else -> runCatching { install(ctx, file) }
                        .onSuccess { result.success("started") }
                        .onFailure { result.error("install", it.message ?: "", null) }
                }
            }
            else -> result.notImplemented()
        }
    }

    private fun openPermissionSettings(c: Context) {
        c.startActivity(
            Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:${c.packageName}"))
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        )
    }

    private fun userAgent(c: Context) =
        "MagCooler/" + (c.packageManager.getPackageInfo(c.packageName, 0).versionName ?: "0")

    /** Descarga la APK a la caché siguiendo la redirección de GitHub a su CDN (solo HTTPS, como mucho 5 saltos). */
    private fun download(c: Context, apkUrl: String, apkName: String, size: Long): File {
        val dir = File(c.cacheDir, "actualizaciones").apply { mkdirs() }
        dir.listFiles()?.forEach { it.delete() }
        val file = File(dir, apkName.replace(Regex("[^A-Za-z0-9._-]"), "_").ifEmpty { "update.apk" })
        var url = URL(apkUrl)
        if (url.protocol != "https") throw UpdateError("http", "0")
        repeat(5) {
            val conn = url.openConnection() as HttpURLConnection
            conn.instanceFollowRedirects = false
            conn.connectTimeout = 10_000
            conn.readTimeout = 30_000
            conn.setRequestProperty("User-Agent", userAgent(c))
            try {
                when (val code = conn.responseCode) {
                    in 300..399 -> {
                        val next = URL(url, conn.getHeaderField("Location") ?: throw UpdateError("http", "$code"))
                        if (next.protocol != "https") throw UpdateError("http", "$code")
                        url = next
                    }
                    200 -> {
                        val total = conn.contentLengthLong.takeIf { it > 0 } ?: size
                        var lastSent = 0L
                        conn.inputStream.use { input ->
                            file.outputStream().use { out ->
                                val buf = ByteArray(64 * 1024)
                                var done = 0L
                                while (true) {
                                    if (cancelled) { file.delete(); throw UpdateError("cancelled") }
                                    val n = input.read(buf)
                                    if (n < 0) break
                                    out.write(buf, 0, n)
                                    done += n
                                    // Como mucho un aviso por cada 1 % para no saturar el canal.
                                    if (total > 0 && (done - lastSent) * 100 >= total) {
                                        lastSent = done
                                        emit("progress", done.toDouble() / total)
                                    }
                                }
                            }
                        }
                        emit("progress", 1.0)
                        return file
                    }
                    else -> throw UpdateError("http", "$code")
                }
            } catch (e: IOException) {
                throw UpdateError("io", e.message ?: e.javaClass.simpleName)
            } finally {
                conn.disconnect()
            }
        }
        throw UpdateError("http", "310")
    }

    /** Comprobaciones antes de instalar; lanza [UpdateError] si algo no cuadra (y borra el archivo). */
    private fun verify(c: Context, file: File, expectedSha: String) {
        fun reject(code: String, detail: String = ""): Nothing { file.delete(); throw UpdateError(code, detail) }
        // 1. El archivo es exactamente el que publicó GitHub
        val sha = MessageDigest.getInstance("SHA-256").let { md ->
            file.inputStream().use { input ->
                val buf = ByteArray(64 * 1024)
                while (true) { val n = input.read(buf); if (n < 0) break; md.update(buf, 0, n) }
            }
            md.digest().joinToString("") { "%02x".format(it) }
        }
        if (expectedSha.isEmpty() || sha != expectedSha) reject("digest")
        val pm = c.packageManager
        val archive = archiveInfo(pm, file) ?: reject("notApk")
        // 2. Es MagCooler, 3. firmada con la misma clave, 4. y más nueva
        if (archive.packageName != c.packageName) reject("package", archive.packageName)
        val installed = installedInfo(pm, c.packageName)
        if (signers(archive).isEmpty() || signers(archive) != signers(installed)) reject("signature")
        if (archive.longVersionCode <= installed.longVersionCode) reject("version")
    }

    private fun archiveInfo(pm: PackageManager, file: File): PackageInfo? =
        if (Build.VERSION.SDK_INT >= 33) {
            pm.getPackageArchiveInfo(file.path, PackageManager.PackageInfoFlags.of(PackageManager.GET_SIGNING_CERTIFICATES.toLong()))
        } else {
            @Suppress("DEPRECATION") pm.getPackageArchiveInfo(file.path, PackageManager.GET_SIGNING_CERTIFICATES)
        }

    private fun installedInfo(pm: PackageManager, name: String): PackageInfo =
        if (Build.VERSION.SDK_INT >= 33) {
            pm.getPackageInfo(name, PackageManager.PackageInfoFlags.of(PackageManager.GET_SIGNING_CERTIFICATES.toLong()))
        } else {
            @Suppress("DEPRECATION") pm.getPackageInfo(name, PackageManager.GET_SIGNING_CERTIFICATES)
        }

    /** SHA‑256 de los certificados de firma (vacío si no se pueden leer: nunca coincide con la app). */
    private fun signers(p: PackageInfo): Set<String> {
        val info = p.signingInfo ?: return emptySet()
        val certs = if (info.hasMultipleSigners()) info.apkContentsSigners else info.signingCertificateHistory
        return certs.orEmpty().map { s ->
            MessageDigest.getInstance("SHA-256").digest(s.toByteArray()).joinToString("") { "%02x".format(it) }
        }.toSet()
    }

    /** Instala con PackageInstaller; Android siempre pide confirmar al usuario. */
    private fun install(c: Context, apk: File) {
        c.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putBoolean(KEY_RELAUNCH, true).apply()
        val installer = c.packageManager.packageInstaller
        val params = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL)
            .apply { setAppPackageName(c.packageName); setSize(apk.length()) }
        val id = installer.createSession(params)
        installer.openSession(id).use { session ->
            session.openWrite("magcooler.apk", 0, apk.length()).use { out ->
                apk.inputStream().use { it.copyTo(out) }
                session.fsync(out)
            }
            val intent = Intent(c, InstallReceiver::class.java).setAction(ACTION_STATUS)
            val pi = PendingIntent.getBroadcast(c, id, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE)
            session.commit(pi.intentSender)
        }
    }

    private fun takeRelaunch(c: Context): Boolean {
        val p = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        if (!p.getBoolean(KEY_RELAUNCH, false)) return false
        p.edit().putBoolean(KEY_RELAUNCH, false).apply()
        return true
    }

    /** Resultado de la sesión de instalación: pedir confirmación al usuario, o avisar a Dart del error. */
    class InstallReceiver : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            when (intent.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE)) {
                PackageInstaller.STATUS_PENDING_USER_ACTION -> {
                    @Suppress("DEPRECATION")
                    val confirm = intent.getParcelableExtra<Intent>(Intent.EXTRA_INTENT) ?: return
                    context.startActivity(confirm.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                }
                PackageInstaller.STATUS_SUCCESS -> Unit
                PackageInstaller.STATUS_FAILURE_ABORTED -> {
                    takeRelaunch(context)
                    emit("installFailed", mapOf("code" to "aborted", "detail" to ""))
                }
                else -> {
                    takeRelaunch(context)
                    emit("installFailed", mapOf(
                        "code" to "install",
                        "detail" to (intent.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE) ?: ""),
                    ))
                }
            }
        }
    }

    /**
     * La versión nueva acaba de reemplazar a la anterior. Si la actualización la lanzó la app, se vuelve a abrir
     * (Android lo permite si MagCooler tiene el permiso de mostrarse sobre otras apps; si no, no se abre).
     */
    class UpdatedReceiver : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            if (intent.action != Intent.ACTION_MY_PACKAGE_REPLACED || !takeRelaunch(context)) return
            runCatching {
                context.startActivity(
                    Intent(context, MainActivity::class.java)
                        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP),
                )
            }
        }
    }
}
