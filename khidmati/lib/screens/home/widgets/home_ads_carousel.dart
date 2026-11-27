import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class HomeAdsCarousel extends StatefulWidget {
  const HomeAdsCarousel({super.key});

  @override
  State<HomeAdsCarousel> createState() => _HomeAdsCarouselState();
}

class _HomeAdsCarouselState extends State<HomeAdsCarousel> {
  final PageController _controller = PageController();
  Timer? _timer;

  List<Map<String, dynamic>> _ads = [];
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _loadAds();
  }

  Future<void> _loadAds() async {
    try {
      final result = await Supabase.instance.client
          .from('home_ads')
          .select('id, title, image_path, sort_order')
          .eq('is_active', true)
          .order('sort_order');

      if (!mounted) return;

      setState(() {
        _ads = List<Map<String, dynamic>>.from(result);
      });

      if (_ads.length > 1) {
        _timer = Timer.periodic(const Duration(seconds: 5), (_) {
          if (!mounted || !_controller.hasClients) return;

          final nextPage = (_currentPage + 1) % _ads.length;

          _controller.animateToPage(
            nextPage,
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeInOut,
          );
        });
      }
    } catch (error) {
      debugPrint('تعذر تحميل الإعلانات: $error');
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_ads.isEmpty) {
      return const SizedBox.shrink();
    }

    final storage = Supabase.instance.client.storage;

    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 20, 16, 12),
          child: Align(
            alignment: Alignment.centerRight,
            child: Text(
              'إعلانات خدماتي',
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
            ),
          ),
        ),
        SizedBox(
          height: 180,
          child: PageView.builder(
            controller: _controller,
            itemCount: _ads.length,
            onPageChanged: (index) {
              setState(() => _currentPage = index);
            },
            itemBuilder: (context, index) {
              final ad = _ads[index];

              final imageUrl = storage
                  .from('khidmati-ads')
                  .getPublicUrl(ad['image_path'] as String);

              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Image.network(
                    imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, error, stackTrace) {
                      return const Center(child: Text('تعذر عرض الإعلان'));
                    },
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_ads.length, (index) {
            return Container(
              width: index == _currentPage ? 18 : 7,
              height: 7,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                color: index == _currentPage
                    ? const Color(0xFF00B900)
                    : Colors.grey.shade300,
                borderRadius: BorderRadius.circular(10),
              ),
            );
          }),
        ),
      ],
    );
  }
}
