package com.devid.musly

import android.app.Application
import android.content.Context
import android.os.Looper
import android.os.PowerManager
import android.util.Log
import com.ryanheise.audioservice.AudioServicePlugin
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import java.lang.ref.WeakReference

/**
 * Custom Application class declared in AndroidManifest.xml via
 * `android:name=".MuslyApplication"`.
 *
 * Android requires this class to exist at process startup.
 * Most custom platform-channel
 * plugin registration (DolbyAtmos, Bluetooth AVRCP, Samsung integration,
 * Lyrics, Pitch, AndroidSystem) happens in [MainActivity.configureFlutterEngine]
 * where the FlutterEngine instance is available. The exception is the
 * audio_service wake lock channel, attached here because audio_service can
 * create its engine with no activity. This class also holds the CPU awake
 * while the process starts; see [holdCpuWhileStarting].
 */
class MuslyApplication : Application() {

    private var wakeLockEngine = WeakReference<FlutterEngine>(null)

    /** Held in a field: a WakeLock that is garbage collected is released. */
    private var startupWakeLock: PowerManager.WakeLock? = null

    override fun attachBaseContext(base: Context) {
        super.attachBaseContext(base)
        holdCpuWhileStarting()
    }

    override fun onCreate() {
        super.onCreate()
        Log.d("MuslyApplication", "Application started")

        // audio_service creates the engine itself when a media key or Android
        // Auto starts it with no activity, and MainActivity.configureFlutterEngine
        // never runs for that engine. Attach the wake lock channel to whichever
        // engine audio_service is using, once it exists.
        Looper.myQueue().addIdleHandler {
            val engine = FlutterEngineCache.getInstance()
                .get(AudioServicePlugin.getFlutterEngineId())
            if (engine != null && engine !== wakeLockEngine.get()) {
                AudioServiceWakeLock.register(engine)
                wakeLockEngine = WeakReference(engine)
            }
            true
        }
    }

    /**
     * A Bluetooth car or headset button that starts the process arrives with no
     * wake lock held, so with the screen off the CPU can sleep while
     * audio_service and the Flutter engine start. audio_service takes its own
     * lock only once playback starts, after the track has loaded; this covers up
     * to 30 s until then. It is taken on every process start, so it is bounded.
     *
     * Android 15 and later may ignore the lock until the button press is
     * delivered. In Doze it counts only during the press's temporary allowlist
     * (10 s by default, Android 12 and later), once audio_service is in the
     * foreground, or if Musly's battery use is unrestricted.
     */
    private fun holdCpuWhileStarting() {
        try {
            val power = getSystemService(PowerManager::class.java) ?: return
            startupWakeLock =
                power.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "musly:cold-start").apply {
                    setReferenceCounted(false)
                    acquire(COLD_START_WAKE_LOCK_MS)
                }
        } catch (e: RuntimeException) {
            Log.w("MuslyApplication", "Could not hold a wake lock while starting", e)
        }
    }

    private companion object {
        const val COLD_START_WAKE_LOCK_MS = 30_000L
    }
}
