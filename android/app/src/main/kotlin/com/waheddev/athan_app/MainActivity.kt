// Simply Athan - prayer times and Qibla app.
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with this program.  If not, see <https://www.gnu.org/licenses/>.

package com.waheddev.athan_app

import android.media.MediaPlayer
import android.media.RingtoneManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var player: MediaPlayer? = null
    private var channel: MethodChannel? = null
    private var locationChannel: LocationChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "athan_app/sound_preview"
        ).also {
            it.setMethodCallHandler { call, result ->
                when (call.method) {
                    "play" -> {
                        play(call.arguments as? String)
                        result.success(null)
                    }
                    "stop" -> {
                        stopPlayback()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        }
        locationChannel = LocationChannel(this).also {
            it.register(flutterEngine.dartExecutor.binaryMessenger)
        }
        PrayerTimesWidgetProviderChannel.register(
            flutterEngine.dartExecutor.binaryMessenger,
            this
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        if (locationChannel?.onRequestPermissionsResult(requestCode, grantResults) == true) {
            return
        }
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    private fun play(soundName: String?) {
        stopPlayback()
        val created = when (soundName) {
            "makkahAliMullah" -> MediaPlayer.create(this, R.raw.makkah_ali_mullah)
            "madinaMuhammadQassas" -> MediaPlayer.create(this, R.raw.madina_muhammad_qassas)
            "system" -> RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                ?.let { MediaPlayer.create(this, it) }
            else -> null
        } ?: return

        created.setOnCompletionListener { mp ->
            if (mp === player) player = null
            mp.release()
            channel?.invokeMethod("onPreviewComplete", soundName)
        }
        created.start()
        player = created
    }

    private fun stopPlayback() {
        player?.let { current ->
            try {
                current.stop()
            } catch (_: IllegalStateException) {
                // The player was never started or is already stopped.
            }
            current.release()
        }
        player = null
    }

    override fun onDestroy() {
        stopPlayback()
        locationChannel?.dispose()
        locationChannel = null
        channel = null
        super.onDestroy()
    }
}
