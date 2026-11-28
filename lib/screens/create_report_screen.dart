import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../core/constants.dart';
import '../core/theme.dart';
import '../models/report.dart';
import '../state/app_state.dart';

/// شاشة إنشاء بلاغ جديد (مفقود / موجود).
class CreateReportScreen extends StatefulWidget {
  const CreateReportScreen({super.key});

  @override
  State<CreateReportScreen> createState() => _CreateReportScreenState();
}

class _CreateReportScreenState extends State<CreateReportScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  ReportType _type = ReportType.lost;
  String? _category;
  String? _building;
  bool _unsureLocation = false; // لست متأكداً من المكان
  Uint8List? _imageBytes; // الصورة المختارة
  bool _submitting = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      // ضغط قوي حتى تناسب الصورة الحفظ داخل مستند Firestore (حد 1MB).
      final file = await ImagePicker()
          .pickImage(source: source, maxWidth: 600, imageQuality: 50);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (mounted) setState(() => _imageBytes = bytes);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذّر اختيار الصورة')),
        );
      }
    }
  }

  void _chooseImageSource() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('الكاميرا'),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('المعرض'),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    final state = context.read<AppState>();
    final user = state.currentUser!;
    final id = 'r${DateTime.now().millisecondsSinceEpoch}';
    try {
      // تُحفظ الصورة المضغوطة داخل مستند البلاغ في Firestore (data URI).
      final imageUrl = _imageBytes != null
          ? 'data:image/jpeg;base64,${base64Encode(_imageBytes!)}'
          : '';
      await state.addReport(Report(
        id: id,
        type: _type,
        category: _category!,
        title: _titleCtrl.text.trim(),
        building: _building ?? '',
        approximateLocation: _unsureLocation,
        notes: _notesCtrl.text.trim(),
        imageUrl: imageUrl,
        status: ReportStatus.open,
        ownerId: user.uid,
        ownerName: user.name,
        ownerPhone: user.phone,
        createdAt: DateTime.now(),
      ));
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم نشر البلاغ بنجاح ✅'),
          backgroundColor: AppTheme.found,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تعذّر نشر البلاغ. تحقق من الاتصال وحاول مجدداً.'),
          backgroundColor: AppTheme.lost,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('إبلاغ عن غرض')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // نوع البلاغ
            const Text('نوع البلاغ', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            SegmentedButton<ReportType>(
              segments: const [
                ButtonSegment(
                    value: ReportType.lost,
                    label: Text('مفقود'),
                    icon: Icon(Icons.search)),
                ButtonSegment(
                    value: ReportType.found,
                    label: Text('موجود'),
                    icon: Icon(Icons.volunteer_activism)),
              ],
              selected: {_type},
              onSelectionChanged: (s) => setState(() => _type = s.first),
            ),
            const SizedBox(height: 20),

            // اختيار صورة البلاغ (كاميرا / معرض)
            GestureDetector(
              onTap: _chooseImageSource,
              child: Container(
                height: 160,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.grey.shade400, width: 1.2),
                ),
                child: _imageBytes == null
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_a_photo_outlined,
                              size: 40, color: Colors.grey.shade600),
                          const SizedBox(height: 8),
                          const Text('إضافة صورة (كاميرا / معرض)'),
                        ],
                      )
                    : Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.memory(_imageBytes!, fit: BoxFit.cover),
                          Positioned(
                            top: 8,
                            left: 8,
                            child: CircleAvatar(
                              backgroundColor: Colors.black54,
                              radius: 18,
                              child: IconButton(
                                icon: const Icon(Icons.close,
                                    color: Colors.white, size: 18),
                                onPressed: () =>
                                    setState(() => _imageBytes = null),
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 20),

            // نوع الصنف
            DropdownButtonFormField<String>(
              initialValue: _category,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'نوع الصنف'),
              items: kItemCategories
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (v) => setState(() => _category = v),
              validator: (v) => v == null ? 'اختر نوع الصنف' : null,
            ),
            const SizedBox(height: 16),

            // اسم/وصف المنتج
            TextFormField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: 'اسم / وصف المنتج',
                hintText: 'مثال: سمّاعة AirPods بيضاء',
              ),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'الرجاء إدخال اسم المنتج' : null,
            ),
            const SizedBox(height: 16),

            // مفتاح: لست متأكداً من المكان
            Container(
              decoration: BoxDecoration(
                color: _unsureLocation
                    ? AppTheme.primary.withValues(alpha: 0.06)
                    : null,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: SwitchListTile(
                value: _unsureLocation,
                onChanged: (v) => setState(() => _unsureLocation = v),
                title: const Text('لست متأكداً من المكان بالضبط'),
                subtitle: const Text(
                    'اختر أقرب مكان تتوقّعه (اختياري)، أو اتركه فارغاً.',
                    style: TextStyle(fontSize: 12)),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12),
              ),
            ),
            const SizedBox(height: 12),

            // المبنى (إجباري عادةً، واختياري عند عدم التأكد)
            DropdownButtonFormField<String>(
              initialValue: _building,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: _unsureLocation
                    ? 'أقرب مكان أتوقّعه (اختياري)'
                    : 'المبنى / الموقع',
                prefixIcon: Icon(_unsureLocation
                    ? Icons.help_outline
                    : Icons.place_outlined),
              ),
              items: kBuildings
                  .map((b) => DropdownMenuItem(value: b, child: Text(b)))
                  .toList(),
              onChanged: (v) => setState(() => _building = v),
              validator: (v) =>
                  (!_unsureLocation && v == null) ? 'اختر المبنى' : null,
            ),
            const SizedBox(height: 16),

            // ملاحظات
            TextFormField(
              controller: _notesCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'ملاحظات (اختياري)',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 24),

            ElevatedButton.icon(
              onPressed: _submitting ? null : _submit,
              icon: _submitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.send),
              label: Text(_submitting ? 'جارٍ النشر...' : 'نشر البلاغ'),
            ),
          ],
        ),
      ),
    );
  }
}
