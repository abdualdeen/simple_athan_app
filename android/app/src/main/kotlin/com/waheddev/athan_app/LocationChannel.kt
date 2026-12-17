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

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Exposes the device's current position through Android's LocationManager.
 *
 * Using the platform LocationManager keeps the app free of proprietary
 * Google Play Services libraries, which F-Droid does not accept.
 */
class LocationChannel(
    private val activity: Activity,
) : MethodChannel.MethodCallHandler {
    private val locationManager =
        activity.getSystemService(Context.LOCATION_SERVICE) as LocationManager
    private val handler = Handler(Looper.getMainLooper())
    private var pendingPermissionResult: MethodChannel.Result? = null
    private var activeListener: LocationListener? = null

    fun register(messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "currentLocation" -> currentLocation(result)
            else -> result.notImplemented()
        }
    }

    fun onRequestPermissionsResult(requestCode: Int, grantResults: IntArray): Boolean {
        if (requestCode != PERMISSION_REQUEST_CODE) return false
        val result = pendingPermissionResult ?: return true
        pendingPermissionResult = null

        val granted = grantResults.any { it == PackageManager.PERMISSION_GRANTED }
        if (granted) {
            requestLocation(result)
            return true
        }

        val canAskAgain =
            activity.shouldShowRequestPermissionRationale(
                Manifest.permission.ACCESS_FINE_LOCATION,
            ) ||
                activity.shouldShowRequestPermissionRationale(
                    Manifest.permission.ACCESS_COARSE_LOCATION,
                )
        if (canAskAgain) {
            result.error(
                "permission_denied",
                "Location permission was denied.",
                null,
            )
        } else {
            result.error(
                "permission_denied_forever",
                "Location permission is blocked.",
                null,
            )
        }
        return true
    }

    fun dispose() {
        cleanup()
        pendingPermissionResult = null
    }

    private fun currentLocation(result: MethodChannel.Result) {
        if (!isLocationServiceEnabled()) {
            result.error(
                "services_disabled",
                "Location services are turned off.",
                null,
            )
            return
        }

        if (!hasLocationPermission()) {
            if (pendingPermissionResult != null) {
                result.error(
                    "permission_in_progress",
                    "A location permission request is already in progress.",
                    null,
                )
                return
            }
            pendingPermissionResult = result
            activity.requestPermissions(
                arrayOf(
                    Manifest.permission.ACCESS_FINE_LOCATION,
                    Manifest.permission.ACCESS_COARSE_LOCATION,
                ),
                PERMISSION_REQUEST_CODE,
            )
            return
        }

        requestLocation(result)
    }

    private fun requestLocation(result: MethodChannel.Result) {
        val providers = bestProviders()
        val lastKnown = bestLastKnownLocation()
        if (providers.isEmpty()) {
            if (lastKnown != null) {
                result.success(locationToMap(lastKnown))
            } else {
                result.error(
                    "no_location",
                    "No location provider is available.",
                    null,
                )
            }
            return
        }

        var completed = false
        val listener = object : LocationListener {
            override fun onLocationChanged(location: Location) {
                if (completed) return
                completed = true
                cleanup()
                result.success(locationToMap(location))
            }

            override fun onProviderEnabled(provider: String) {}

            override fun onProviderDisabled(provider: String) {}

            @Deprecated("Deprecated in Java")
            override fun onStatusChanged(
                provider: String?,
                status: Int,
                extras: Bundle?,
            ) {}
        }

        activeListener = listener
        var registered = false
        for (provider in providers) {
            try {
                locationManager.requestLocationUpdates(
                    provider,
                    0L,
                    0f,
                    listener,
                    Looper.getMainLooper(),
                )
                registered = true
            } catch (_: SecurityException) {
                // Skip providers the current permission level cannot use.
            } catch (_: IllegalArgumentException) {
                // Provider disappeared between listing and requesting.
            }
        }

        if (!registered) {
            cleanup()
            if (lastKnown != null) {
                result.success(locationToMap(lastKnown))
            } else {
                result.error(
                    "no_location",
                    "Location provider is unavailable.",
                    null,
                )
            }
            return
        }

        handler.postDelayed({
            if (completed) return@postDelayed
            completed = true
            cleanup()
            if (lastKnown != null) {
                result.success(locationToMap(lastKnown))
            } else {
                result.error(
                    "no_location",
                    "Could not get a location fix.",
                    null,
                )
            }
        }, LOCATION_TIMEOUT_MS)
    }

    private fun cleanup() {
        handler.removeCallbacksAndMessages(null)
        activeListener?.let { listener ->
            try {
                locationManager.removeUpdates(listener)
            } catch (_: SecurityException) {
                // Permission was revoked while a request was in flight.
            }
        }
        activeListener = null
    }

    private fun isLocationServiceEnabled(): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            return locationManager.isLocationEnabled
        }
        return locationManager.isProviderEnabled(LocationManager.GPS_PROVIDER) ||
            locationManager.isProviderEnabled(LocationManager.NETWORK_PROVIDER)
    }

    private fun hasLocationPermission(): Boolean =
        hasFineLocationPermission() ||
            activity.checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) ==
            PackageManager.PERMISSION_GRANTED

    private fun hasFineLocationPermission(): Boolean =
        activity.checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) ==
            PackageManager.PERMISSION_GRANTED

    private fun bestProviders(): List<String> {
        val enabled = locationManager.getProviders(true)
        val providers = mutableListOf<String>()
        if (hasFineLocationPermission() && enabled.contains(LocationManager.GPS_PROVIDER)) {
            providers.add(LocationManager.GPS_PROVIDER)
        }
        if (enabled.contains(LocationManager.NETWORK_PROVIDER)) {
            providers.add(LocationManager.NETWORK_PROVIDER)
        }
        if (providers.isEmpty() && enabled.contains(LocationManager.GPS_PROVIDER)) {
            providers.add(LocationManager.GPS_PROVIDER)
        }
        if (providers.isEmpty() && enabled.isNotEmpty()) {
            providers.add(enabled.first())
        }
        return providers
    }

    private fun bestLastKnownLocation(): Location? {
        var best: Location? = null
        for (provider in locationManager.getProviders(true)) {
            val location = try {
                locationManager.getLastKnownLocation(provider)
            } catch (_: SecurityException) {
                null
            } ?: continue
            if (best == null || location.time > best.time) {
                best = location
            }
        }
        return best
    }

    private fun locationToMap(location: Location): Map<String, Double> =
        mapOf(
            "latitude" to location.latitude,
            "longitude" to location.longitude,
        )

    companion object {
        private const val CHANNEL = "athan_app/location"
        private const val PERMISSION_REQUEST_CODE = 4107
        private const val LOCATION_TIMEOUT_MS = 30_000L
    }
}
