import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gmaps;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart' as geolocator;

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  _MapScreenState createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _mapController = MapController();
  final Map<String, Marker> _webMarkers = {};
  final Map<String, gmaps.Marker> _mobileMarkers = {};
  bool _isDriver = false;
  Timer? _simulateTimer;

  @override
  void initState() {
    super.initState();
    _listenToBusLocations();
    _simulateDriverData();
  }

  void _listenToBusLocations() {
    FirebaseFirestore.instance
        .collection('bus_locations')
        .snapshots()
        .listen((snapshot) {
      setState(() {
        _webMarkers.clear();
        _mobileMarkers.clear();
        for (var doc in snapshot.docs) {
          final data = doc.data();
          final lat = data['lat'] as double;
          final lng = data['lng'] as double;
          final busId = data['busId'] as String;
          final timestamp = data['timestamp'] as Timestamp;

          if (kIsWeb) {
            _webMarkers[busId] = Marker(
              width: 80.0,
              height: 80.0,
              point: LatLng(lat, lng),
              child: GestureDetector(
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('$busId: ${timestamp.toDate()}')),
                  );
                },
                child: const Icon(Icons.directions_bus,
                    color: Colors.blue, size: 40),
              ),
            );
          } else {
            _mobileMarkers[busId] = gmaps.Marker(
              markerId: gmaps.MarkerId(busId),
              position: gmaps.LatLng(lat, lng),
              infoWindow: gmaps.InfoWindow(
                title: busId,
                snippet: timestamp.toDate().toString(),
              ),
            );
          }
        }
      });
    });
  }

  Future<void> _submitGpsData() async {
    if (!_isDriver) return;

    try {
      final position = await geolocator.Geolocator.getCurrentPosition(
        desiredAccuracy: geolocator.LocationAccuracy.high,
      );
      final lat = position.latitude;
      final lng = position.longitude;
      final user = FirebaseAuth.instance.currentUser;
      await FirebaseFirestore.instance
          .collection('bus_locations')
          .doc('Bus_${user!.uid}')
          .set({
        'busId': 'Bus_${user.uid}',
        'lat': lat,
        'lng': lng,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  void _simulateDriverData() {
    if (!_isDriver) return;
    _simulateTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      final busId = 'Bus_Simulated';
      final lat = 51.505 + (timer.tick * 0.001);
      final lng = -0.09 + (timer.tick * 0.001);
      FirebaseFirestore.instance.collection('bus_locations').doc(busId).set({
        'busId': busId,
        'lat': lat,
        'lng': lng,
        'timestamp': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  void dispose() {
    _simulateTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Bus Tracker'),
        actions: [
          IconButton(
            icon: Icon(_isDriver ? Icons.directions_bus : Icons.person),
            onPressed: () {
              setState(() {
                _isDriver = !_isDriver;
                if (_isDriver)
                  _simulateDriverData();
                else
                  _simulateTimer?.cancel();
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => FirebaseAuth.instance.signOut(),
          ),
        ],
      ),
      body: kIsWeb
          ? FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                center: LatLng(51.505, -0.09), // Default: London
                zoom: 13.0,
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                  subdomains: ['a', 'b', 'c'],
                ),
                MarkerLayer(markers: _webMarkers.values.toList()),
              ],
            )
          : gmaps.GoogleMap(
              initialCameraPosition: const gmaps.CameraPosition(
                target: gmaps.LatLng(51.505, -0.09), // Default: London
                zoom: 13.0,
              ),
              markers: _mobileMarkers.values.toSet(),
              onMapCreated: (controller) {
                // Controller can be used if needed
              },
            ),
      floatingActionButton: _isDriver
          ? FloatingActionButton(
              onPressed: _submitGpsData,
              child: const Icon(Icons.gps_fixed),
            )
          : null,
    );
  }
}
