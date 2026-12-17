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

import 'package:flutter/services.dart';

import '../models/app_location.dart';
import 'place_names.dart';

class LocationException implements Exception {
  const LocationException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract interface class LocationService {
  Future<AppLocation> currentLocation();
}

/// Resolves the device's position and a human-readable place name.
///
/// Android's platform LocationManager is used through a small native channel
/// so the app does not depend on proprietary Google Play Services libraries.
class DeviceLocationService implements LocationService {
  const DeviceLocationService();

  static const MethodChannel _channel = MethodChannel('athan_app/location');

  @override
  Future<AppLocation> currentLocation() async {
    final Map<Object?, Object?>? position;
    try {
      position = await _channel.invokeMapMethod<Object?, Object?>(
        'currentLocation',
      );
    } on PlatformException catch (error) {
      throw LocationException(_messageFor(error));
    } on MissingPluginException {
      throw const LocationException(
        'Location is not available on this platform.',
      );
    }

    final double? latitude = (position?['latitude'] as num?)?.toDouble();
    final double? longitude = (position?['longitude'] as num?)?.toDouble();
    if (latitude == null || longitude == null) {
      throw const LocationException(
        'Could not get a location fix. Check that location services are on '
        'and try again.',
      );
    }

    // Reverse geocoding only supplies a display name and country, so it must
    // never block the location itself. The platform geocoder can wait
    // indefinitely when the device has no geocoder backend or no network
    // access, so fall back to coordinates in that case.
    final PlaceInfo info = await placeInfoFor(latitude, longitude).timeout(
      const Duration(seconds: 5),
      onTimeout: () => (name: null, countryCode: null),
    );

    return AppLocation(
      name: info.name ?? coordinateLabel(latitude, longitude),
      latitude: latitude,
      longitude: longitude,
      countryCode: info.countryCode,
      isResolved: true,
      fromDevice: true,
    );
  }

  static String _messageFor(PlatformException error) {
    return switch (error.code) {
      'services_disabled' => 'Location services are turned off. Enable them in your device settings.',
      'permission_denied' =>
        'Location permission was denied. Prayer times need your location.',
      'permission_denied_forever' =>
        'Location permission is blocked. Enable it for Athan in your device '
            'settings.',
      'permission_in_progress' =>
        'A location permission request is already in progress.',
      _ =>
        'Could not get a location fix. Check that location services are on '
            'and try again.',
    };
  }
}
