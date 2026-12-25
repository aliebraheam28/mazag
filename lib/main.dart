import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

void main() {
  runApp(const MazagApp());
}

class MazagApp extends StatelessWidget {
  const MazagApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mazag | مزاج',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF141824)),
        useMaterial3: true,
      ),
      home: const MazagHomeScreen(),
    );
  }
}

enum ModerationStatus { approved, warning, rejected }

class ModerationResult {
  final ModerationStatus status;
  final String reason;

  const ModerationResult(this.status, this.reason);
}

class ContentModerationService {
  static ModerationResult evaluate({
    required String text,
    File? imageFile,
  }) {
    final normalized = text.trim().toLowerCase();

    const blockedWords = ['copyright', 'nsfw', '18+', 'حرق', 'مسروق'];
    for (final word in blockedWords) {
      if (normalized.contains(word)) {
        return const ModerationResult(
          ModerationStatus.rejected,
          'تم رفض المنشور لاحتوائه على محتوى غير مناسب أو مخالف لحقوق النشر.',
        );
      }
    }

    const rumorWords = ['إشاعة', '100%', 'مؤكد علميا', 'fake', 'rumor'];
    for (final word in rumorWords) {
      if (normalized.contains(word)) {
        return const ModerationResult(
          ModerationStatus.warning,
          'تنبيه: قد يحتوي النص على معلومة غير مؤكدة أو مضللة.',
        );
      }
    }

    if (imageFile != null && !imageFile.existsSync()) {
      return const ModerationResult(
        ModerationStatus.warning,
        'تعذر التحقق من ملف الصورة محليًا، يرجى إعادة المحاولة.',
      );
    }

    return const ModerationResult(
      ModerationStatus.approved,
      'تمت الموافقة على المنشور وجاهز للنشر.',
    );
  }
}

class MazagPost {
  final String title;
  final String body;
  final File? imageFile;
  final ModerationResult moderation;

  const MazagPost({
    required this.title,
    required this.body,
    required this.moderation,
    this.imageFile,
  });
}

class MazagHomeScreen extends StatefulWidget {
  const MazagHomeScreen({super.key});

  @override
  State<MazagHomeScreen> createState() => _MazagHomeScreenState();
}

class _MazagHomeScreenState extends State<MazagHomeScreen> {
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _bodyController = TextEditingController();

  File? _selectedImage;
  ModerationResult? _lastCheck;

  final List<MazagPost> _posts = [
    const MazagPost(
      title: 'خُلاصة سريعة',
      body: 'القراءة حسب المود بتخلي المعلومة تثبت أسرع من الحفظ الإجباري.',
      moderation: ModerationResult(
        ModerationStatus.approved,
        'تمت الموافقة على المنشور وجاهز للنشر.',
      ),
    ),
  ];

  Future<void> _pickImageFromGallery() async {
    final XFile? picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked == null) return;

    setState(() {
      _selectedImage = File(picked.path);
      _lastCheck = ContentModerationService.evaluate(
        text: '${_titleController.text} ${_bodyController.text}',
        imageFile: _selectedImage,
      );
    });
  }

  void _publishPost() {
    final title = _titleController.text.trim();
    final body = _bodyController.text.trim();

    if (title.isEmpty && body.isEmpty && _selectedImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اكتب اقتباسًا أو اختر صورة من الاستوديو أولًا.')),
      );
      return;
    }

    final result = ContentModerationService.evaluate(
      text: '$title $body',
      imageFile: _selectedImage,
    );

    setState(() {
      _lastCheck = result;
      if (result.status != ModerationStatus.rejected) {
        _posts.insert(
          0,
          MazagPost(
            title: title.isEmpty ? 'منشور مزاج' : title,
            body: body,
            imageFile: _selectedImage,
            moderation: result,
          ),
        );
        _titleController.clear();
        _bodyController.clear();
        _selectedImage = null;
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(result.reason)),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Color _statusColor(ModerationStatus status) {
    switch (status) {
      case ModerationStatus.approved:
        return Colors.green;
      case ModerationStatus.warning:
        return Colors.amber.shade800;
      case ModerationStatus.rejected:
        return Colors.red;
    }
  }

  String _statusLabel(ModerationStatus status) {
    switch (status) {
      case ModerationStatus.approved:
        return 'مقبول';
      case ModerationStatus.warning:
        return 'تحذير';
      case ModerationStatus.rejected:
        return 'مرفوض';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('مزاج • Mazag'),
          centerTitle: true,
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _titleController,
                      decoration: const InputDecoration(
                        labelText: 'عنوان أو اسم الكتاب',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _bodyController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'اكتب اقتباسًا أو معلومة على الماشي',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (_selectedImage != null) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.file(
                          _selectedImage!,
                          height: 190,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _pickImageFromGallery,
                            icon: const Icon(Icons.photo_library_outlined),
                            label: const Text('اختر صورة'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _publishPost,
                            icon: const Icon(Icons.send_rounded),
                            label: const Text('نشر'),
                          ),
                        ),
                      ],
                    ),
                    if (_lastCheck != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        'حالة الفحص: ${_statusLabel(_lastCheck!.status)} — ${_lastCheck!.reason}',
                        style: TextStyle(
                          color: _statusColor(_lastCheck!.status),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'خلاصة مزاج',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ..._posts.map(
              (post) => Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            post.title,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Chip(
                            label: Text(_statusLabel(post.moderation.status)),
                            backgroundColor: _statusColor(post.moderation.status)
                                .withValues(alpha: 0.14),
                          ),
                        ],
                      ),
                      if (post.body.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(post.body),
                      ],
                      if (post.imageFile != null) ...[
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.file(
                            post.imageFile!,
                            height: 200,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

