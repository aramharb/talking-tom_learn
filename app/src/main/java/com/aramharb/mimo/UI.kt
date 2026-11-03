package com.aramharb.mimo

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.defaultMinSize
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.nativeCanvas
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlin.math.cos
import kotlin.math.sin

val Orange = Color(0xFFFF8F00)
val Cream = Color(0xFFFFF8E1)
val Sky = Color(0xFFB3E5FC)
val Ink = Color(0xFF3E2723)
val Mint = Color(0xFFA5D6A7)
val Rose = Color(0xFFEF9A9A)

@Composable
fun MimoTheme(content: @Composable () -> Unit) {
    MaterialTheme(
        colorScheme = lightColorScheme(primary = Orange, secondary = Color(0xFF26A69A), background = Cream),
        content = content
    )
}

@Composable
fun ScreenScaffold(
    title: String,
    emoji: String,
    game: GameState,
    onBack: () -> Unit,
    scroll: Boolean = true,
    content: @Composable ColumnScope.() -> Unit
) {
    Column(
        Modifier
            .fillMaxSize()
            .background(Brush.verticalGradient(listOf(Sky, Cream)))
            .padding(horizontal = 14.dp)
    ) {
        Row(Modifier.fillMaxWidth().padding(vertical = 10.dp), verticalAlignment = Alignment.CenterVertically) {
            Box(
                Modifier.size(44.dp).clip(CircleShape).background(Color.White).clickable { onBack() },
                contentAlignment = Alignment.Center
            ) { Text("←", fontSize = 22.sp, color = Ink) }
            Spacer(Modifier.width(10.dp))
            Text(
                "$emoji $title", Modifier.weight(1f), fontSize = 20.sp,
                fontWeight = FontWeight.Bold, color = Ink
            )
            Chip("🪙 ${game.coins}")
        }
        if (scroll) {
            Column(Modifier.weight(1f).fillMaxWidth().verticalScroll(rememberScrollState())) {
                content()
                Spacer(Modifier.height(16.dp))
            }
        } else {
            Column(Modifier.weight(1f).fillMaxWidth()) { content() }
        }
    }
}

@Composable
fun Chip(text: String, modifier: Modifier = Modifier, bg: Color = Color.White, onClick: (() -> Unit)? = null) {
    val m = if (onClick != null) modifier.clip(RoundedCornerShape(50)).clickable { onClick() } else modifier
    Surface(m, shape = RoundedCornerShape(50), color = bg, shadowElevation = 2.dp) {
        Text(
            text, Modifier.padding(horizontal = 12.dp, vertical = 6.dp), fontSize = 14.sp,
            fontWeight = FontWeight.SemiBold, color = Ink
        )
    }
}

@Composable
fun Bubble(text: String, modifier: Modifier = Modifier) {
    Surface(modifier, shape = RoundedCornerShape(18.dp), color = Color.White, shadowElevation = 4.dp) {
        Text(
            text, Modifier.padding(horizontal = 14.dp, vertical = 10.dp), fontSize = 15.sp,
            color = Ink, textAlign = TextAlign.Center
        )
    }
}

@Composable
fun BigButton(text: String, modifier: Modifier = Modifier, color: Color = Orange, onClick: () -> Unit) {
    Surface(
        modifier.clip(RoundedCornerShape(16.dp)).clickable { onClick() },
        shape = RoundedCornerShape(16.dp), color = color, shadowElevation = 3.dp
    ) {
        Text(
            text, Modifier.padding(horizontal = 18.dp, vertical = 12.dp).fillMaxWidth(),
            color = Color.White, fontSize = 18.sp, fontWeight = FontWeight.Bold, textAlign = TextAlign.Center
        )
    }
}

@Composable
fun StatBar(emoji: String, value: Int, color: Color, modifier: Modifier = Modifier) {
    Row(modifier, verticalAlignment = Alignment.CenterVertically) {
        Text(emoji, fontSize = 16.sp)
        Spacer(Modifier.width(4.dp))
        LinearProgressIndicator(
            progress = (value / 100f).coerceIn(0f, 1f),
            modifier = Modifier.weight(1f).height(8.dp).clip(RoundedCornerShape(50)),
            color = color, trackColor = Color(0x22000000)
        )
    }
}

@Composable
fun ProgressBar(progress: Float, color: Color, modifier: Modifier = Modifier, height: Dp = 10.dp) {
    LinearProgressIndicator(
        progress = progress.coerceIn(0f, 1f),
        modifier = modifier.height(height).clip(RoundedCornerShape(50)),
        color = color, trackColor = Color(0x22000000)
    )
}

/** Mimo wired up to the player's wardrobe and the voice. */
@Composable
fun MimoHere(
    game: GameState,
    voice: Voice,
    mood: Mood,
    modifier: Modifier = Modifier,
    reactKey: Int = 0,
    earLevel: Float = 0f,
    onTap: (Zone) -> Unit = {},
    onLongPress: (Zone) -> Unit = {},
    onDoubleTap: () -> Unit = {},
    onPet: (Zone) -> Unit = {},
    onShake: () -> Unit = {}
) {
    MimoCat(
        mood = if (game.sleeping) Mood.SLEEP else mood,
        talking = voice.speaking,
        fur = Catalog.furColor(game.fur),
        hat = game.hat, glass = game.glass, neck = game.neck,
        modifier = modifier, reactKey = reactKey, earLevel = earLevel,
        onTap = onTap, onLongPress = onLongPress, onDoubleTap = onDoubleTap, onPet = onPet, onShake = onShake
    )
}

/** Small Mimo with a speech bubble beside him. */
@Composable
fun MimoTalk(game: GameState, voice: Voice, mood: Mood, reactKey: Int = 0, hint: String = "") {
    Row(Modifier.fillMaxWidth().height(130.dp), verticalAlignment = Alignment.CenterVertically) {
        MimoHere(game, voice, mood, Modifier.height(130.dp), reactKey)
        Spacer(Modifier.width(8.dp))
        Box(Modifier.weight(1f)) {
            Bubble(voice.bubble.ifEmpty { hint.ifEmpty { "Let's learn together!" } }, Modifier.fillMaxWidth())
        }
    }
}

@Composable
fun VoiceWarning(voice: Voice) {
    val m = voice.missing ?: return
    val name = Content.langNames[m] ?: m
    Surface(Modifier.fillMaxWidth().padding(vertical = 4.dp), shape = RoundedCornerShape(12.dp), color = Color(0xFFFFF3CD)) {
        Text(
            "🔇 The $name voice is not installed on this phone. Add it in Settings → System → Languages → Text-to-speech, " +
                "then Mimo can pronounce it!",
            Modifier.padding(10.dp), fontSize = 12.sp, color = Ink
        )
    }
}

@Composable
fun LangChips(selected: String, langs: List<String>, onPick: (String) -> Unit) {
    Row(Modifier.fillMaxWidth().padding(vertical = 4.dp), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        for (l in langs) {
            Chip(
                "${Content.langFlags[l]} ${Content.langNames[l]}",
                bg = if (l == selected) Orange.copy(alpha = 0.35f) else Color.White,
                onClick = { onPick(l) }
            )
        }
    }
}

@Composable
fun OptionButton(label: String, state: Int, modifier: Modifier = Modifier, fontSize: Int = 20, onClick: () -> Unit) {
    // state: 0 neutral, 1 correct, 2 wrong, 3 dimmed
    val bg = when (state) {
        1 -> Mint
        2 -> Rose
        3 -> Color(0xFFF5F5F5)
        else -> Color.White
    }
    Surface(
        modifier.clip(RoundedCornerShape(16.dp)).clickable { onClick() },
        shape = RoundedCornerShape(16.dp), color = bg, shadowElevation = 2.dp,
        border = BorderStroke(2.dp, if (state == 0) Orange.copy(alpha = 0.5f) else Color.Transparent)
    ) {
        Box(Modifier.padding(10.dp).defaultMinSize(minHeight = 48.dp), contentAlignment = Alignment.Center) {
            Text(label, fontSize = fontSize.sp, fontWeight = FontWeight.Bold, color = Ink, textAlign = TextAlign.Center)
        }
    }
}

/** An analog clock that shows hour [h] and minute [m]. */
@Composable
fun ClockFace(h: Int, m: Int, modifier: Modifier = Modifier) {
    Canvas(modifier) {
        val c = Offset(size.width / 2f, size.height / 2f)
        val r = size.minDimension / 2f * 0.95f
        drawCircle(Color.White, r, c)
        drawCircle(Orange, r, c, style = Stroke(r * 0.07f))
        val paint = android.graphics.Paint().apply {
            isAntiAlias = true
            textAlign = android.graphics.Paint.Align.CENTER
            textSize = r * 0.2f
            color = 0xFF3E2723.toInt()
            isFakeBoldText = true
        }
        for (i in 1..12) {
            val a = Math.toRadians(i * 30.0)
            val tx = c.x + (r * 0.76f * sin(a)).toFloat()
            val ty = c.y - (r * 0.76f * cos(a)).toFloat() + paint.textSize * 0.35f
            drawContext.canvas.nativeCanvas.drawText(i.toString(), tx, ty, paint)
        }
        fun hand(deg: Double, len: Float, w: Float, color: Color) {
            val a = Math.toRadians(deg)
            drawLine(
                color, c, Offset(c.x + (len * sin(a)).toFloat(), c.y - (len * cos(a)).toFloat()),
                strokeWidth = w, cap = androidx.compose.ui.graphics.StrokeCap.Round
            )
        }
        hand(((h % 12) + m / 60.0) * 30.0, r * 0.45f, r * 0.08f, Ink)
        hand(m * 6.0, r * 0.68f, r * 0.05f, Color(0xFFE53935))
        drawCircle(Ink, r * 0.06f, c)
    }
}
