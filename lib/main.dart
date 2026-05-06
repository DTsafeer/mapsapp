import 'dart:async'; // نحتاج هذا للتتبع المستمر
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

void main() {
  runApp(const MapsApp());
}

class MapsApp extends StatelessWidget {
  const MapsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'تطبيق الخرائط الاحترافي',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
        fontFamily: 'Arial',
      ),
      home: const MapScreen(),
    );
  }
}

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  GoogleMapController? _mapController;
  LatLng _currentLatLng = const LatLng(24.7136, 46.6753); // الرياض افتراضياً
  bool _isLoading = true;
  MapType _currentMapType = MapType.normal; // نوع الخريطة الحالي

  // مجموعات العناصر على الخريطة
  final Set<Marker> _markers = {};
  final Set<Circle> _circles = {};
  StreamSubscription<Position>? _positionStream;

  // البيانات مع إضافة الإحداثيات (بشكل وهمي للتجربة حول الرياض)
  final List<Map<String, dynamic>> _nearbyPlaces = [
    {'name': 'مطعم الشيف السعيد', 'type': 'مطعم', 'distance': '0.5 كم', 'icon': Icons.restaurant, 'color': Colors.orange, 'lat': 24.7140, 'lng': 46.6760},
    {'name': 'سوبر ماركت العائلة', 'type': 'بقالة', 'distance': '1.2 كم', 'icon': Icons.shopping_cart, 'color': Colors.green, 'lat': 24.7160, 'lng': 46.6780},
    {'name': 'صيدلية الشفاء', 'type': 'صيدلية', 'distance': '0.8 كم', 'icon': Icons.local_pharmacy, 'color': Colors.red, 'lat': 24.7120, 'lng': 46.6740},
  ];

  @override
  void initState() {
    super.initState();
    _checkLocationPermission();
    _loadNearbyMarkers(); // تحميل العلامات عند التشغيل
  }

  @override
  void dispose() {
    _positionStream?.cancel(); // إغلاق التتبع عند إغلاق التطبيق
    super.dispose();
  }

  // 1. إدارة الصلاحيات وتفعيل التتبع المباشر
  Future<void> _checkLocationPermission() async {
    var status = await Permission.location.request();
    if (status.isGranted) {
      _getCurrentLocation();
      _startLiveTracking(); // تتبع حركة المستخدم
    }
  }

  // 2. تتبع حركة المستخدم وتحديث موقعه والدائرة حوله
  void _startLiveTracking() {
    _positionStream = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 10),
    ).listen((Position position) {
      setState(() {
        _currentLatLng = LatLng(position.latitude, position.longitude);
        _updateUserCircle(_currentLatLng);
      });
    });
  }

  void _updateUserCircle(LatLng position) {
    setState(() {
      _circles.add(
        Circle(
          circleId: const CircleId('user_range'),
          center: position,
          radius: 300, // قطر الدائرة 300 متر
          fillColor: Colors.blue.withOpacity(0.1),
          strokeColor: Colors.blue.withOpacity(0.5),
          strokeWidth: 2,
        ),
      );
    });
  }

  // 3. جلب الموقع الحالي لمرة واحدة والتركيز عليه
  Future<void> _getCurrentLocation() async {
    try {
      Position position = await Geolocator.getCurrentPosition();
      setState(() {
        _currentLatLng = LatLng(position.latitude, position.longitude);
        _isLoading = false;
      });
      _mapController?.animateCamera(CameraUpdate.newLatLngZoom(_currentLatLng, 15));
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  // 4. تحميل العلامات (Markers) للأماكن القريبة
  void _loadNearbyMarkers() {
    for (var place in _nearbyPlaces) {
      _markers.add(
        Marker(
          markerId: MarkerId(place['name']),
          position: LatLng(place['lat'], place['lng']),
          infoWindow: InfoWindow(title: place['name'], snippet: place['type']),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
        ),
      );
    }
  }

  // 5. تبديل نوع الخريطة (عادي / قمر صناعي)
  void _toggleMapType() {
    setState(() {
      _currentMapType = _currentMapType == MapType.normal ? MapType.satellite : MapType.normal;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // الخريطة مع كل الميزات
          GoogleMap(
            onMapCreated: (controller) => _mapController = controller,
            initialCameraPosition: CameraPosition(target: _currentLatLng, zoom: 14),
            mapType: _currentMapType,
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            markers: _markers,
            circles: _circles,
            onLongPress: (latLng) {
              // إضافة علامة جديدة عند الضغط المطول
              setState(() {
                _markers.add(Marker(
                  markerId: MarkerId(latLng.toString()),
                  position: latLng,
                  infoWindow: const InfoWindow(title: 'موقع محدد جديد'),
                ));
              });
            },
          ),

          if (_isLoading) const Center(child: CircularProgressIndicator()),

          // أزرار التحكم الجانبية
          Positioned(
            top: 60,
            right: 15,
            child: Column(
              children: [
                _CustomMapButton(icon: Icons.layers, onPressed: _toggleMapType),
                const SizedBox(height: 10),
                _CustomMapButton(icon: Icons.my_location, onPressed: _getCurrentLocation),
                const SizedBox(height: 10),
                _CustomMapButton(icon: Icons.add, onPressed: () => _mapController?.animateCamera(CameraUpdate.zoomIn())),
                const SizedBox(height: 10),
                _CustomMapButton(icon: Icons.remove, onPressed: () => _mapController?.animateCamera(CameraUpdate.zoomOut())),
              ],
            ),
          ),

          // شريط البحث والـ Chips (من تصميمك السابق)
          Positioned(
            top: 50,
            left: 15,
            right: 70,
            child: Column(
              children: [
                Card(
                  elevation: 8,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: TextField(
                      textAlign: TextAlign.right,
                      decoration: InputDecoration(
                        hintText: 'أين تريد الذهاب؟',
                        suffixIcon: Icon(Icons.search, color: Colors.blue),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    reverse: true,
                    children: const [
                      _CategoryChip(label: 'مطاعم', icon: Icons.fastfood),
                      _CategoryChip(label: 'توصيل', icon: Icons.delivery_dining),
                      _CategoryChip(label: 'صيدليات', icon: Icons.medical_services),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // قائمة الخدمات المنزلقة (من تصميمك السابق)
          DraggableScrollableSheet(
            initialChildSize: 0.15,
            minChildSize: 0.1,
            maxChildSize: 0.6,
            builder: (context, scrollController) {
              return Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
                  boxShadow: [BoxShadow(blurRadius: 15, color: Colors.black.withOpacity(0.1))],
                ),
                child: ListView.builder(
                  controller: scrollController,
                  itemCount: _nearbyPlaces.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return _buildSheetHeader();
                    }
                    final place = _nearbyPlaces[index - 1];
                    return ListTile(
                      leading: Icon(place['icon'], color: place['color']),
                      title: Text(place['name'], textAlign: TextAlign.right),
                      subtitle: Text(place['distance'], textAlign: TextAlign.right),
                      onTap: () {
                        // عند الضغط على مكان، الخريطة تركز عليه
                        _mapController?.animateCamera(
                            CameraUpdate.newLatLngZoom(LatLng(place['lat'], place['lng']), 17)
                        );
                      },
                    );
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSheetHeader() {
    return Column(
      children: [
        const SizedBox(height: 12),
        Container(width: 50, height: 5, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10))),
        const Padding(
          padding: EdgeInsets.all(15),
          child: Text('اكتشف الأماكن القريبة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}

// ويدجت زر مخصص
class _CustomMapButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;
  const _CustomMapButton({required this.icon, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      mini: true,
      heroTag: null,
      backgroundColor: Colors.white,
      onPressed: onPressed,
      child: Icon(icon, color: Colors.blueGrey),
    );
  }
}

// الـ Chip المخصص
class _CategoryChip extends StatelessWidget {
  final String label;
  final IconData icon;
  const _CategoryChip({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(left: 10),
      child: ActionChip(
        avatar: Icon(icon, size: 18, color: Colors.blue),
        label: Text(label),
        onPressed: () {},
      ),
    );
  }
