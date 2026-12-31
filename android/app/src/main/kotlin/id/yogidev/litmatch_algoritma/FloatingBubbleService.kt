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
    private var selectedSymbol = "princess"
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
        val names = linkedMapOf(
            "princess" to "👸 Putri", "boxing" to "🥊 Sarung tinju",
            "balloons" to "🎈 Balon", "ring" to "🛟 Pelampung",
            "bear" to "🧸 Boneka beruang", "camera" to "📸 Kamera",
            "crown" to "👑 Mahkota", "icecream" to "🍦 Es krim"
        )
        return try {
            val raw = getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE)
                .getString("flutter.litmatch-algoritma-v1", null) ?: return "Belum ada hasil. Buka aplikasi untuk mulai mencatat."
            val array = org.json.JSONArray(raw)
            if (array.length() == 0) return "Belum ada hasil. Buka aplikasi untuk mulai mencatat."
            val history = (0 until array.length()).mapNotNull { i ->
                array.optJSONObject(i)?.optString("id")?.takeIf { names.containsKey(it) }
            }
            if (history.isEmpty()) return "Belum ada hasil yang valid."
            val counts = names.keys.associateWith { id -> history.count { it == id } }
            val recent = names.keys.associateWith { 0.0 }.toMutableMap()
            val transitions = names.keys.associateWith { 0 }.toMutableMap()
            history.forEachIndexed { index, id ->
                recent[id] = (recent[id] ?: 0.0) + Math.pow(0.965, (history.size - 1 - index).toDouble())
            }
            val last = history.last()
            var transitionTotal = 0
            for (i in 0 until history.size - 1) {
                if (history[i] == last) {
                    val next = history[i + 1]
                    transitions[next] = (transitions[next] ?: 0) + 1
                    transitionTotal++
                }
            }
            val maxRecent = (recent.values.maxOrNull() ?: 1.0).coerceAtLeast(1.0)
            val maxCount = (counts.values.maxOrNull() ?: 1).coerceAtLeast(1)
            val maxTransition = (transitions.values.maxOrNull() ?: 1).coerceAtLeast(1)
            names.keys.map { id ->
                val countScore = (counts[id] ?: 0).toDouble() / maxCount
                val transitionScore = if (transitionTotal > 0)
                    (transitions[id] ?: 0).toDouble() / maxTransition else countScore
                val score = 0.55 * ((recent[id] ?: 0.0) / maxRecent) +
                    0.30 * transitionScore + 0.15 * countScore
                Pair(id, score)
            }.sortedByDescending { it.second }.take(3).mapIndexed { index, item ->
                "${index + 1}. ${names[item.first]} — ${"%.1f".format(item.second * 100)}%"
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
            text = "🔮"
            textSize = 27f
            gravity = Gravity.CENTER
            background = rounded(Color.rgb(119, 83, 224), dp(29).toFloat())
            elevation = dp(8).toFloat()
            contentDescription = "Buka floating Litmatch Algoritma"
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
        val container = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(16), dp(14), dp(16), dp(12))
            background = rounded(Color.rgb(32, 27, 57), dp(18).toFloat())
            elevation = dp(12).toFloat()
        }
        container.addView(TextView(this).apply {
            text = "🔮 Litmatch Algoritma"
            textSize = 16f
            setTextColor(Color.WHITE)
            typeface = Typeface.DEFAULT_BOLD
        })
        candidateText = TextView(this).apply {
            text = "3 kandidat berikutnya (estimasi):\n${candidateSummary()}"
            textSize = 13f
            setTextColor(Color.LTGRAY)
            setPadding(0, dp(8), 0, dp(8))
        }
        container.addView(candidateText)

        container.addView(TextView(this).apply {
            text = "Catat hasil terbaru"
            textSize = 14f
            setTextColor(Color.WHITE)
            typeface = Typeface.DEFAULT_BOLD
            setPadding(0, dp(8), 0, dp(6))
        })
        val symbolNames = linkedMapOf(
            "princess" to "👸 Putri", "boxing" to "🥊 Tinju",
            "balloons" to "🎈 Balon", "ring" to "🛟 Pelampung",
            "bear" to "🧸 Beruang", "camera" to "📸 Kamera",
            "crown" to "👑 Mahkota", "icecream" to "🍦 Es krim"
        )
        val symbolRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }
        symbolNames.forEach { (id, label) ->
            symbolRow.addView(actionButton(label) {
                selectedSymbol = id
                refreshSymbolSelection(symbolRow, symbolNames)
            }, LinearLayout.LayoutParams(dp(88), dp(42)).apply {
                marginEnd = dp(5)
            })
        }
        val symbolScroll = ScrollView(this).apply {
            isHorizontalScrollBarEnabled = false
            addView(symbolRow)
        }
        container.addView(symbolScroll)
        refreshSymbolSelection(symbolRow, symbolNames)
        container.addView(actionButton("＋ Simpan hasil") {
            saveSelectedResult()
        }, LinearLayout.LayoutParams(-1, dp(44)).apply {
            topMargin = dp(8)
            bottomMargin = dp(8)
        })

        val actions = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL }
        actions.addView(actionButton("Buka aplikasi") {
            val launch = packageManager.getLaunchIntentForPackage(packageName)?.apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            }
            if (launch != null) startActivity(launch)
            removePanel()
        }, LinearLayout.LayoutParams(0, dp(42), 1f))
        actions.addView(actionButton("Tutup bubble") {
            stopSelf()
        }, LinearLayout.LayoutParams(0, dp(42), 1f).apply { marginStart = dp(8) })
        container.addView(actions)

        val params = WindowManager.LayoutParams(
            dp(280), WindowManager.LayoutParams.WRAP_CONTENT, overlayType(),
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            x = (bubbleParams.x - dp(110)).coerceAtLeast(dp(8))
            y = (bubbleParams.y + dp(66)).coerceAtMost(resources.displayMetrics.heightPixels - dp(180))
        }
        panel = container
        panelParams = params
        windowManager.addView(container, params)
    }

    private fun refreshSymbolSelection(row: LinearLayout, names: Map<String, String>) {
        for (index in 0 until row.childCount) {
            val id = names.keys.elementAt(index)
            val button = row.getChildAt(index) as? TextView ?: continue
            button.background = rounded(
                if (id == selectedSymbol) Color.rgb(119, 83, 224) else Color.rgb(55, 49, 77),
                dp(10).toFloat()
            )
        }
    }

    private fun saveSelectedResult() {
        try {
            val prefs = getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE)
            val key = "flutter.litmatch-algoritma-v1"
            val old = prefs.getString(key, null)
            val history = if (old.isNullOrBlank()) org.json.JSONArray() else org.json.JSONArray(old)
            history.put(org.json.JSONObject().put("id", selectedSymbol).put("time", System.currentTimeMillis()))
            prefs.edit().putString(key, history.toString()).apply()
            candidateText?.text = "3 kandidat berikutnya (estimasi):\n${candidateSummary()}"
        } catch (_: Exception) {
            candidateText?.text = "Gagal menyimpan hasil. Coba buka aplikasi utama."
        }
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