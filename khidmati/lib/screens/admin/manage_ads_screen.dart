import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_theme.dart';

class ManageAdsScreen extends StatefulWidget {
  const ManageAdsScreen({super.key});

  @override
  State<ManageAdsScreen> createState() => _ManageAdsScreenState();
}

class _ManageAdsScreenState extends State<ManageAdsScreen> {
  final titleController = TextEditingController();
  final picker = ImagePicker();

  List<Map<String, dynamic>> ads = [];
  Uint8List? selectedImage;
  String? selectedExtension;
  bool isLoading = true;
  bool isSaving = false;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadAds();
  }

  @override
  void dispose() {
    titleController.dispose();
    super.dispose();
  }

  Future<void> loadAds() async {
    try {
      final result = await Supabase.instance.client
          .from('home_ads')
          .select('id, title, image_path, sort_order, is_active')
          .order('sort_order');

      if (!mounted) return;

      setState(() {
        ads = List<Map<String, dynamic>>.from(result);
        errorMessage = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => errorMessage = 'تعذر تحميل الإعلانات');
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> pickImage() async {
    try {
      final image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1600,
      );

      if (image == null) return;

      final extension = image.name.split('.').last.toLowerCase();

      if (!['jpg', 'jpeg', 'png', 'webp'].contains(extension)) {
        showMessage('اختر صورة JPG أو PNG أو WebP');
        return;
      }

      final bytes = await image.readAsBytes();

      if (bytes.length > 5 * 1024 * 1024) {
        showMessage('حجم الصورة يجب ألا يتجاوز 5 ميغابايت');
        return;
      }

      if (!mounted) return;

      setState(() {
        selectedImage = bytes;
        selectedExtension = extension;
      });
    } catch (_) {
      showMessage('تعذر اختيار الصورة');
    }
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> uploadAd() async {
    final title = titleController.text.trim();

    if (title.isEmpty || selectedImage == null) {
      showMessage('اكتب عنوان الإعلان واختر صورته');
      return;
    }

    if (isSaving) return;

    setState(() => isSaving = true);

    final supabase = Supabase.instance.client;
    final extension = selectedExtension ?? 'jpg';
    final fileName = '${DateTime.now().microsecondsSinceEpoch}.$extension';

    try {
      await supabase.storage
          .from('khidmati-ads')
          .uploadBinary(
            fileName,
            selectedImage!,
            fileOptions: FileOptions(
              contentType: extension == 'png'
                  ? 'image/png'
                  : extension == 'webp'
                  ? 'image/webp'
                  : 'image/jpeg',
              upsert: false,
            ),
          );

      try {
        await supabase.from('home_ads').insert({
          'title': title,
          'image_path': fileName,
          'sort_order': ads.length,
          'is_active': true,
        });
      } catch (_) {
        await supabase.storage.from('khidmati-ads').remove([fileName]);
        rethrow;
      }

      if (!mounted) return;

      titleController.clear();

      setState(() {
        selectedImage = null;
        selectedExtension = null;
      });

      showMessage('تم رفع الإعلان وتفعيله');
      await loadAds();
    } on StorageException catch (e) {
      showMessage('خطأ رفع الصورة: ${e.message}');
    } on PostgrestException catch (e) {
      showMessage('خطأ حفظ الإعلان: ${e.message}');
    } catch (_) {
      showMessage('تعذر إضافة الإعلان');
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  Future<void> toggleAd(Map<String, dynamic> ad) async {
    try {
      await Supabase.instance.client
          .from('home_ads')
          .update({'is_active': ad['is_active'] != true})
          .eq('id', ad['id']);

      await loadAds();
    } catch (_) {
      showMessage('تعذر تغيير حالة الإعلان');
    }
  }

  Future<void> deleteAd(Map<String, dynamic> ad) async {
    try {
      final supabase = Supabase.instance.client;

      await supabase.from('home_ads').delete().eq('id', ad['id']);

      await supabase.storage.from('khidmati-ads').remove([
        ad['image_path'] as String,
      ]);

      await loadAds();
      showMessage('تم حذف الإعلان');
    } catch (_) {
      showMessage('تعذر إكمال حذف الإعلان');
    }
  }

  @override
  Widget build(BuildContext context) {
    final storage = Supabase.instance.client.storage.from('khidmati-ads');

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('إدارة الإعلانات')),
        body: isLoading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const Text(
                    'إضافة إعلان جديد',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(
                      labelText: 'عنوان الإعلان',
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: isSaving ? null : pickImage,
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    label: const Text('اختيار صورة الإعلان'),
                  ),
                  if (selectedImage != null) ...[
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.memory(
                        selectedImage!,
                        height: 150,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: isSaving ? null : uploadAd,
                    icon: const Icon(Icons.cloud_upload_outlined),
                    label: Text(
                      isSaving ? 'جارٍ الرفع...' : 'رفع وتفعيل الإعلان',
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.green,
                    ),
                  ),
                  const Divider(height: 40),
                  const Text(
                    'الإعلانات الموجودة',
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                  ),
                  if (errorMessage != null)
                    Text(
                      errorMessage!,
                      style: const TextStyle(color: Colors.red),
                    ),
                  if (ads.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(20),
                      child: Text('لا توجد إعلانات حالياً'),
                    ),
                  ...ads.map((ad) {
                    final imageUrl = storage.getPublicUrl(
                      ad['image_path'] as String,
                    );

                    return Card(
                      margin: const EdgeInsets.only(top: 12),
                      child: Column(
                        children: [
                          Image.network(
                            imageUrl,
                            height: 140,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (_, error, stackTrace) =>
                                const Text('تعذر عرض الصورة'),
                          ),
                          ListTile(
                            title: Text(ad['title'] as String? ?? ''),
                            subtitle: Text(
                              ad['is_active'] == true
                                  ? 'الإعلان مفعّل'
                                  : 'الإعلان متوقف',
                            ),
                            trailing: Switch(
                              value: ad['is_active'] == true,
                              onChanged: (_) => toggleAd(ad),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () => deleteAd(ad),
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.red,
                            ),
                            label: const Text('حذف الإعلان'),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
      ),
    );
  }
}
