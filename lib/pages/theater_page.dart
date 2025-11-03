import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

class TheaterPage extends StatefulWidget {
  const TheaterPage({super.key});

  @override
  State<TheaterPage> createState() => _TheaterPageState();
}

class _TheaterPageState extends State<TheaterPage> {
  String city = 'Detecting...';
  bool loading = true;
  String? dropdownValue; // dipakai untuk DropdownButtonFormField

  final List<String> theaters = [
    'XI CINEMA',
    'PONDOK KELAPA 21',
    'CGV',
    'CINEPOLIS',
    'CP MALL',
    'HERMES',
  ];

  @override
  void initState() {
    super.initState();
    _determinePositionAndCity();
  }

  Future<void> _determinePositionAndCity() async {
    setState(() {
      loading = true;
      city = 'Detecting...';
    });

    try {
      // 1) cek service location
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          city = 'Location disabled';
          loading = false;
          dropdownValue = city;
        });
        return;
      }

      // 2) cek permission
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        setState(() {
          city = 'Permission denied';
          loading = false;
          dropdownValue = city;
        });
        return;
      }

      if (permission == LocationPermission.deniedForever) {
        setState(() {
          city = 'Permission denied forever';
          loading = false;
          dropdownValue = city;
        });
        // optional: arahkan user untuk buka app settings
        return;
      }

      // 3) dapatkan posisi
      Position pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      // 4) reverse geocoding -> dapatkan city / locality
      List<Placemark> placemarks = await placemarkFromCoordinates(
        pos.latitude,
        pos.longitude,
      );

      String detectedCity = 'Unknown';
      if (placemarks.isNotEmpty) {
        final pm = placemarks.first;
        detectedCity =
            (pm.locality ??
                    pm.subAdministrativeArea ??
                    pm.administrativeArea ??
                    'Unknown')
                .toUpperCase();
      }

      setState(() {
        city = detectedCity;
        dropdownValue = city;
        loading = false;
      });
    } catch (e, st) {
      // tangani exception dengan jelas agar tidak hanya "Error" saja
      setState(() {
        city = 'Error: ${_shortError(e)}';
        dropdownValue = city;
        loading = false;
      });
      // untuk debug bisa print stack trace:
      // debugPrint('Geolocation error: $e\n$st');
    }
  }

  // helper: ringkas error untuk tampilan singkat
  String _shortError(Object e) {
    final s = e.toString();
    if (s.length > 40) return '${s.substring(0, 40)}...';
    return s;
  }

  // optional: buka setting aplikasi agar user bisa beri permission secara manual
  Future<void> _openAppSettings() async {
    bool opened = await Geolocator.openAppSettings();
    if (!opened) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Cannot open app settings')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('THEATER', style: TextStyle(letterSpacing: 1.2)),
        backgroundColor: Colors.indigo[900],
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Lokasi row
            Row(
              children: [
                const Icon(Icons.location_on_outlined),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: dropdownValue ?? city,
                    // sediakan beberapa pilihan sederhana (mis. detected city + manual)
                    items: [
                      DropdownMenuItem(
                        value: dropdownValue ?? city,
                        child: Text(
                          dropdownValue ?? city,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const DropdownMenuItem(
                        value: 'MANUAL',
                        child: Text('Select city manually'),
                      ),
                    ],
                    onChanged: (val) {
                      // jika user pilih MANUAL, kita bisa tampilkan dialog input city
                      if (val == 'MANUAL') {
                        _showManualCityDialog();
                      } else if (val != null) {
                        setState(() {
                          dropdownValue = val;
                          city = val;
                        });
                      }
                    },
                    decoration: const InputDecoration(border: InputBorder.none),
                  ),
                ),
                if (loading)
                  const Padding(
                    padding: EdgeInsets.only(left: 8),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                if (!loading &&
                    (city.startsWith('Permission') ||
                        city == 'Location disabled'))
                  IconButton(
                    icon: const Icon(Icons.settings),
                    tooltip: 'Open app settings',
                    onPressed: _openAppSettings,
                  ),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: _determinePositionAndCity,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.builder(
                itemCount: theaters.length,
                itemBuilder: (ctx, i) {
                  return Card(
                    elevation: 4,
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: ExpansionTile(
                      title: Text(
                        theaters[i],
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      children: [
                        ListTile(
                          title: const Text('Detail lokasi & jadwal'),
                          subtitle: Text('Kota: $city'),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // dialog untuk input manual nama kota
  void _showManualCityDialog() {
    final ctl = TextEditingController(text: city);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Enter city manually'),
        content: TextField(
          controller: ctl,
          decoration: const InputDecoration(hintText: 'City name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              final text = (ctl.text.trim());
              if (text.isNotEmpty) {
                setState(() {
                  city = text.toUpperCase();
                  dropdownValue = city;
                });
              }
              Navigator.pop(context);
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}
