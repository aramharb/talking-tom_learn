package com.aramharb.mimo

import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import kotlinx.coroutines.delay
import java.util.Locale

/** Mimo's mouth: wraps Android TextToSpeech and exposes Compose-observable state. */
class Voice(context: Context, private val game: GameState) : TextToSpeech.OnInitListener {

    private val main = Handler(Looper.getMainLooper())
    private var tts: TextToSpeech? = TextToSpeech(context.applicationContext, this)
    private var ready = false
    private var pending: (() -> Unit)? = null
    private var counter = 0
    private var lastId = ""

    var speaking by mutableStateOf(false)
        private set
    var bubble by mutableStateOf("")
        private set
    var currentText by mutableStateOf("")
        private set
    var range by mutableStateOf<IntRange?>(null)
        private set

    /** Language tag whose voice is not installed on this phone (if any). */
    var missing by mutableStateOf<String?>(null)

    private val fakeStop = Runnable { speaking = false }

    override fun onInit(status: Int) {
        ready = status == TextToSpeech.SUCCESS
        tts?.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
            override fun onStart(utteranceId: String?) {
                main.post { if (utteranceId == lastId) speaking = true }
            }

            override fun onDone(utteranceId: String?) {
                main.post { if (utteranceId == lastId) { speaking = false; range = null } }
            }

            @Deprecated("Deprecated in Java")
            override fun onError(utteranceId: String?) {
                main.post { if (utteranceId == lastId) speaking = false }
            }

            override fun onStop(utteranceId: String?, interrupted: Boolean) {
                main.post { if (utteranceId == lastId) speaking = false }
            }

            override fun onRangeStart(utteranceId: String?, start: Int, end: Int, frame: Int) {
                main.post { if (utteranceId == lastId) range = start until end }
            }
        })
        pending?.invoke()
        pending = null
    }

    fun say(text: String, lang: String = "en", caption: String? = null, pitch: Float? = null, rate: Float = 0.95f) {
        bubble = caption ?: text
        currentText = text
        range = null
        missing = null
        if (!game.sound) {
            fakeTalk(text)
            return
        }
        val run: () -> Unit = {
            val t = tts
            if (t != null && ready) {
                val res = t.setLanguage(Locale.forLanguageTag(lang))
                if (res == TextToSpeech.LANG_MISSING_DATA || res == TextToSpeech.LANG_NOT_SUPPORTED) {
                    missing = lang
                    fakeTalk(text)
                } else {
                    t.setPitch(pitch ?: if (lang == "en") game.pitch else 1.1f)
                    t.setSpeechRate(rate)
                    lastId = "mimo${++counter}"
                    t.speak(text, TextToSpeech.QUEUE_FLUSH, null, lastId)
                }
            } else {
                fakeTalk(text)
            }
        }
        if (ready) run() else pending = run
    }

    /** Speaks and suspends until Mimo has finished talking (or ~40 seconds pass). */
    suspend fun sayWait(text: String, lang: String = "en", caption: String? = null, pitch: Float? = null, rate: Float = 0.95f) {
        say(text, lang, caption, pitch, rate)
        var waited = 0
        while (!speaking && waited < 1500) { delay(100); waited += 100 }
        waited = 0
        while (speaking && waited < 40_000) { delay(150); waited += 150 }
    }

    private fun fakeTalk(text: String) {
        speaking = true
        main.removeCallbacks(fakeStop)
        main.postDelayed(fakeStop, (text.length * 55L).coerceIn(600L, 6000L))
    }

    fun stop() {
        tts?.stop()
        main.removeCallbacks(fakeStop)
        speaking = false
        range = null
    }

    fun shutdown() {
        tts?.stop()
        tts?.shutdown()
        tts = null
    }
}

/** Mimo's ears: wraps Android SpeechRecognizer. */
class Ear(private val context: Context) {
    var listening by mutableStateOf(false)
        private set
    var rms by mutableStateOf(0f)
        private set
    var error by mutableStateOf("")
        private set

    private var rec: SpeechRecognizer? = null

    fun available() = SpeechRecognizer.isRecognitionAvailable(context)

    fun start(langTag: String, onResult: (String) -> Unit) {
        stop()
        error = ""
        if (!available()) {
            error = "Speech recognition is not available on this phone."
            return
        }
        val r = SpeechRecognizer.createSpeechRecognizer(context)
        rec = r
        r.setRecognitionListener(object : RecognitionListener {
            override fun onReadyForSpeech(params: Bundle?) { listening = true }
            override fun onBeginningOfSpeech() {}
            override fun onRmsChanged(rmsdB: Float) { rms = ((rmsdB + 2f) / 12f).coerceIn(0f, 1f) }
            override fun onBufferReceived(buffer: ByteArray?) {}
            override fun onEndOfSpeech() { listening = false }
            override fun onError(error: Int) {
                listening = false
                rms = 0f
                this@Ear.error = when (error) {
                    SpeechRecognizer.ERROR_NO_MATCH, SpeechRecognizer.ERROR_SPEECH_TIMEOUT -> "I didn't hear anything. Try again!"
                    SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS -> "Please allow the microphone."
                    SpeechRecognizer.ERROR_NETWORK, SpeechRecognizer.ERROR_NETWORK_TIMEOUT -> "Speech needs internet on some phones."
                    else -> "Something went wrong. Try again!"
                }
            }

            override fun onResults(results: Bundle?) {
                listening = false
                rms = 0f
                val text = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)?.firstOrNull()
                if (text.isNullOrBlank()) this@Ear.error = "I didn't catch that. Try again!" else onResult(text)
            }

            override fun onPartialResults(partialResults: Bundle?) {}
            override fun onEvent(eventType: Int, params: Bundle?) {}
        })
        val i = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH)
            .putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
            .putExtra(RecognizerIntent.EXTRA_LANGUAGE, langTag)
            .putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 1)
        listening = true
        r.startListening(i)
    }

    fun stop() {
        rec?.destroy()
        rec = null
        listening = false
        rms = 0f
    }
}
