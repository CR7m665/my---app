import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/account_types.dart';
import 'map_picker_screen.dart';

import 'package:latlong2/latlong.dart';

import 'profile_setup_screen.dart';

class LocationScreen extends StatefulWidget {
  final String phone;
  final String? accountType;
  final String? category;
  final String? businessName;

  const LocationScreen({
    super.key,
    required this.phone,
    this.accountType,
    this.category,
    this.businessName,
  });

  @override
  State<LocationScreen> createState() => _LocationScreenState();
}

class _LocationScreenState extends State<LocationScreen> {
  String governorate = 'البصرة';
  String district = 'أم قصر';
  Position? position;
  LatLng? selectedMapLocation;
  bool isLocating = false;

  static const districtsByGovernorate = {
    'البصرة': ['البصرة', 'الزبير', 'أبو الخصيب', 'أم قصر'],
    'بغداد': ['الرصافة', 'الكرخ', 'أبو غريب', 'المدائن'],
    'ذي قار': ['الناصرية', 'سوق الشيوخ', 'الشطرة'],
    'ميسان': ['العمارة', 'المجر الكبير', 'الكحلاء'],
  };

  Future<void> determinePosition() async {
    setState(() => isLocating = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _showLocationError('فعّل خدمة الموقع في جهازك ثم حاول مجدداً');
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        _showLocationError('يلزم السماح بالوصول إلى الموقع للمتابعة');
        return;
      }
      if (permission == LocationPermission.deniedForever) {
        _showLocationError(
          'السماح بالموقع مرفوض نهائياً. فعّله من إعدادات الجهاز',
        );
        return;
      }
      final currentPosition = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      setState(() {
        position = currentPosition;
        selectedMapLocation = null;
      });
    } on Exception {
      _showLocationError('تعذر تحديد موقعك. اختر المحافظة والقضاء يدوياً');
    } finally {
      if (mounted) setState(() => isLocating = false);
    }
  }

  void _showLocationError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> openMapPicker() async {
    final result = await Navigator.push<LatLng>(
      context,
      MaterialPageRoute(
        builder: (_) => MapPickerScreen(
          initialLatitude: selectedMapLocation?.latitude ?? position?.latitude,
          initialLongitude:
              selectedMapLocation?.longitude ?? position?.longitude,
        ),
      ),
    );

    if (result != null && mounted) {
      setState(() => selectedMapLocation = result);
    }
  }

  void continueNext() {
    if (AccountTypes.isProvider(widget.accountType) &&
        selectedMapLocation == null &&
        position == null) {
      _showLocationError('يرجى تحديد موقعك قبل متابعة التسجيل');
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProfileSetupScreen(
          phone: widget.phone,
          governorate: governorate,
          district: district,
          accountType: widget.accountType,
          category: widget.category,
          businessName: widget.businessName,
          latitude: selectedMapLocation?.latitude ?? position?.latitude,
          longitude: selectedMapLocation?.longitude ?? position?.longitude,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('تحديد الموقع')),
        body: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            children: [
              const SizedBox(height: 25),

              const Icon(
                Icons.location_on_rounded,
                color: AppTheme.green,
                size: 75,
              ),

              const SizedBox(height: 15),

              const Text(
                'حدد موقعك',
                style: TextStyle(fontSize: 27, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 10),

              const Text(
                'نحتاج موقعك حتى نعرض لك الخدمات القريبة منك',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),

              const SizedBox(height: 30),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: isLocating ? null : determinePosition,
                  icon: const Icon(Icons.my_location_rounded),
                  label: Text(
                    isLocating
                        ? 'جارٍ تحديد الموقع...'
                        : position == null
                        ? 'تحديد موقعي تلقائياً'
                        : 'تم تحديد موقعي',
                  ),
                ),
              ),
              if (position != null) ...[
                const SizedBox(height: 8),
                Text(
                  'الموقع: ${position!.latitude.toStringAsFixed(5)}, '
                  '${position!.longitude.toStringAsFixed(5)}',
                  style: const TextStyle(color: AppTheme.green, fontSize: 12),
                  textAlign: TextAlign.center,
                ),
              ],

              const SizedBox(height: 25),

              DropdownButtonFormField<String>(
                initialValue: governorate,
                decoration: const InputDecoration(labelText: 'المحافظة'),
                items: const [
                  DropdownMenuItem(value: 'البصرة', child: Text('البصرة')),
                  DropdownMenuItem(value: 'بغداد', child: Text('بغداد')),
                  DropdownMenuItem(value: 'ذي قار', child: Text('ذي قار')),
                  DropdownMenuItem(value: 'ميسان', child: Text('ميسان')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      governorate = value;
                      district = districtsByGovernorate[value]!.first;
                    });
                  }
                },
              ),

              const SizedBox(height: 15),

              DropdownButtonFormField<String>(
                initialValue: district,
                decoration: const InputDecoration(
                  labelText: 'القضاء / الناحية',
                ),
                items: districtsByGovernorate[governorate]!
                    .map(
                      (item) =>
                          DropdownMenuItem(value: item, child: Text(item)),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      district = value;
                    });
                  }
                },
              ),

              const Spacer(),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: openMapPicker,
                  icon: const Icon(Icons.map_outlined),
                  label: Text(
                    selectedMapLocation == null
                        ? 'اختيار الموقع على الخريطة'
                        : 'تم اختيار الموقع على الخريطة ✓',
                  ),
                ),
              ),

              const SizedBox(height: 12),

              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: continueNext,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.green,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('متابعة', style: TextStyle(fontSize: 17)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
