package com.aramharb.mimo

import android.Manifest
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Bundle
import android.os.SystemClock
import android.widget.Toast
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.result.contract.ActivityResultContracts
import androidx.core.content.ContextCompat
import kotlin.math.sqrt

class MainActivity : ComponentActivity() {

    private lateinit var game: GameState
    private lateinit var voice: Voice
    private lateinit var ear: Ear
    private var micCallback: (() -> Unit)? = null
    private var sensors: SensorManager? = null
    private var lastShake = 0L

    /** Shaking the phone makes Mimo dizzy. */
    private val shakeListener = object : SensorEventListener {
        override fun onSensorChanged(e: SensorEvent) {
            val g = sqrt(e.values[0] * e.values[0] + e.values[1] * e.values[1] + e.values[2] * e.values[2])
            if (g > 24f) {
                val t = SystemClock.elapsedRealtime()
                if (t - lastShake > 2500L) {
                    lastShake = t
                    game.shakeKey++
                }
            }
        }

        override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
    }

    private val micLauncher = registerForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        if (granted) {
            micCallback?.invoke()
        } else {
            Toast.makeText(this, "Mimo needs the microphone to hear you 🎤", Toast.LENGTH_LONG).show()
        }
        micCallback = null
    }

    private fun ensureMic(onGranted: () -> Unit) {
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED) {
            onGranted()
        } else {
            micCallback = onGranted
            micLauncher.launch(Manifest.permission.RECORD_AUDIO)
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        game = GameState(this)
        sensors = getSystemService(SENSOR_SERVICE) as? SensorManager
        voice = Voice(this, game)
        ear = Ear(this)
        setContent {
            MimoTheme {
                MimoApp(game, voice, ear, ::ensureMic)
            }
        }
    }

    override fun onResume() {
        super.onResume()
        val accel = sensors?.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        if (accel != null) sensors?.registerListener(shakeListener, accel, SensorManager.SENSOR_DELAY_UI)
    }

    override fun onPause() {
        super.onPause()
        sensors?.unregisterListener(shakeListener)
        game.save()
        voice.stop()
        ear.stop()
    }

    override fun onDestroy() {
        super.onDestroy()
        voice.shutdown()
        ear.stop()
    }
}
