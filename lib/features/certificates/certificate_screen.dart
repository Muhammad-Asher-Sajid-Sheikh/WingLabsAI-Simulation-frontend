import 'dart:io';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import '../../core/api/api_client.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/background_blobs.dart';
import '../../core/widgets/primary_button.dart';
import '../courses/data/courses_service.dart';

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
];

String _fmtDate(dynamic iso) {
  final d = DateTime.tryParse('$iso')?.toLocal();
  if (d == null) return '';
  return '${d.day} ${_months[d.month - 1]} ${d.year}';
}

/// Ek course ka certificate: eligibility check -> issue (POST) -> card dikhao
/// -> PDF download/open.
class CertificateScreen extends StatefulWidget {
  final String courseSlug;
  final String courseTitle;

  const CertificateScreen({
    super.key,
    required this.courseSlug,
    this.courseTitle = '',
  });

  @override
  State<CertificateScreen> createState() => _CertificateScreenState();
}

class _CertificateScreenState extends State<CertificateScreen> {
  bool _loading = true;
  bool _downloading = false;
  String? _error;
  Map<String, dynamic>? _cert;
  Map<String, dynamic>? _notReady; // eligibility jab course adhura ho

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _notReady = null;
    });
    try {
      final e = await ApiClient.instance
          .get('/certificates/eligibility/${widget.courseSlug}')
          as Map<String, dynamic>;
      final issued = e['already_issued'] == true;
      final eligible = e['eligible'] == true;
      if (!issued && !eligible) {
        if (!mounted) return;
        setState(() {
          _notReady = e;
          _loading = false;
        });
        return;
      }
      final cert = await ApiClient.instance
          .post('/certificates/${widget.courseSlug}') as Map<String, dynamic>;
      CoursesService.notifyChanged();
      if (!mounted) return;
      setState(() {
        _cert = cert;
        _loading = false;
      });
    } on ApiException catch (e) {
      _fail(e.message);
    } catch (_) {
      _fail('Could not load your certificate. Please try again.');
    }
  }

  void _fail(String msg) {
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = msg;
    });
  }

  Future<void> _download() async {
    final c = _cert;
    if (c == null || _downloading) return;
    setState(() => _downloading = true);
    try {
      final code = '${c['code']}';
      final bytes = await ApiClient.instance
          .getBytes('/certificates/$code/pdf', timeout: const Duration(seconds: 60));
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/certificate-$code.pdf');
      await file.writeAsBytes(bytes, flush: true);
      final r = await OpenFilex.open(file.path);
      if (r.type != ResultType.done) {
        _snack('Saved, but no PDF viewer app was found on this phone.');
      }
    } on ApiException catch (e) {
      _snack(e.message);
    } catch (_) {
      _snack('Could not download the certificate. Try again.');
    }
    if (mounted) setState(() => _downloading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: BackgroundBlobs(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 16, 6),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(Icons.arrow_back_rounded, color: AppColors.navy),
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    Text(
                      'Certificate',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(child: _content()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _message(IconData icon, String text, {bool retry = false}) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 52, color: AppColors.textGrey),
              const SizedBox(height: 12),
              Text(text,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: AppColors.textGrey, fontSize: 15, height: 1.5)),
              if (retry) ...[
                const SizedBox(height: 16),
                TextButton(onPressed: _load, child: const Text('Try again')),
              ],
            ],
          ),
        ),
      );

  Widget _content() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return _message(Icons.cloud_off_rounded, _error!, retry: true);
    }
    final nr = _notReady;
    if (nr != null) {
      final done = (nr['completed_pages'] as num?)?.toInt() ?? 0;
      final total = (nr['total_pages'] as num?)?.toInt() ?? 0;
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.lock_outline_rounded,
                  size: 52, color: AppColors.textGrey),
              const SizedBox(height: 14),
              Text(
                'Finish the course first',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'You have read $done of $total lessons. Read every lesson to unlock your certificate.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: AppColors.textGrey, fontSize: 15, height: 1.5),
              ),
              const SizedBox(height: 18),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: total == 0 ? 0 : done / total,
                  minHeight: 8,
                  backgroundColor: AppColors.softBlue,
                  color: AppColors.primaryLight,
                ),
              ),
            ],
          ),
        ),
      );
    }
    return _certificateView(_cert!);
  }

  Widget _certificateView(Map<String, dynamic> c) {
    final name = '${c['recipient_name'] ?? ''}';
    final course = '${c['course_title'] ?? widget.courseTitle}';
    final code = '${c['code'] ?? ''}';
    final date = _fmtDate(c['issued_at']);

    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
      children: [
        Center(
          child: Text(
            'Congratulations! 🎉',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: AppColors.navy,
            ),
          ),
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            gradient: AppColors.brandGradient,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              children: [
                const Icon(Icons.workspace_premium_rounded,
                    size: 56, color: Color(0xFFF2B01C)),
                const SizedBox(height: 10),
                const Text(
                  'CERTIFICATE OF COMPLETION',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    letterSpacing: 1.6,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryLight,
                  ),
                ),
                const SizedBox(height: 20),
                Text('This is to certify that',
                    style: TextStyle(color: AppColors.textGrey, fontSize: 14)),
                const SizedBox(height: 8),
                Text(
                  name,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 8),
                Text('has successfully completed',
                    style: TextStyle(color: AppColors.textGrey, fontSize: 14)),
                const SizedBox(height: 8),
                Text(
                  course,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 19,
                    height: 1.3,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 22),
                Divider(color: AppColors.softBlue),
                const SizedBox(height: 8),
                Text(
                  'Issued $date',
                  style: TextStyle(color: AppColors.textGrey, fontSize: 13.5),
                ),
                const SizedBox(height: 4),
                SelectableText(
                  'ID: $code',
                  style: TextStyle(
                    color: AppColors.textGrey,
                    fontSize: 13.5,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        PrimaryButton(
          text: 'Download PDF',
          icon: Icons.download_rounded,
          loading: _downloading,
          onPressed: _download,
        ),
      ],
    );
  }
}

/// Profile se: meri saari certificates ki list.
class MyCertificatesScreen extends StatefulWidget {
  const MyCertificatesScreen({super.key});

  @override
  State<MyCertificatesScreen> createState() => _MyCertificatesScreenState();
}

class _MyCertificatesScreenState extends State<MyCertificatesScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await ApiClient.instance.get('/certificates');
      final list = ((r as List?) ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      if (!mounted) return;
      setState(() {
        _items = list;
        _loading = false;
      });
    } on ApiException catch (e) {
      _fail(e.message);
    } catch (_) {
      _fail('Could not load your certificates.');
    }
  }

  void _fail(String m) {
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = m;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: BackgroundBlobs(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 16, 6),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(Icons.arrow_back_rounded, color: AppColors.navy),
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    Text(
                      'My certificates',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () => showDialog<void>(
                        context: context,
                        builder: (_) => const _VerifyDialog(),
                      ),
                      icon: const Icon(Icons.verified_rounded),
                      label: const Text('Verify'),
                    ),
                  ],
                ),
              ),
              Expanded(child: _body()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, style: TextStyle(color: AppColors.textGrey)),
            TextButton(onPressed: _load, child: const Text('Try again')),
          ],
        ),
      );
    }
    if (_items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Text(
            'No certificates yet. Read every lesson of a course to earn one.',
            textAlign: TextAlign.center,
            style:
                TextStyle(color: AppColors.textGrey, fontSize: 15, height: 1.5),
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
      children: [
        for (final c in _items)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => CertificateScreen(
                  courseSlug: '${c['course_slug']}',
                  courseTitle: '${c['course_title']}',
                ),
              )),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.softBlue, width: 1.2),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.workspace_premium_rounded,
                        size: 36, color: Color(0xFFF2B01C)),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${c['course_title']}',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.navy,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Issued ${_fmtDate(c['issued_at'])}',
                            style: TextStyle(
                                color: AppColors.textGrey, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: AppColors.navy),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Backend: GET /certificates/verify/{code} - kisi bhi certificate ki jaanch.
class _VerifyDialog extends StatefulWidget {
  const _VerifyDialog();

  @override
  State<_VerifyDialog> createState() => _VerifyDialogState();
}

class _VerifyDialogState extends State<_VerifyDialog> {
  final _code = TextEditingController();
  bool _busy = false;
  String? _message;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final code = _code.text.trim();
    if (code.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    String msg;
    try {
      final r = await ApiClient.instance
              .get('/certificates/verify/${Uri.encodeComponent(code)}')
          as Map<String, dynamic>;
      msg = r['valid'] == true
          ? 'Valid certificate\n${r['recipient_name']}\n${r['course_title']}'
          : 'No certificate found with this code.';
    } on ApiException catch (e) {
      msg = e.message;
    } catch (_) {
      msg = 'Could not verify. Please try again.';
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _message = msg;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Verify a certificate'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _code,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(labelText: 'Certificate code'),
            onSubmitted: (_) => _verify(),
          ),
          const SizedBox(height: 14),
          if (_busy) const CircularProgressIndicator(),
          if (_message != null) Text(_message!),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
        TextButton(onPressed: _verify, child: const Text('Verify')),
      ],
    );
  }
}
