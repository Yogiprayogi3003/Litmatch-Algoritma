package id.yogidev.litmatch_algoritma

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.IBinder
import android.os.Handler
import android.os.Looper
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView

class FloatingBubbleService : Service() {
    private lateinit var windowManager: WindowManager
    private var bubble: TextView? = null
    private var panel: View? = null
    private lateinit var bubbleParams: WindowManager.LayoutParams
    private var panelParams: WindowManager.LayoutParams? = null
    private var candidateText: TextView? = null
    private val refreshHandler = Handler(Looper.getMainLooper())
    private val refreshRunnable = object : Runnable {
        override fun run() {
            candidateText?.text = candidateSummary()
            refreshHandler.postDelayed(this, 5_000L)
        }
    }
    private var downX = 0f
    private var downY = 0f
    private var startX = 0
    private var startY = 0
    private var dragged = false

    override fun onCreate() {
        super.onCreate()
        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager
        createNotificationChannel()
        startForeground(NOTIFICATION_ID, buildNotification())
        showBubble()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int = START_STICKY

    private fun overlayType(): Int {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        else WindowManager.LayoutParams.TYPE_PHONE
    }

    private fun candidateSummary(): String {
        val candidateCount = (getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE)
            .all["flutter.candidate-count"] as? Number)?.toInt()?.coerceIn(3, 5) ?: 3
        val names = linkedMapOf(
            "princess" to "👸 Putri", "boxing" to "🥊 Sarung tinju",
            "balloons" to "🎈 Balon", "ring" to "🛟 Pelampung",
            "bear" to "🧸 Boneka beruang", "camera" to "📸 Kamera",
            "crown" to "👑 Mahkota", "icecream" to "🍦 Es krim"
        )
        val multipliers = mapOf(
            "princess" to 15, "boxing" to 5, "balloons" to 5, "ring" to 5,
            "bear" to 10, "camera" to 25, "crown" to 45, "icecream" to 5
        )
        return try {
            val raw = getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE)
                .getString("flutter.litmatch-algoritma-v1", null) ?: return "Menunggu hasil ronde Batuice. Buka aplikasi untuk sinkronisasi."
            val array = org.json.JSONArray(raw)
            if (array.length() == 0) return "Belum ada hasil. Buka aplikasi untuk mulai mencatat."
            val history = (0 until array.length()).mapNotNull { i ->
                array.optJSONObject(i)?.takeIf { it.optString("source") == "batuice" && it.has("round") }
                    ?.optString("id")?.takeIf { names.containsKey(it) }
            }
            if (history.isEmpty()) return "Belum ada hasil ronde Batuice yang valid."
            val positions = names.keys.associateWith { id ->
                history.mapIndexedNotNull { index, value -> if (value == id) index else null }
            }
            val recent = names.keys.associateWith { id ->
                history.mapIndexed { index, value ->
                    if (value == id) Math.pow(0.97, (history.size - 1 - index).toDouble()) else 0.0
                }.sum()
            }
            val transition = names.keys.associateWith { 1.0 }.toMutableMap()
            for (i in 0 until history.size - 1) {
                if (history[i] == history.last()) {
                    val next = history[i + 1]
                    transition[next] = (transition[next] ?: 1.0) + 1.0
                }
            }
            val transitionTotal = transition.values.sum().coerceAtLeast(1.0)
            val maxRecent = (recent.values.maxOrNull() ?: 0.000001).coerceAtLeast(0.000001)
            val counts = names.keys.associateWith { id -> history.count { it == id } }
            val maxCount = (counts.values.maxOrNull() ?: 1).coerceAtLeast(1)
            names.keys.map { id ->
                val hits = positions[id] ?: emptyList()
                val pattern = if (hits.size < 2) 0.0 else {
                    val gaps = hits.zipWithNext { a, b -> b - a }
                    val averageGap = gaps.average().coerceAtLeast(1.0)
                    val currentGap = history.size - 1 - hits.last()
                    (1.0 - kotlin.math.abs(currentGap - averageGap) / averageGap).coerceIn(0.0, 1.0)
                }
                val score = 0.30 * ((recent[id] ?: 0.0) / maxRecent) +
                    0.30 * ((transition[id] ?: 1.0) / transitionTotal) +
                    0.25 * pattern +
                    0.15 * ((counts[id] ?: 0).toDouble() / maxCount)
                Pair(id, score)
            }.sortedByDescending { it.second }.take(candidateCount).mapIndexed { index, item ->
                "${index + 1}. ${names[item.first]} — ${multipliers[item.first]}× • skor ${"%.1f".format(item.second * 100)}"
            }.joinToString("\n")
        } catch (_: Exception) {
            "Tidak dapat membaca riwayat. Buka aplikasi utama untuk memeriksa data."
        }
    }

    private fun showBubble() {
        if (bubble != null) return
        bubbleParams = WindowManager.LayoutParams(
            dp(58), dp(58), overlayType(),
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            x = dp(14)
            y = dp(180)
        }
        val view = TextView(this).apply {
            text = "ML"
            textSize = 17f
            gravity = Gravity.CENTER
            setTextColor(Color.WHITE)
            typeface = Typeface.DEFAULT_BOLD
            background = GradientDrawable(
                GradientDrawable.Orientation.TL_BR,
                intArrayOf(Color.rgb(190, 91, 255), Color.rgb(91, 53, 190))
            ).apply { cornerRadius = dp(29).toFloat(); setStroke(dp(1), Color.argb(110, 235, 205, 255)) }
            elevation = dp(7).toFloat()
            contentDescription = "Buka Mentor Litmatch"
        }
        view.setOnTouchListener { _, event ->
            when (event.action) {
                MotionEvent.ACTION_DOWN -> {
                    downX = event.rawX; downY = event.rawY
                    startX = bubbleParams.x; startY = bubbleParams.y
                    dragged = false
                    true
                }
                MotionEvent.ACTION_MOVE -> {
                    val dx = (event.rawX - downX).toInt()
                    val dy = (event.rawY - downY).toInt()
                    if (kotlin.math.abs(dx) > dp(5) || kotlin.math.abs(dy) > dp(5)) dragged = true
                    bubbleParams.x = startX + dx
                    bubbleParams.y = startY + dy
                    windowManager.updateViewLayout(view, bubbleParams)
                    true
                }
                MotionEvent.ACTION_UP -> {
                    if (!dragged) {
                        togglePanel()
                    } else {
                        removePanel()
                        val screenWidth = resources.displayMetrics.widthPixels
                        bubbleParams.x = if (bubbleParams.x + dp(29) < screenWidth / 2) 0
                            else (screenWidth - dp(58)).coerceAtLeast(0)
                        windowManager.updateViewLayout(view, bubbleParams)
                    }
                    true
                }
                else -> false
            }
        }
        bubble = view
        windowManager.addView(view, bubbleParams)
    }

    private fun togglePanel() {
        if (panel != null) {
            removePanel()
            return
        }
        val content = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(12), dp(10), dp(12), dp(10))
            background = rounded(Color.rgb(32, 27, 57), dp(16).toFloat())
            elevation = dp(10).toFloat()
        }
        content.addView(TextView(this).apply {
            text = "✨ Mentor Litmatch"
            textSize = 14f
            setTextColor(Color.WHITE)
            typeface = Typeface.DEFAULT_BOLD
        })
        candidateText = TextView(this).apply {
            text = candidateSummary()
            textSize = 12f
            setTextColor(Color.rgb(235, 226, 255))
            setLineSpacing(dp(3).toFloat(), 1.0f)
            setPadding(0, dp(9), 0, dp(10))
        }
        content.addView(candidateText)
        refreshHandler.removeCallbacks(refreshRunnable)
        refreshHandler.postDelayed(refreshRunnable, 5_000L)
        content.addView(TextView(this).apply {
            text = "Sumber hasil: API Batuice"
            textSize = 11f
            setTextColor(Color.rgb(190, 235, 200))
            setPadding(0, dp(5), 0, dp(8))
        })
        val actions = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
        }
        actions.addView(actionButton("↻  Refresh") {
            candidateText?.text = candidateSummary()
        }, LinearLayout.LayoutParams(0, dp(38), 1f).apply { rightMargin = dp(5) })
        actions.addView(actionButton("Buka aplikasi") {
            val launch = packageManager.getLaunchIntentForPackage(packageName)
            if (launch != null) {
                launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                startActivity(launch)
            }
            removePanel()
        }, LinearLayout.LayoutParams(0, dp(38), 1f).apply { leftMargin = dp(5) })
        content.addView(actions, LinearLayout.LayoutParams(-1, dp(38)).apply { topMargin = dp(4) })

        val screenWidth = resources.displayMetrics.widthPixels
        val screenHeight = resources.displayMetrics.heightPixels
        val panelWidth = (screenWidth - dp(24)).coerceAtMost(dp(290)).coerceAtLeast(dp(240))
        val container: View = content
        val params = WindowManager.LayoutParams(
            panelWidth, WindowManager.LayoutParams.WRAP_CONTENT, overlayType(),
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            x = (bubbleParams.x - dp(110)).coerceIn(dp(8), (screenWidth - panelWidth - dp(8)).coerceAtLeast(dp(8)))
            y = (bubbleParams.y + dp(66)).coerceAtMost((screenHeight - dp(330)).coerceAtLeast(dp(24)))
        }
        panel = container
        panelParams = params
        windowManager.addView(container, params)
    }

    private fun actionButton(label: String, action: () -> Unit): TextView =
        TextView(this).apply {
            text = label
            textSize = 12f
            gravity = Gravity.CENTER
            setTextColor(Color.WHITE)
            background = rounded(Color.rgb(105, 79, 190), dp(10).toFloat())
            setOnClickListener { action() }
        }

    private fun removePanel() {
        refreshHandler.removeCallbacks(refreshRunnable)
        panel?.let { try { windowManager.removeView(it) } catch (_: Exception) {} }
        panel = null
        panelParams = null
    }

    private fun rounded(color: Int, radius: Float) = GradientDrawable().apply {
        setColor(color)
        cornerRadius = radius
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(CHANNEL_ID, "Floating Litmatch Algoritma", NotificationManager.IMPORTANCE_LOW)
            getSystemService(NotificationManager::class.java).createNotificationChannel(channel)
        }
    }

    private fun buildNotification(): Notification {
        val openIntent = packageManager.getLaunchIntentForPackage(packageName)
        val pending = openIntent?.let {
            PendingIntent.getActivity(this, 0, it, PendingIntent.FLAG_UPDATE_CURRENT or
                (if (Build.VERSION.SDK_INT >= 23) PendingIntent.FLAG_IMMUTABLE else 0))
        }
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
            Notification.Builder(this, CHANNEL_ID) else Notification.Builder(this)
        return builder.setContentTitle("Floating Litmatch Algoritma aktif")
            .setContentText("Bubble dapat digunakan di atas aplikasi lain.")
            .setSmallIcon(android.R.drawable.ic_menu_info_details)
            .setOngoing(true)
            .setContentIntent(pending)
            .build()
    }

    private fun dp(value: Int): Int = (value * resources.displayMetrics.density).toInt()

    override fun onDestroy() {
        refreshHandler.removeCallbacks(refreshRunnable)
        removePanel()
        bubble?.let { try { windowManager.removeView(it) } catch (_: Exception) {} }
        bubble = null
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    companion object {
        private const val CHANNEL_ID = "litmatch_floating_bubble"
        private const val NOTIFICATION_ID = 4812
    }
}