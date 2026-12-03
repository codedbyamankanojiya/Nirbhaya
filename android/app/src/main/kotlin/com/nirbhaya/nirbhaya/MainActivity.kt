package com.nirbhaya.nirbhaya

import android.content.Context
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraManager
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioTrack
import android.media.MediaRecorder
import android.media.Ringtone
import android.media.RingtoneManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.sin

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "com.nirbhaya.nirbhaya/emergency_hardware"
        private const val SAMPLE_RATE = 44100
    }

    private var sirenTrack: AudioTrack? = null
    private var previousAlarmVolume: Int? = null
    private var activeRingtone: Ringtone? = null

    private var torchCameraId: String? = null
    private val torchHandler = Handler(Looper.getMainLooper())
    private var isTorchStrobing = false
    private var torchState = false

    private var mediaRecorder: MediaRecorder? = null
    private var currentAudioFilePath: String? = null

    private val torchRunnable = object : Runnable {
        override fun run() {
            if (!isTorchStrobing) return
            try {
                val camId = torchCameraId
                if (camId != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    val cameraManager = getSystemService(Context.CAMERA_SERVICE) as CameraManager
                    torchState = !torchState
                    cameraManager.setTorchMode(camId, torchState)
                }
            } catch (_: Exception) {
                isTorchStrobing = false
                return
            }
            torchHandler.postDelayed(this, if (torchState) 160L else 120L)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "startSiren" -> {
                    startSiren()
                    result.success(true)
                }
                "stopSiren" -> {
                    stopSiren()
                    result.success(true)
                }
                "playCountdownBeep" -> {
                    playCountdownBeep()
                    result.success(true)
                }
                "startRingtone" -> {
                    startRingtone()
                    result.success(true)
                }
                "stopRingtone" -> {
                    stopRingtone()
                    result.success(true)
                }
                "startTorchStrobe" -> {
                    startTorchStrobe()
                    result.success(true)
                }
                "stopTorchStrobe" -> {
                    stopTorchStrobe()
                    result.success(true)
                }
                "startAudioRecord" -> {
                    val path = startAudioRecord()
                    result.success(path)
                }
                "stopAudioRecord" -> {
                    val path = stopAudioRecord()
                    result.success(path)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun startSiren() {
        stopSiren()
        try {
            val audioManager = getSystemService(Context.AUDIO_SERVICE) as AudioManager
            val currentVol = audioManager.getStreamVolume(AudioManager.STREAM_ALARM)
            val maxVol = audioManager.getStreamMaxVolume(AudioManager.STREAM_ALARM)
            previousAlarmVolume = currentVol
            if (currentVol < (maxVol * 0.85).toInt()) {
                try {
                    audioManager.setStreamVolume(
                        AudioManager.STREAM_ALARM,
                        (maxVol * 0.9).toInt().coerceAtLeast(1),
                        0
                    )
                } catch (_: Exception) {
                    // Ignore if DND policy restricts volume change
                }
            }

            // 2-second seamless emergency dual-tone wail (700Hz <-> 1460Hz)
            val durationSec = 2
            val numSamples = SAMPLE_RATE * durationSec
            val samples = ShortArray(numSamples)
            val centerFreq = 1080.0
            val sweepAmplitude = 380.0
            val sweepRate = 1.5 // 3 full sweeps in 2s -> continuous phase at loop seam

            for (i in 0 until numSamples) {
                val t = i.toDouble() / SAMPLE_RATE
                val phase = 2.0 * PI * centerFreq * t -
                    (sweepAmplitude / sweepRate) * cos(2.0 * PI * sweepRate * t)
                val primary = sin(phase)
                val harmonic = 0.25 * sin(2.0 * phase)
                val combined = ((primary + harmonic) / 1.25).coerceIn(-1.0, 1.0)
                samples[i] = (combined * Short.MAX_VALUE * 0.95).toInt().toShort()
            }

            val attrs = AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_ALARM)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()

            val format = AudioFormat.Builder()
                .setSampleRate(SAMPLE_RATE)
                .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                .build()

            val track = AudioTrack(
                attrs,
                format,
                samples.size * 2,
                AudioTrack.MODE_STATIC,
                AudioManager.AUDIO_SESSION_ID_GENERATE
            )

            track.write(samples, 0, samples.size)
            track.setLoopPoints(0, samples.size, -1)
            track.play()
            sirenTrack = track
        } catch (_: Exception) {
            stopSiren()
        }
    }

    private fun stopSiren() {
        try {
            sirenTrack?.let { track ->
                if (track.playState == AudioTrack.PLAYSTATE_PLAYING) {
                    track.stop()
                }
                track.release()
            }
        } catch (_: Exception) {
        } finally {
            sirenTrack = null
        }

        previousAlarmVolume?.let { prev ->
            try {
                val audioManager = getSystemService(Context.AUDIO_SERVICE) as AudioManager
                audioManager.setStreamVolume(AudioManager.STREAM_ALARM, prev, 0)
            } catch (_: Exception) {
            }
            previousAlarmVolume = null
        }
    }

    private fun playCountdownBeep() {
        Thread {
            var beepTrack: AudioTrack? = null
            try {
                val durationMs = 170
                val numSamples = (SAMPLE_RATE * durationMs) / 1000
                val samples = ShortArray(numSamples)
                val freq = 980.0
                val fadeSamples = (SAMPLE_RATE * 12) / 1000

                for (i in 0 until numSamples) {
                    val t = i.toDouble() / SAMPLE_RATE
                    var envelope = 1.0
                    if (i < fadeSamples) {
                        envelope = i.toDouble() / fadeSamples
                    } else if (i > numSamples - fadeSamples) {
                        envelope = (numSamples - i).toDouble() / fadeSamples
                    }
                    val valSample = sin(2.0 * PI * freq * t) * envelope
                    samples[i] = (valSample * Short.MAX_VALUE * 0.85).toInt().toShort()
                }

                val attrs = AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()

                val format = AudioFormat.Builder()
                    .setSampleRate(SAMPLE_RATE)
                    .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                    .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                    .build()

                beepTrack = AudioTrack(
                    attrs,
                    format,
                    samples.size * 2,
                    AudioTrack.MODE_STATIC,
                    AudioManager.AUDIO_SESSION_ID_GENERATE
                )

                beepTrack.write(samples, 0, samples.size)
                beepTrack.play()
                Thread.sleep(220)
                beepTrack.stop()
            } catch (_: Exception) {
            } finally {
                try {
                    beepTrack?.release()
                } catch (_: Exception) {
                }
            }
        }.start()
    }

    private fun startRingtone() {
        stopRingtone()
        try {
            val uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
            val ringtone = RingtoneManager.getRingtone(applicationContext, uri)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                ringtone?.isLooping = true
            }
            ringtone?.play()
            activeRingtone = ringtone
        } catch (_: Exception) {
        }
    }

    private fun stopRingtone() {
        try {
            activeRingtone?.stop()
        } catch (_: Exception) {
        } finally {
            activeRingtone = null
        }
    }

    private fun startTorchStrobe() {
        stopTorchStrobe()
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return
        try {
            val cameraManager = getSystemService(Context.CAMERA_SERVICE) as CameraManager
            for (id in cameraManager.cameraIdList) {
                val chars = cameraManager.getCameraCharacteristics(id)
                val hasFlash = chars.get(CameraCharacteristics.FLASH_INFO_AVAILABLE) == true
                val lensFacing = chars.get(CameraCharacteristics.LENS_FACING)
                if (hasFlash && lensFacing == CameraCharacteristics.LENS_FACING_BACK) {
                    torchCameraId = id
                    break
                }
            }
            if (torchCameraId != null) {
                isTorchStrobing = true
                torchState = false
                torchHandler.post(torchRunnable)
            }
        } catch (_: Exception) {
        }
    }

    private fun stopTorchStrobe() {
        isTorchStrobing = false
        torchHandler.removeCallbacks(torchRunnable)
        torchState = false
        try {
            val camId = torchCameraId
            if (camId != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                val cameraManager = getSystemService(Context.CAMERA_SERVICE) as CameraManager
                cameraManager.setTorchMode(camId, false)
            }
        } catch (_: Exception) {
        }
    }

    private fun startAudioRecord(): String? {
        stopAudioRecord()
        return try {
            val evidenceDir = File(filesDir, "evidence_vault")
            if (!evidenceDir.exists()) {
                evidenceDir.mkdirs()
            }
            val outputFile = File(evidenceDir, "evidence_audio_${System.currentTimeMillis()}.m4a")
            val recorder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                MediaRecorder(this)
            } else {
                @Suppress("DEPRECATION")
                MediaRecorder()
            }
            recorder.setAudioSource(MediaRecorder.AudioSource.MIC)
            recorder.setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
            recorder.setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
            recorder.setAudioEncodingBitRate(128000)
            recorder.setAudioSamplingRate(44100)
            recorder.setOutputFile(outputFile.absolutePath)
            recorder.prepare()
            recorder.start()
            mediaRecorder = recorder
            currentAudioFilePath = outputFile.absolutePath
            outputFile.absolutePath
        } catch (_: Exception) {
            mediaRecorder?.release()
            mediaRecorder = null
            currentAudioFilePath = null
            null
        }
    }

    private fun stopAudioRecord(): String? {
        val path = currentAudioFilePath
        var stopSucceeded = false
        try {
            mediaRecorder?.apply {
                stop()
                release()
                stopSucceeded = true
            }
        } catch (_: Exception) {
            try {
                mediaRecorder?.release()
            } catch (_: Exception) {}
        } finally {
            mediaRecorder = null
            currentAudioFilePath = null
        }
        if (stopSucceeded && path != null) {
            val f = File(path)
            if (f.exists() && f.length() > 0) {
                return path
            }
        }
        if (path != null) {
            try {
                File(path).delete()
            } catch (_: Exception) {}
        }
        return null
    }

    override fun onDestroy() {
        stopSiren()
        stopRingtone()
        stopTorchStrobe()
        stopAudioRecord()
        super.onDestroy()
    }
}
