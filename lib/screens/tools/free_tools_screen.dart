import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../config/api_endpoints.dart';
import '../../config/theme.dart';
import '../../providers/locale_provider.dart';

class FreeToolsScreen extends StatefulWidget {
  const FreeToolsScreen({super.key});

  @override
  State<FreeToolsScreen> createState() => _FreeToolsScreenState();
}

class _FreeToolsScreenState extends State<FreeToolsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Smart GPA / CGPA Calculator state
  double _gpaScale = 5.0;
  final List<TextEditingController> _gpaCtrls = [
    TextEditingController(text: '5.0'),
    TextEditingController(text: '5.0'),
    TextEditingController(text: '4.5'),
    TextEditingController(text: '4.0'),
  ];

  // Negative Marking Calculator state
  final _totalQCtrl = TextEditingController(text: '100');
  final _correctCtrl = TextEditingController(text: '72');
  final _wrongCtrl = TextEditingController(text: '16');
  double _negPerWrong = 0.25;

  // Pomodoro Timer state
  static const int _focusSeconds = 25 * 60;
  static const int _breakSeconds = 5 * 60;
  bool _isBreakMode = false;
  int _secondsRemaining = _focusSeconds;
  bool _timerRunning = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _timer?.cancel();
    for (final c in _gpaCtrls) {
      c.dispose();
    }
    _totalQCtrl.dispose();
    _correctCtrl.dispose();
    _wrongCtrl.dispose();
    super.dispose();
  }

  Future<void> _launchWeb(String url) async {
    final uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
  }

  double _calculateGpa() {
    if (_gpaCtrls.isEmpty) return 0;
    double sum = 0;
    int count = 0;
    for (final c in _gpaCtrls) {
      final v = double.tryParse(c.text.trim());
      if (v != null && v >= 0) {
        sum += v.clamp(0.0, _gpaScale).toDouble();
        count++;
      }
    }
    if (count == 0) return 0;
    return sum / count;
  }

  void _toggleTimer() {
    if (_timerRunning) {
      _timer?.cancel();
      setState(() => _timerRunning = false);
      return;
    }

    setState(() => _timerRunning = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_secondsRemaining <= 1) {
        t.cancel();
        setState(() {
          _timerRunning = false;
          _isBreakMode = !_isBreakMode;
          _secondsRemaining = _isBreakMode ? _breakSeconds : _focusSeconds;
        });
      } else {
        setState(() => _secondsRemaining--);
      }
    });
  }

  void _resetTimer({bool? breakMode}) {
    _timer?.cancel();
    setState(() {
      if (breakMode != null) _isBreakMode = breakMode;
      _timerRunning = false;
      _secondsRemaining = _isBreakMode ? _breakSeconds : _focusSeconds;
    });
  }

  String _formatSeconds(int totalSeconds) {
    final m = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final en = !context.watch<LocaleProvider>().isBengali;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = isDark ? SikhunTheme.darkPrimary : SikhunTheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: Text(en ? 'Free Study Tools & Map' : 'ফ্রি স্টাডি টুলস ও মানচিত্র'),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: primary,
          labelColor: primary,
          tabs: [
            Tab(text: en ? 'Bangladesh Map' : 'বাংলাদেশ মানচিত্র'),
            Tab(text: en ? 'GPA Calculator' : 'GPA ক্যালকুলেটর'),
            Tab(text: en ? 'Negative Marking' : 'নেগেটিভ মার্কিং'),
            Tab(text: en ? 'Study Timer' : 'স্টাডি টাইমার'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildWebToolsTab(en, primary),
          _buildGpaTab(en, primary),
          _buildNegativeMarkingTab(en, primary),
          _buildPomodoroTab(en, primary),
        ],
      ),
    );
  }

  Widget _buildWebToolsTab(bool en, Color primary) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Hero Interactive Bangladesh Map Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF065F46), Color(0xFF047857)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(35),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.map_outlined, color: Colors.white, size: 28),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          en ? 'Interactive Bangladesh Map' : 'বাংলাদেশ ইন্টারেক্টিভ মানচিত্র',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          en
                              ? '8 Divisions • 64 Districts • 30 Rivers • 63 Public Universities'
                              : '৮ বিভাগ • ৬৪ জেলা • ৩০ নদ-নদী • ৬৩ পাবলিক বিশ্ববিদ্যালয়',
                          style: const TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                en
                    ? 'Explore clickable divisions, districts, rivers, and universities with BCS & admission GK notes and quizzes.'
                    : 'বিসিএস ও বিশ্ববিদ্যালয় ভর্তি প্রস্তুতির জন্য প্রতিটি বিভাগ, জেলা, নদ-নদী ও বিশ্ববিদ্যালয়ের বিস্তারিত তথ্য ও কুইজ দেখুন।',
                style: const TextStyle(color: Colors.white, fontSize: 12.5, height: 1.45),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ElevatedButton.icon(
                    onPressed: () => _launchWeb(ApiEndpoints.webBangladeshMap),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF065F46),
                    ),
                    icon: const Icon(Icons.explore, size: 18),
                    label: Text(en ? 'Open Map Explorer' : 'মানচিত্র খুলুন'),
                  ),
                  OutlinedButton(
                    onPressed: () => _launchWeb('${ApiEndpoints.webBangladeshMap}/divisions'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white54),
                    ),
                    child: Text(en ? 'Divisions' : '৮ বিভাগ'),
                  ),
                  OutlinedButton(
                    onPressed: () => _launchWeb('${ApiEndpoints.webBangladeshMap}/universities'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white54),
                    ),
                    child: Text(en ? 'Universities' : 'বিশ্ববিদ্যালয়'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        _webToolTile(
          icon: Icons.fact_check_outlined,
          color: primary,
          title: en ? 'SSC / HSC Board Result Checker' : 'বোর্ড রেজাল্ট ও GPA চেকার',
          subtitle: en
              ? 'Fast portal to check Bangladesh Education Board exam results.'
              : 'এসএসসি, এইচএসসি ও দাখিল পরীক্ষার ফলাফল দ্রুত দেখুন।',
          onTap: () => _launchWeb(ApiEndpoints.webResultChecker),
        ),
        _webToolTile(
          icon: Icons.quiz_outlined,
          color: Colors.indigo,
          title: en ? 'Public SEO Question Hub' : 'পাবলিক প্রশ্ন ও উত্তর হাব',
          subtitle: en
              ? 'Browse curated MCQ questions & explanations across subjects.'
              : 'বিভিন্ন বিষয়ের হাজার হাজার প্রশ্ন ও ব্যাখ্যা ফ্রি পড়ুন।',
          onTap: () => _launchWeb(ApiEndpoints.webQuestionHub),
        ),
        _webToolTile(
          icon: Icons.handyman_outlined,
          color: Colors.deepOrange,
          title: en ? 'All Online Student Tools' : 'সকল ফ্রি অনলাইন স্টুডেন্ট টুলস',
          subtitle: en
              ? 'Photo/Signature resizer, PDF converter, JSON/Code tools & more.'
              : 'ছবি-স্বাক্ষর রিসাইজার, পিডিএফ ও ভর্তি সহায়ক সকল টুলস।',
          onTap: () => _launchWeb(ApiEndpoints.webTools),
        ),
      ],
    );
  }

  Widget _webToolTile({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withAlpha(24),
          child: Icon(icon, color: color),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        trailing: const Icon(Icons.open_in_new, size: 18),
        onTap: onTap,
      ),
    );
  }

  Widget _buildGpaTab(bool en, Color primary) {
    final gpa = _calculateGpa();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: primary.withAlpha(20),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: primary.withAlpha(60)),
          ),
          child: Column(
            children: [
              Text(
                en ? 'Calculated GPA / CGPA' : 'আপনার গড় GPA / CGPA',
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              Text(
                gpa.toStringAsFixed(2),
                style: TextStyle(fontSize: 36, fontWeight: FontWeight.w900, color: primary),
              ),
              Text(
                en ? 'Out of ${_gpaScale.toStringAsFixed(1)} scale' : 'সর্বোচ্চ ${_gpaScale.toStringAsFixed(1)} স্কেলে',
                style: const TextStyle(fontSize: 12, color: SikhunTheme.mutedDark),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Text(en ? 'Scale:' : 'স্কেল:', style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(width: 10),
            ChoiceChip(
              label: const Text('SSC/HSC (5.0)'),
              selected: _gpaScale == 5.0,
              onSelected: (_) => setState(() => _gpaScale = 5.0),
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              label: const Text('CGPA (4.0)'),
              selected: _gpaScale == 4.0,
              onSelected: (_) => setState(() => _gpaScale = 4.0),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ...List.generate(_gpaCtrls.length, (i) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _gpaCtrls[i],
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: en ? 'Subject ${i + 1} Grade Point' : 'বিষয় ${i + 1} এর পয়েন্ট',
                    ),
                  ),
                ),
                if (_gpaCtrls.length > 1)
                  IconButton(
                    icon: const Icon(Icons.remove_circle_outline, color: SikhunTheme.danger),
                    onPressed: () {
                      setState(() {
                        final removed = _gpaCtrls.removeAt(i);
                        removed.dispose();
                      });
                    },
                  ),
              ],
            ),
          );
        }),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () {
            setState(() {
              _gpaCtrls.add(TextEditingController(text: _gpaScale.toStringAsFixed(1)));
            });
          },
          icon: const Icon(Icons.add),
          label: Text(en ? 'Add Subject' : 'নতুন বিষয় যোগ করুন'),
        ),
      ],
    );
  }

  Widget _buildNegativeMarkingTab(bool en, Color primary) {
    final total = int.tryParse(_totalQCtrl.text.trim()) ?? 0;
    final correct = int.tryParse(_correctCtrl.text.trim()) ?? 0;
    final wrong = int.tryParse(_wrongCtrl.text.trim()) ?? 0;
    final netScore = correct - (wrong * _negPerWrong);
    final pct = total > 0 ? ((netScore / total) * 100).clamp(-100.0, 100.0).toDouble() : 0.0;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: SikhunTheme.success.withAlpha(20),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: SikhunTheme.success.withAlpha(60)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Column(
                children: [
                  Text(en ? 'Net Score' : 'প্রাপ্ত নম্বর', style: const TextStyle(fontSize: 12)),
                  Text(
                    netScore.toStringAsFixed(2),
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      color: SikhunTheme.success,
                    ),
                  ),
                ],
              ),
              Column(
                children: [
                  Text(en ? 'Accuracy' : 'শতাংশ', style: const TextStyle(fontSize: 12)),
                  Text(
                    '${pct.toStringAsFixed(1)}%',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: primary),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _totalQCtrl,
          keyboardType: TextInputType.number,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(labelText: en ? 'Total Questions' : 'মোট প্রশ্ন সংখ্যা'),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _correctCtrl,
          keyboardType: TextInputType.number,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(labelText: en ? 'Correct Answers' : 'সঠিক উত্তর'),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _wrongCtrl,
          keyboardType: TextInputType.number,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(labelText: en ? 'Wrong Answers' : 'ভুল উত্তর'),
        ),
        const SizedBox(height: 14),
        Text(
          en ? 'Penalty per Wrong Answer:' : 'প্রতি ভুল উত্তরে কাটা নম্বর:',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [0.25, 0.50, 1.0].map((v) {
            return ChoiceChip(
              label: Text('-$v'),
              selected: _negPerWrong == v,
              onSelected: (_) => setState(() => _negPerWrong = v),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildPomodoroTab(bool en, Color primary) {
    final total = _isBreakMode ? _breakSeconds : _focusSeconds;
    final progress = (total - _secondsRemaining) / total;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: (_isBreakMode ? SikhunTheme.success : primary).withAlpha(24),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _isBreakMode
                    ? (en ? 'Break Time (5 min)' : 'বিরতির সময় (৫ মিনিট)')
                    : (en ? 'Deep Focus Session (25 min)' : 'গভীর মনোযোগ সেশন (২৫ মিনিট)'),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: _isBreakMode ? SikhunTheme.success : primary,
                ),
              ),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: 190,
              height: 190,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 190,
                    height: 190,
                    child: CircularProgressIndicator(
                      value: progress.clamp(0.0, 1.0).toDouble(),
                      strokeWidth: 10,
                      color: _isBreakMode ? SikhunTheme.success : primary,
                      backgroundColor: Colors.grey.withAlpha(45),
                    ),
                  ),
                  Text(
                    _formatSeconds(_secondsRemaining),
                    style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w900),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton.icon(
                  onPressed: _toggleTimer,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  ),
                  icon: Icon(_timerRunning ? Icons.pause : Icons.play_arrow),
                  label: Text(
                    _timerRunning ? (en ? 'Pause' : 'বিরতি') : (en ? 'Start Focus' : 'শুরু করুন'),
                  ),
                ),
                const SizedBox(width: 12),
                OutlinedButton.icon(
                  onPressed: () => _resetTimer(),
                  icon: const Icon(Icons.refresh),
                  label: Text(en ? 'Reset' : 'রিসেট'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: () => _resetTimer(breakMode: !_isBreakMode),
              child: Text(
                _isBreakMode
                    ? (en ? 'Switch to 25m Focus' : '২৫ মিনিট পড়ার মোডে যান')
                    : (en ? 'Switch to 5m Break' : '৫ মিনিট বিরতির মোডে যান'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
