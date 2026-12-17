package com.meufoco.meu_foco

import android.app.AppOpsManager
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Process
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale

/**
 * Canal "meufoco/usage": lê do próprio Android quanto tempo cada app ficou aberto.
 * Instagram, TikTok etc. não têm API de tempo de uso; a fonte é o UsageStatsManager,
 * liberado pelo usuário em Configurações > Acesso ao uso.
 */
class MainActivity : FlutterActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "meufoco/usage").setMethodCallHandler { call, result ->
            when (call.method) {
                "hasPermission" -> result.success(hasUsagePermission())
                "openSettings" -> {
                    openUsageSettings()
                    result.success(null)
                }
                "usageByDay" -> {
                    val days = call.argument<Int>("days") ?: 7
                    val packages = call.argument<List<String>>("packages")?.toSet() ?: emptySet()
                    if (!hasUsagePermission() || packages.isEmpty()) {
                        result.success(emptyList<Map<String, Any>>())
                    } else {
                        // A leitura de eventos pode levar algumas centenas de ms: fora da thread de UI.
                        Thread {
                            val rows = usageByDay(days.coerceIn(1, 10), packages)
                            runOnUiThread { result.success(rows) }
                        }.start()
                    }
                }
                "installedPackages" -> {
                    val packages = call.argument<List<String>>("packages") ?: emptyList()
                    result.success(packages.filter { isInstalled(it) })
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun hasUsagePermission(): Boolean {
        val ops = getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q)
            ops.unsafeCheckOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), packageName)
        else @Suppress("DEPRECATION") ops.checkOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), packageName)
        return mode == AppOpsManager.MODE_ALLOWED
    }

    private fun openUsageSettings() {
        // Alguns aparelhos abrem direto na página do Meu Foco com o "package:"; outros não aceitam.
        val direct = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS, Uri.parse("package:$packageName"))
        try {
            startActivity(direct)
        } catch (_: Exception) {
            startActivity(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS))
        }
    }

    private fun isInstalled(pkg: String): Boolean = try {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU)
            packageManager.getPackageInfo(pkg, PackageManager.PackageInfoFlags.of(0))
        else @Suppress("DEPRECATION") packageManager.getPackageInfo(pkg, 0)
        true
    } catch (_: PackageManager.NameNotFoundException) {
        false
    }

    /**
     * Soma o tempo em primeiro plano por dia e app a partir dos eventos de abrir/fechar tela.
     * Mais preciso que queryAndAggregateUsageStats, que mistura intervalos na virada do dia.
     * Retorna [{day: "yyyy-MM-dd", package, seconds, opens}].
     */
    private fun usageByDay(days: Int, packages: Set<String>): List<Map<String, Any>> {
        val usm = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val start = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, 0); set(Calendar.MINUTE, 0); set(Calendar.SECOND, 0); set(Calendar.MILLISECOND, 0)
            add(Calendar.DAY_OF_YEAR, -(days - 1))
        }.timeInMillis
        val now = System.currentTimeMillis()

        val dayFormat = SimpleDateFormat("yyyy-MM-dd", Locale.US)
        val millis = HashMap<Pair<String, String>, Long>()
        val opens = HashMap<Pair<String, String>, Int>()
        val resumedAt = HashMap<String, Long>()
        val lastPausedAt = HashMap<String, Long>()

        // Reparte um intervalo entre os dias que ele atravessa (ex.: 23:50–00:10).
        fun addInterval(pkg: String, from: Long, to: Long) {
            var cursor = from
            while (cursor < to) {
                val cal = Calendar.getInstance().apply { timeInMillis = cursor }
                cal.set(Calendar.HOUR_OF_DAY, 0); cal.set(Calendar.MINUTE, 0); cal.set(Calendar.SECOND, 0); cal.set(Calendar.MILLISECOND, 0)
                cal.add(Calendar.DAY_OF_YEAR, 1)
                val end = minOf(to, cal.timeInMillis)
                val key = dayFormat.format(cursor) to pkg
                millis[key] = (millis[key] ?: 0L) + (end - cursor)
                cursor = end
            }
        }

        val events = usm.queryEvents(start, now)
        val event = UsageEvents.Event()
        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            val pkg = event.packageName ?: continue
            if (pkg !in packages) continue
            // 1 = ACTIVITY_RESUMED (antes MOVE_TO_FOREGROUND), 2 = ACTIVITY_PAUSED (antes MOVE_TO_BACKGROUND).
            when (event.eventType) {
                1 -> {
                    if (resumedAt[pkg] == null) resumedAt[pkg] = event.timeStamp
                    // Trocar de tela dentro do app gera pausa+retomada em segundos: não é nova abertura.
                    val paused = lastPausedAt[pkg]
                    if (paused == null || event.timeStamp - paused > OPEN_GAP_MS) {
                        val key = dayFormat.format(event.timeStamp) to pkg
                        opens[key] = (opens[key] ?: 0) + 1
                    }
                }
                2 -> {
                    resumedAt.remove(pkg)?.let { addInterval(pkg, it, event.timeStamp) }
                    lastPausedAt[pkg] = event.timeStamp
                }
            }
        }
        // App ainda aberto agora (ex.: o usuário está no Instagram e alternou para cá).
        for ((pkg, from) in resumedAt) addInterval(pkg, from, now)

        return (millis.keys + opens.keys).toSet().map { key ->
            mapOf(
                "day" to key.first,
                "package" to key.second,
                "seconds" to ((millis[key] ?: 0L) / 1000L).toInt(),
                "opens" to (opens[key] ?: 0),
            )
        }
    }

    private companion object {
        const val OPEN_GAP_MS = 30_000L
    }
}
