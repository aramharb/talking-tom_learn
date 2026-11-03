package com.aramharb.mimo

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.gestures.detectDragGestures
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.translate
import androidx.compose.ui.graphics.drawscope.withTransform
import androidx.compose.ui.graphics.nativeCanvas
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.graphics.lerp
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.unit.sp
import androidx.compose.runtime.withFrameNanos
import kotlinx.coroutines.delay
import kotlin.math.abs
import kotlin.math.sign
import kotlin.random.Random

enum class Mood { NORMAL, HAPPY, SAD, SLEEP, EAT, THINK, DIZZY, LISTEN, DANCE, YAWN, SNEEZE, PURR, WAVE }
enum class Zone { HEAD, BELLY, FEET, EARS, NOSE, TAIL }

private class Particle(val emoji: String, val x: Float, val y: Float, val vx: Float, val born: Long)

/**
 * Mimo the teacher cat, drawn entirely with Canvas so the app needs no image assets.
 * Coordinates are in "units" where the cat is 100 units wide.
 */
@Composable
fun MimoCat(
    mood: Mood,
    talking: Boolean,
    fur: Color,
    hat: String,
    glass: String,
    neck: String,
    modifier: Modifier = Modifier,
    reactKey: Int = 0,
    earLevel: Float = 0f,
    onTap: (Zone) -> Unit = {},
    onDoubleTap: () -> Unit = {},
    onLongPress: (Zone) -> Unit = {},
    onPet: (Zone) -> Unit = {},
    onShake: () -> Unit = {}
) {
    val haptic = LocalHapticFeedback.current
    val curTap by rememberUpdatedState(onTap)
    val curDouble by rememberUpdatedState(onDoubleTap)
    val curLong by rememberUpdatedState(onLongPress)
    val curPet by rememberUpdatedState(onPet)
    val curShake by rememberUpdatedState(onShake)
    val inf = rememberInfiniteTransition(label = "idle")
    val breathe by inf.animateFloat(
        0f, 1f, infiniteRepeatable(tween(2200, easing = LinearEasing), RepeatMode.Reverse), label = "breathe"
    )
    val tail by inf.animateFloat(
        -1f, 1f, infiniteRepeatable(tween(900, easing = FastOutSlowInEasing), RepeatMode.Reverse), label = "tail"
    )
    val mouth by inf.animateFloat(
        0f, 1f, infiniteRepeatable(tween(170, easing = LinearEasing), RepeatMode.Reverse), label = "mouth"
    )

    var blink by remember { mutableStateOf(false) }
    LaunchedEffect(Unit) {
        while (true) {
            delay(Random.nextLong(2200, 5000))
            blink = true
            delay(130)
            blink = false
        }
    }

    val bounce = remember { Animatable(0f) }
    LaunchedEffect(reactKey) {
        if (reactKey > 0) {
            bounce.animateTo(1f, tween(110))
            bounce.animateTo(0f, spring(dampingRatio = 0.3f, stiffness = 300f))
        }
    }

    var look by remember { mutableStateOf(Offset.Zero) }
    LaunchedEffect(look) {
        if (look != Offset.Zero) {
            delay(1600)
            look = Offset.Zero
        }
    }

    val dance by inf.animateFloat(
        0f, 1f, infiniteRepeatable(tween(380, easing = FastOutSlowInEasing), RepeatMode.Reverse), label = "dance"
    )

    // floating hearts / sparkles
    var parts by remember { mutableStateOf(listOf<Particle>()) }
    var now by remember { mutableLongStateOf(0L) }
    LaunchedEffect(parts.isNotEmpty()) {
        while (parts.isNotEmpty()) {
            withFrameNanos { _ ->
                now = System.currentTimeMillis()
                parts = parts.filter { now - it.born < 1300L }
            }
        }
    }
    fun burst(emoji: String, n: Int, nx: Float, ny: Float) {
        val t = System.currentTimeMillis()
        now = t
        val fresh = List(n) { Particle(emoji, (nx + Random.nextFloat() * 0.2f - 0.1f).coerceIn(0.05f, 0.95f), ny, Random.nextFloat() * 2f - 1f, t) }
        parts = (parts + fresh).takeLast(24)
    }
    fun zoneAt(nx: Float, ny: Float): Zone = when {
        ny < 0.27f && (nx < 0.35f || nx > 0.65f) -> Zone.EARS
        kotlin.math.abs(nx - 0.5f) < 0.08f && ny in 0.44f..0.54f -> Zone.NOSE
        ny < 0.66f -> Zone.HEAD
        nx > 0.78f && ny in 0.5f..0.86f -> Zone.TAIL
        ny < 0.88f -> Zone.BELLY
        else -> Zone.FEET
    }

    Box(
        modifier
            .aspectRatio(0.79f)
            .pointerInput(Unit) {
                detectTapGestures(
                    onLongPress = { off ->
                        val nx = off.x / size.width
                        val ny = off.y / size.height
                        haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                        burst("💗", 4, nx, ny)
                        curLong(zoneAt(nx, ny))
                    },
                    onDoubleTap = { off ->
                        haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                        burst("⭐", 5, off.x / size.width, off.y / size.height)
                        curDouble()
                    },
                    onTap = { off ->
                        val nx = off.x / size.width
                        val ny = off.y / size.height
                        look = Offset(((nx - 0.5f) * 2f).coerceIn(-1f, 1f), ((ny - 0.4f) * 2f).coerceIn(-1f, 1f))
                        val z = zoneAt(nx, ny)
                        haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove)
                        burst(if (z == Zone.NOSE) "💨" else "✨", 2, nx, ny)
                        curTap(z)
                    }
                )
            }
            .pointerInput(Unit) {
                // stroking = petting, quick back-and-forth = shaking Mimo
                var acc = 0f
                var lastDx = 0f
                var reversals = 0
                var windowStart = 0L
                detectDragGestures(
                    onDragStart = { acc = 0f; lastDx = 0f; reversals = 0 },
                    onDragEnd = { look = Offset.Zero },
                    onDragCancel = { look = Offset.Zero }
                ) { change, drag ->
                    val nx = (change.position.x / size.width).coerceIn(0f, 1f)
                    val ny = (change.position.y / size.height).coerceIn(0f, 1f)
                    look = Offset(((nx - 0.5f) * 2f).coerceIn(-1f, 1f), ((ny - 0.4f) * 2f).coerceIn(-1f, 1f))
                    acc += abs(drag.x) + abs(drag.y)
                    if (acc > 240f) {
                        acc = 0f
                        haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove)
                        burst("💗", 2, nx, ny)
                        curPet(zoneAt(nx, ny))
                    }
                    if (lastDx != 0f && drag.x != 0f && sign(drag.x) != sign(lastDx) && abs(drag.x) > 3f) {
                        val t = System.currentTimeMillis()
                        if (t - windowStart > 1200L) { windowStart = t; reversals = 0 }
                        reversals++
                        if (reversals >= 7) {
                            reversals = 0
                            haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                            burst("💫", 4, nx, ny)
                            curShake()
                        }
                    }
                    if (drag.x != 0f) lastDx = drag.x
                    change.consume()
                }
            }
    ) {
        Canvas(Modifier.fillMaxSize()) {
            val u = size.width / 100f
            val top = 10f // headroom for hats
            fun o(x: Number, y: Number) = Offset(x.toFloat() * u, (y.toFloat() + top) * u)
            fun sz(w: Number, h: Number) = Size(w.toFloat() * u, h.toFloat() * u)
            fun poly(vararg p: Pair<Number, Number>): Path = Path().apply {
                moveTo(p[0].first.toFloat() * u, (p[0].second.toFloat() + top) * u)
                for (i in 1 until p.size) lineTo(p[i].first.toFloat() * u, (p[i].second.toFloat() + top) * u)
                close()
            }

            fun curve(x1: Number, y1: Number, cx: Number, cy: Number, x2: Number, y2: Number): Path = Path().apply {
                moveTo(x1.toFloat() * u, (y1.toFloat() + top) * u)
                quadraticBezierTo(cx.toFloat() * u, (cy.toFloat() + top) * u, x2.toFloat() * u, (y2.toFloat() + top) * u)
            }

            val dark = Color(0xFF3E2723)
            val furD = lerp(fur, Color.Black, 0.2f)
            val light = lerp(fur, Color.White, 0.7f)
            val pink = Color(0xFFF48FB1)
            val sleeping = mood == Mood.SLEEP
            val happy = mood == Mood.HAPPY || mood == Mood.PURR || mood == Mood.DANCE
            val armsUp = mood == Mood.HAPPY || mood == Mood.DANCE || mood == Mood.WAVE
            val squint = mood == Mood.YAWN || mood == Mood.SNEEZE
            val sad = mood == Mood.SAD

            fun stroke(p: Path, c: Color, w: Float) =
                drawPath(p, c, style = Stroke(width = w * u, cap = StrokeCap.Round))

            val sway = (dance - 0.5f) * 2f
            withTransform({
                if (mood == Mood.DANCE) {
                    rotate(sway * 7f, pivot = Offset(size.width / 2f, size.height * 0.9f))
                    translate(0f, -abs(sway) * 3f * u)
                }
            }) {
            // ground shadow
            drawOval(Color(0x22000000), o(20, 111), sz(60, 7))

            // tail
            stroke(curve(68, 100, 98, 98 + tail * 7f, 90 + tail * 6f, 70), fur, 8f)

            // body
            val bodyH = 46f * (1f + breathe * 0.025f)
            drawOval(fur, o(23, 112 - bodyH), sz(54, bodyH))
            drawOval(light, o(35, 112 - bodyH * 0.62f), sz(30, bodyH * 0.58f))

            // feet
            drawOval(furD, o(26, 104), sz(20, 9))
            drawOval(furD, o(54, 104), sz(20, 9))

            // arms
            if (mood == Mood.DANCE) {
                drawLine(fur, o(29, 82), o(14, 62 + tail * 5f), strokeWidth = 8f * u, cap = StrokeCap.Round)
            } else {
                drawLine(fur, o(29, 82), o(19, 98), strokeWidth = 8f * u, cap = StrokeCap.Round)
            }
            if (armsUp) {
                drawLine(fur, o(71, 82), o(86, 60 - tail * 4f), strokeWidth = 8f * u, cap = StrokeCap.Round)
            } else {
                drawLine(fur, o(71, 82), o(81, 98), strokeWidth = 8f * u, cap = StrokeCap.Round)
            }

            val dy = bounce.value * -4f * u + (if (sleeping) 3f * u else 0f) +
                (if (mood == Mood.SNEEZE) mouth * -3f * u else 0f)
            val dx = if (mood == Mood.PURR) (mouth - 0.5f) * 1.4f * u else 0f
            translate(dx, dy) {
                // ears
                val ew = if (mood == Mood.LISTEN) (earLevel + mouth * 0.5f) * 4f else 0f
                drawPath(poly(21 to 38, (20 - ew) to 5, 45 to 24), fur)
                drawPath(poly(25 to 33, (24 - ew) to 12, 40 to 25), pink)
                drawPath(poly(79 to 38, (80 + ew) to 5, 55 to 24), fur)
                drawPath(poly(75 to 33, (76 + ew) to 12, 60 to 25), pink)

                // head
                drawOval(fur, o(17, 20), sz(66, 56))
                for (sx in listOf(43, 50, 57)) {
                    drawLine(furD, o(sx, 21.5f), o(sx, 28), strokeWidth = 1.8f * u, cap = StrokeCap.Round)
                }
                drawOval(light, o(35, 52), sz(30, 21))

                // cheeks
                if (happy) {
                    drawCircle(Color(0x66FF4081), 5f * u, o(27, 57))
                    drawCircle(Color(0x66FF4081), 5f * u, o(73, 57))
                }

                // eyes
                val closed = blink || sleeping
                for (cx in listOf(37f, 63f)) {
                    when {
                        sleeping || blink || squint -> stroke(curve(cx - 6, 46, cx, 50, cx + 6, 46), dark, 2.2f)
                        happy -> stroke(curve(cx - 6, 49, cx, 40, cx + 6, 49), dark, 2.4f)
                        mood == Mood.DIZZY -> {
                            drawCircle(Color.White, 9f * u, o(cx, 46))
                            drawCircle(dark, 7f * u, o(cx, 46), style = Stroke(1.3f * u))
                            drawCircle(dark, 3.8f * u, o(cx, 46), style = Stroke(1.3f * u))
                            drawCircle(dark, 1f * u, o(cx, 46))
                        }
                        else -> {
                            drawCircle(Color.White, 9f * u, o(cx, 46))
                            drawCircle(furD, 9f * u, o(cx, 46), style = Stroke(1.2f * u))
                            var lx = look.x * 3.2f
                            var ly = look.y * 3.2f
                            if (mood == Mood.THINK) { lx = 3f; ly = -3f }
                            if (sad) ly += 1.5f
                            val px = cx + lx
                            val py = 46f + ly
                            drawCircle(dark, 4.8f * u, o(px, py))
                            drawCircle(Color.White, 1.6f * u, o(px - 1.6f, py - 1.8f))
                        }
                    }
                }
                if (sad && !closed) {
                    drawLine(dark, o(30, 38), o(44, 33), strokeWidth = 1.8f * u, cap = StrokeCap.Round)
                    drawLine(dark, o(70, 38), o(56, 33), strokeWidth = 1.8f * u, cap = StrokeCap.Round)
                    drawCircle(Color(0xFF4FC3F7), 1.8f * u, o(30, 57))
                }

                // glasses
                when (glass) {
                    "round" -> {
                        for (cx in listOf(37f, 63f)) {
                            drawCircle(Color(0x2290CAF9), 11f * u, o(cx, 46))
                            drawCircle(Color(0xFF37474F), 11f * u, o(cx, 46), style = Stroke(1.7f * u))
                        }
                        drawLine(Color(0xFF37474F), o(48, 46), o(52, 46), strokeWidth = 1.7f * u)
                    }
                    "sun" -> {
                        for (cx in listOf(37f, 63f)) {
                            drawRoundRect(Color(0xF0212121), o(cx - 12, 38), sz(24, 17), CornerRadius(7f * u))
                            drawLine(Color(0x66FFFFFF), o(cx - 7, 41), o(cx - 3, 41), strokeWidth = 1.5f * u, cap = StrokeCap.Round)
                        }
                        drawLine(Color(0xFF212121), o(48, 44), o(52, 44), strokeWidth = 2f * u)
                    }
                }

                // nose
                drawPath(poly(46 to 52.5f, 54 to 52.5f, 50 to 57), pink)

                // mouth
                val open = talking || mood == Mood.EAT
                when {
                    mood == Mood.YAWN -> {
                        drawOval(Color(0xFF5D1F2A), o(41, 58), sz(18, 13f + mouth * 3f))
                        drawOval(Color(0xFFEF9A9A), o(44, 66f + mouth * 3f), sz(12, 4))
                    }
                    mood == Mood.SNEEZE -> drawOval(Color(0xFF5D1F2A), o(44, 59), sz(12, 9))
                    open -> {
                        val h = 3f + mouth * 8f
                        drawOval(Color(0xFF5D1F2A), o(44, 59), sz(12, h))
                        drawOval(Color(0xFFEF9A9A), o(46, 59 + h - 3.5f), sz(8, 3.5f))
                    }
                    sad -> stroke(curve(43, 64, 50, 58.5f, 57, 64), dark, 1.8f)
                    sleeping -> drawLine(dark, o(47, 61), o(53, 61), strokeWidth = 1.6f * u, cap = StrokeCap.Round)
                    else -> {
                        drawLine(dark, o(50, 57), o(50, 59), strokeWidth = 1.5f * u, cap = StrokeCap.Round)
                        stroke(curve(50, 59, 46, 64, 41.5f, 60.5f), dark, 1.7f)
                        stroke(curve(50, 59, 54, 64, 58.5f, 60.5f), dark, 1.7f)
                    }
                }

                // whiskers
                val wk = Color(0x99455A64)
                for ((dx, dyy) in listOf(-4f to -2f, -5f to 3f, -4f to 8f)) {
                    drawLine(wk, o(33, 58 + dyy * 0.5f), o(10 + dx, 56 + dyy), strokeWidth = 1.1f * u, cap = StrokeCap.Round)
                    drawLine(wk, o(67, 58 + dyy * 0.5f), o(90 - dx, 56 + dyy), strokeWidth = 1.1f * u, cap = StrokeCap.Round)
                }

                // hats
                when (hat) {
                    "cap" -> {
                        drawArc(Color(0xFFE53935), 180f, 180f, true, o(25, 6), sz(50, 34))
                        drawRoundRect(Color(0xFFB71C1C), o(44, 21.5f), sz(38, 5), CornerRadius(2.5f * u))
                    }
                    "grad" -> {
                        drawPath(poly(34 to 17, 66 to 17, 64 to 28, 36 to 28), Color(0xFF37474F))
                        drawPath(poly(50 to 3, 84 to 14, 50 to 25, 16 to 14), Color(0xFF212121))
                        drawLine(Color(0xFFFFC107), o(78, 15), o(81, 30), strokeWidth = 1.5f * u, cap = StrokeCap.Round)
                        drawCircle(Color(0xFFFFC107), 2.4f * u, o(81, 31))
                    }
                    "party" -> {
                        drawPath(poly(50 to -6, 33 to 26, 67 to 26), Color(0xFFAB47BC))
                        drawLine(Color(0xFFFFEB3B), o(44, 8), o(56, 14), strokeWidth = 2f * u)
                        drawLine(Color(0xFFFFEB3B), o(39, 18), o(61, 24), strokeWidth = 2f * u)
                        drawCircle(Color(0xFFFFEB3B), 3.6f * u, o(50, -6))
                    }
                    "crown" -> {
                        drawPath(poly(31 to 25, 29 to 6, 41 to 16, 50 to 3, 59 to 16, 71 to 6, 69 to 25), Color(0xFFFFC107))
                        drawCircle(Color(0xFFE53935), 2f * u, o(50, 18))
                        drawCircle(Color(0xFF2196F3), 1.6f * u, o(38, 20))
                        drawCircle(Color(0xFF4CAF50), 1.6f * u, o(62, 20))
                    }
                }
            }

            // neckwear
            when (neck) {
                "bow" -> {
                    drawPath(poly(50 to 80, 37 to 72, 37 to 88), Color(0xFFE53935))
                    drawPath(poly(50 to 80, 63 to 72, 63 to 88), Color(0xFFE53935))
                    drawCircle(Color(0xFFB71C1C), 3.4f * u, o(50, 80))
                }
                "tie" -> {
                    drawPath(poly(46 to 77, 54 to 77, 53 to 83, 57 to 98, 50 to 103, 43 to 98, 47 to 83), Color(0xFF1E88E5))
                    drawPath(poly(45 to 76, 55 to 76, 50 to 80), Color(0xFF1565C0))
                }
            }
            } // end withTransform

            // floating hearts and sparkles
            if (parts.isNotEmpty()) {
                val paint = android.graphics.Paint().apply {
                    textAlign = android.graphics.Paint.Align.CENTER
                    textSize = 9f * u
                }
                for (pt in parts) {
                    val age = ((now - pt.born) / 1300f).coerceIn(0f, 1f)
                    paint.alpha = ((1f - age) * 255).toInt()
                    drawContext.canvas.nativeCanvas.drawText(
                        pt.emoji, pt.x * size.width + pt.vx * age * 10f * u, pt.y * size.height - age * 30f * u, paint
                    )
                }
            }
        }

        val tag = when (mood) {
            Mood.SLEEP -> "💤"
            Mood.THINK -> "💭"
            Mood.LISTEN -> "👂"
            Mood.HAPPY -> "✨"
            Mood.DIZZY -> "💫"
            Mood.EAT -> "😋"
            Mood.DANCE -> "🎵"
            Mood.YAWN -> "🥱"
            Mood.SNEEZE -> "🤧"
            Mood.PURR -> "💗"
            Mood.WAVE -> "👋"
            else -> ""
        }
        if (tag.isNotEmpty()) {
            Text(tag, fontSize = 30.sp, modifier = Modifier.align(Alignment.TopEnd))
        }
    }
}
