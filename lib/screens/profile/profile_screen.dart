import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../config/api_endpoints.dart';
import '../../config/theme.dart';
import '../../providers/app_setting_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/locale_provider.dart';
import '../../providers/question_bank_provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/api_service.dart';
import '../../services/firebase_push_service.dart';
import '../../widgets/sikhun_brand_logo.dart';
import '../auth/login_screen.dart';
import '../auth/register_screen.dart';
import '../bookshelf/bookshelf_screen.dart';
import '../community/community_screen.dart';
import '../notifications/notification_screen.dart';
import '../plans/plans_screen.dart';
import '../tools/free_tools_screen.dart';
import '../wallet/wallet_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _launchWeb(String url) async {
    final uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
  }

  Future<void> _showEditProfileDialog(BuildContext context, AuthProvider auth) async {
    final user = auth.user;
    if (user == null) return;

    final nameCtrl = TextEditingController(text: user.name);
    final phoneCtrl = TextEditingController(text: user.phone ?? '');
    final instCtrl = TextEditingController(text: user.institution ?? '');
    String selectedType = user.type;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('প্রোফাইল ও স্টাডি লক্ষ্য পরিবর্তন',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 14),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'পূর্ণ নাম'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'মোবাইল নম্বর'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: instCtrl,
                  decoration: const InputDecoration(labelText: 'শিক্ষাপ্রতিষ্ঠান'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: const ['admission', 'job', 'hsc', 'ssc', 'university'].contains(selectedType)
                      ? selectedType
                      : 'admission',
                  decoration: const InputDecoration(labelText: 'শিক্ষা বিভাগ / স্টাডি লক্ষ্য'),
                  items: const [
                    DropdownMenuItem(value: 'admission', child: Text('বিশ্ববিদ্যালয় ভর্তি প্রস্তুতি')),
                    DropdownMenuItem(value: 'job', child: Text('বিসিএস ও চাকরি প্রস্তুতি')),
                    DropdownMenuItem(value: 'hsc', child: Text('উচ্চ মাধ্যমিক (HSC)')),
                    DropdownMenuItem(value: 'ssc', child: Text('মাধ্যমিক (SSC)')),
                    DropdownMenuItem(value: 'university', child: Text('বিশ্ববিদ্যালয় একাডেমিক')),
                  ],
                  onChanged: (v) {
                    if (v != null) setS(() => selectedType = v);
                  },
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      Navigator.pop(ctx);
                      final res = await auth.updateProfile(
                        name: nameCtrl.text.trim(),
                        phone: phoneCtrl.text.trim(),
                        institution: instCtrl.text.trim(),
                        type: selectedType,
                      );
                      if (!context.mounted) return;
                      if (res.success) {
                        await context.read<DashboardProvider>().fetchDashboard();
                        if (context.mounted) {
                          await context.read<QuestionBankProvider>().init();
                        }
                      }
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              res.success ? 'প্রোফাইল সফলভাবে আপডেট হয়েছে!' : (res.message ?? 'ব্যর্থ হয়েছে'),
                            ),
                            backgroundColor: res.success ? SikhunTheme.success : SikhunTheme.danger,
                          ),
                        );
                      }
                    },
                    child: const Text('সংরক্ষণ করুন'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showChangePasswordDialog(BuildContext context, AuthProvider auth) async {
    final curCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('পাসওয়ার্ড পরিবর্তন'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: curCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'বর্তমান পাসওয়ার্ড'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: newCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'নতুন পাসওয়ার্ড (সর্বনিম্ন ৮ অক্ষর)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: confCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'নতুন পাসওয়ার্ড নিশ্চিত করুন'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('বাতিল')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final res = await auth.updatePassword(
                currentPassword: curCtrl.text,
                password: newCtrl.text,
                passwordConfirmation: confCtrl.text,
              );
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    res.success ? 'পাসওয়ার্ড পরিবর্তন হয়েছে!' : (res.message ?? 'পরিবর্তন ব্যর্থ'),
                  ),
                  backgroundColor: res.success ? SikhunTheme.success : SikhunTheme.danger,
                ),
              );
            },
            child: const Text('আপডেট'),
          ),
        ],
      ),
    );
  }

  Future<void> _showFeedbackDialog(BuildContext context) async {
    final msgCtrl = TextEditingController();
    int rating = 5;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('অ্যাপ ও প্ল্যাটফর্ম সম্পর্কে মতামত'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) {
                  return IconButton(
                    icon: Icon(
                      i < rating ? Icons.star : Icons.star_border,
                      color: SikhunTheme.primary,
                    ),
                    onPressed: () => setS(() => rating = i + 1),
                  );
                }),
              ),
              TextField(
                controller: msgCtrl,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'আপনার পরামর্শ বা মতামত লিখুন...'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('বাতিল')),
            ElevatedButton(
              onPressed: () async {
                if (msgCtrl.text.trim().isEmpty) return;
                Navigator.pop(ctx);
                final res = await ApiService.post(
                  ApiEndpoints.feedback,
                  body: {
                    'type': 'feedback',
                    'rating': rating,
                    'message': msgCtrl.text.trim(),
                  },
                );
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(res.success ? 'ধন্যবাদ! আপনার মতামত পাঠানো হয়েছে।' : (res.message ?? 'ব্যর্থ হয়েছে')),
                    backgroundColor: res.success ? SikhunTheme.success : SikhunTheme.danger,
                  ),
                );
              },
              child: const Text('পাঠান'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showNotificationPreferencesDialog(BuildContext context, bool en) async {
    final prefsMap = <String, bool>{
      'admission_notice': true,
      'job_news': true,
      'exam_reminder': true,
      'special_offer': true,
      'blog_post': true,
      'book_recommendation': true,
    };
    final labels = <String, String>{
      'admission_notice': en ? 'Admission Notices' : 'ভর্তি বিজ্ঞপ্তি',
      'job_news': en ? 'Job & BCS Circulars' : 'চাকরি ও বিসিএস খবর',
      'exam_reminder': en ? 'Exam Reminders' : 'পরীক্ষার রিমাইন্ডার',
      'special_offer': en ? 'Special Offers & Coupons' : 'স্পেশাল অফার ও কুপন',
      'blog_post': en ? 'New Blog Guides' : 'নতুন ব্লগ ও গাইড',
      'book_recommendation': en ? 'Book Recommendations' : 'বইয়ের সাজেশন',
    };
    bool saving = false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(en ? 'Notification Preferences' : 'নোটিফিকেশন পছন্দসমূহ'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: prefsMap.keys.map((key) {
                return SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(labels[key] ?? key, style: const TextStyle(fontSize: 13.5)),
                  value: prefsMap[key] ?? true,
                  onChanged: (val) => setS(() => prefsMap[key] = val),
                );
              }).toList(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(ctx),
              child: Text(en ? 'Cancel' : 'বাতিল'),
            ),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      setS(() => saving = true);
                      final payload = prefsMap.entries
                          .map((e) => {'type': e.key, 'is_enabled': e.value})
                          .toList();
                      final res = await ApiService.put(
                        ApiEndpoints.updateNotifications,
                        body: {'preferences': payload},
                      );
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              res.success
                                  ? (en ? 'Notification preferences saved!' : 'নোটিফিকেশন সেটিংস সংরক্ষিত হয়েছে!')
                                  : (res.message ?? (en ? 'Update failed' : 'আপডেট ব্যর্থ হয়েছে')),
                            ),
                            backgroundColor: res.success ? SikhunTheme.success : SikhunTheme.danger,
                          ),
                        );
                      }
                    },
              child: Text(en ? 'Save' : 'সংরক্ষণ'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportStudentData(BuildContext context, bool en) async {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(en ? 'Preparing your account data...' : 'আপনার অ্যাকাউন্ট ডেটা তৈরি হচ্ছে...'),
        duration: const Duration(seconds: 2),
      ),
    );
    final res = await ApiService.get(ApiEndpoints.exportData);
    if (!context.mounted) return;
    if (!res.success || res.data == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res.message ?? (en ? 'Could not export data' : 'ডেটা এক্সপোর্ট করা যায়নি')),
          backgroundColor: SikhunTheme.danger,
        ),
      );
      return;
    }

    final prettyJson = const JsonEncoder.withIndent('  ').convert(res.data);
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(en ? 'Account Data Export' : 'অ্যাকাউন্ট ডেটা এক্সপোর্ট'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: SelectableText(
              prettyJson.length > 3500 ? '${prettyJson.substring(0, 3500)}\n...' : prettyJson,
              style: const TextStyle(fontSize: 11, fontFamily: 'monospace'),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(en ? 'Close' : 'বন্ধ করুন'),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.copy, size: 16),
            label: Text(en ? 'Copy JSON' : 'JSON কপি করুন'),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: prettyJson));
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(en ? 'Exported JSON copied to clipboard!' : 'সম্পূর্ণ JSON ডেটা কপি করা হয়েছে!'),
                    backgroundColor: SikhunTheme.success,
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Future<void> _showContactUsDialog(BuildContext context, AuthProvider auth, bool en) async {
    final nameCtrl = TextEditingController(text: auth.user?.name ?? '');
    final emailCtrl = TextEditingController(text: auth.user?.email ?? '');
    final subjectCtrl = TextEditingController();
    final messageCtrl = TextEditingController();
    bool sending = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  en ? 'Contact Sikhun Support' : 'সরাসরি যোগাযোগ করুন',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(labelText: en ? 'Your Name' : 'আপনার নাম'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(labelText: en ? 'Email Address' : 'ইমেইল ঠিকানা'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: subjectCtrl,
                  decoration: InputDecoration(labelText: en ? 'Subject' : 'বিষয়'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: messageCtrl,
                  maxLines: 3,
                  decoration: InputDecoration(labelText: en ? 'Message' : 'আপনার বার্তা লিখুন'),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: sending
                        ? null
                        : () async {
                            if (nameCtrl.text.trim().isEmpty ||
                                emailCtrl.text.trim().isEmpty ||
                                subjectCtrl.text.trim().isEmpty ||
                                messageCtrl.text.trim().isEmpty) {
                              return;
                            }
                            setS(() => sending = true);
                            final res = await ApiService.post(
                              ApiEndpoints.contact,
                              body: {
                                'name': nameCtrl.text.trim(),
                                'email': emailCtrl.text.trim(),
                                'subject': subjectCtrl.text.trim(),
                                'message': messageCtrl.text.trim(),
                              },
                            );
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    res.success
                                        ? (en ? 'Your message has been sent!' : 'আপনার বার্তা পাঠানো হয়েছে!')
                                        : (res.message ?? (en ? 'Failed to send message' : 'পাঠানো যায়নি')),
                                  ),
                                  backgroundColor: res.success ? SikhunTheme.success : SikhunTheme.danger,
                                ),
                              );
                            }
                          },
                    child: Text(sending
                        ? (en ? 'Sending...' : 'পাঠানো হচ্ছে...')
                        : (en ? 'Send Message' : 'বার্তা পাঠান')),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final appSetting = Provider.of<AppSettingProvider>(context);
    final themeProv = Provider.of<ThemeProvider>(context);
    final locale = Provider.of<LocaleProvider>(context);
    final en = !locale.isBengali;
    final user = auth.user;
    final settings = appSetting.settings;
    final whatsappDigits = (settings.siteWhatsapp ?? '+8801521478130').replaceAll(RegExp(r'[^0-9]'), '');

    return Scaffold(
      appBar: AppBar(
        title: const Text('প্রোফাইল ও সেটিংস'),
        actions: [
          if (auth.isAuthenticated)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'প্রোফাইল এডিট',
              onPressed: () => _showEditProfileDialog(context, auth),
            ),
          IconButton(
            icon: const Icon(Icons.notifications_none),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const NotificationScreen()),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Brand Identity Card
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  SikhunBrandLogo(compact: true, markSize: 34, isBangla: locale.isBengali),
                  const Spacer(),
                  const Text('Official App',
                      style: TextStyle(fontSize: 11, color: SikhunTheme.mutedDark)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          if (auth.isAuthenticated && user != null) ...[
            Card(
              elevation: 1.5,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(18.0),
                child: Column(
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 30,
                          backgroundColor: SikhunTheme.primary.withAlpha(30),
                          child: Text(
                            user.name.isNotEmpty ? user.name[0].toUpperCase() : 'S',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: SikhunTheme.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(user.name,
                                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 2),
                              Text(user.email,
                                  style: const TextStyle(color: SikhunTheme.mutedDark, fontSize: 13)),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: SikhunTheme.primary.withAlpha(20),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  user.typeLabelBn,
                                  style: const TextStyle(
                                    color: SikhunTheme.primary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit, color: SikhunTheme.primary),
                          onPressed: () => _showEditProfileDialog(context, auth),
                        ),
                      ],
                    ),
                    const Divider(height: 26),
                    InkWell(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const WalletScreen()),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.account_balance_wallet, color: SikhunTheme.accent),
                              SizedBox(width: 8),
                              Text('ওয়ালেট ব্যালেন্স', style: TextStyle(fontWeight: FontWeight.w600)),
                            ],
                          ),
                          Row(
                            children: [
                              Text(
                                '৳${user.walletBalance.toStringAsFixed(0)}',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: SikhunTheme.primary,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(Icons.chevron_right, size: 18),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Account & Subscriptions Section (Native!)
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.workspace_premium_outlined, color: SikhunTheme.primary),
                    title: const Text('সাবস্ক্রিপশন ও কাস্টম প্ল্যান'),
                    subtitle: const Text('সাধারণ, ভর্তি ও চাকরি বান্ডেল দেখুন'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const PlansScreen()),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.account_balance_wallet_outlined, color: SikhunTheme.accent),
                    title: const Text('ওয়ালেট, ইনভয়েস ও কুপন রিডিম'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const WalletScreen()),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.bookmarks_outlined, color: Colors.blueAccent),
                    title: const Text('আমার বুকশেলফ ও নিজস্ব PDF বই'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const BookshelfScreen()),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.card_giftcard_outlined, color: SikhunTheme.success),
                    title: const Text('রেফারেল ও বোনাস'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const CommunityScreen(initialTab: 1)),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.support_agent_outlined, color: SikhunTheme.primary),
                    title: const Text('সাপোর্ট ও হেল্প ডেস্ক'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const CommunityScreen(initialTab: 2)),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.lock_reset_outlined, color: SikhunTheme.primary),
                    title: const Text('পাসওয়ার্ড পরিবর্তন করুন'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _showChangePasswordDialog(context, auth),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ] else ...[
            Card(
              elevation: 1.5,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const Icon(Icons.account_circle_outlined, size: 54, color: SikhunTheme.primary),
                    const SizedBox(height: 12),
                    const Text(
                      'শিখুন অ্যাকাউন্টে সাইন-ইন করুন',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'আপনার বই, প্রশ্নব্যাংক, এআই চ্যাট এবং পরীক্ষার অগ্রগতি সংরক্ষণ করতে লগইন করুন।',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: SikhunTheme.mutedDark),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => const RegisterScreen()),
                              );
                            },
                            child: const Text('রেজিস্টার'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => const LoginScreen()),
                              );
                            },
                            child: const Text('লগইন'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Preferences (Dark Mode, Language, Leaderboard Opt-Out)
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('ডার্ক মোড (Dark Mode)'),
                  secondary: const Icon(Icons.dark_mode_outlined),
                  value: themeProv.isDarkMode,
                  onChanged: (_) => themeProv.toggleTheme(),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.language),
                  title: const Text('ভাষা (Language)'),
                  subtitle: Text(locale.isBengali ? 'বাংলা' : 'English'),
                  trailing: const Text('পরিবর্তন', style: TextStyle(color: SikhunTheme.primary)),
                  onTap: () => locale.toggleLocale(),
                ),
                if (auth.isAuthenticated && user != null) ...[
                  const Divider(height: 1),
                  const _PushNotificationToggleTile(),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.tune_outlined, color: SikhunTheme.primary),
                    title: Text(en ? 'Notification Categories' : 'নোটিফিকেশন ক্যাটাগরি সেটিংস'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _showNotificationPreferencesDialog(context, en),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: const Text('লিডারবোর্ডে আমার নাম লুকিয়ে রাখুন'),
                    secondary: const Icon(Icons.visibility_off_outlined),
                    value: user.leaderboardOptOut,
                    onChanged: (val) async {
                      final res = await auth.updateLeaderboardOptOut(val);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              res.success ? 'লিডারবোর্ড সেটিংস আপডেট হয়েছে' : (res.message ?? 'ব্যর্থ হয়েছে'),
                            ),
                          ),
                        );
                      }
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.download_outlined, color: SikhunTheme.primary),
                    title: Text(en ? 'Export My Data (JSON)' : 'আমার ডেটা এক্সপোর্ট করুন'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _exportStudentData(context, en),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Free Study Tools & Bangladesh Map
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: ListTile(
              leading: const Icon(Icons.map_outlined, color: Color(0xFF047857)),
              title: Text(en ? 'Free Study Tools & Bangladesh Map' : 'ফ্রি স্টাডি টুলস ও বাংলাদেশ মানচিত্র'),
              subtitle: Text(
                en
                    ? 'Interactive map, GPA, Negative Marking & Study Timer'
                    : 'বাংলাদেশ মানচিত্র, GPA, নেগেটিভ মার্কিং ও পড়ার টাইমার',
                style: const TextStyle(fontSize: 11.5),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const FreeToolsScreen()),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Official Contact & Social Channels
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.chat_outlined, color: Color(0xFF16A34A)),
                  title: Text(en ? 'WhatsApp Support' : 'হোয়াটসঅ্যাপ সাপোর্ট'),
                  subtitle: Text(settings.siteWhatsapp ?? '+8801521478130', style: const TextStyle(fontSize: 12)),
                  trailing: const Icon(Icons.open_in_new, size: 18),
                  onTap: () => _launchWeb('https://wa.me/$whatsappDigits'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.email_outlined, color: SikhunTheme.primary),
                  title: Text(en ? 'Email Us' : 'ইমেইল করুন'),
                  subtitle: Text(settings.siteEmail ?? 'info@sikhun.com', style: const TextStyle(fontSize: 12)),
                  trailing: const Icon(Icons.open_in_new, size: 18),
                  onTap: () => _launchWeb('mailto:${settings.siteEmail ?? 'info@sikhun.com'}'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.facebook, color: Color(0xFF1877F2)),
                  title: Text(en ? 'Sikhun Facebook Page' : 'শিখুন ফেসবুক পেজ'),
                  trailing: const Icon(Icons.open_in_new, size: 18),
                  onTap: () => _launchWeb(settings.facebookUrl ?? 'https://www.facebook.com/sikhun.page'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.play_circle_fill, color: Color(0xFFDC2626)),
                  title: Text(en ? 'Sikhun YouTube Channel' : 'শিখুন ইউটিউব চ্যানেল'),
                  trailing: const Icon(Icons.open_in_new, size: 18),
                  onTap: () => _launchWeb(
                    settings.youtubeUrl ?? 'https://www.youtube.com/channel/UCH9OZfiw80Ex6CSJhIOeGqQ',
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.contact_mail_outlined, color: SikhunTheme.primary),
                  title: Text(en ? 'Send Direct Contact Message' : 'সরাসরি মেসেজ পাঠান'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _showContactUsDialog(context, auth, en),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Support & Policies
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: Column(
              children: [
                if (auth.isAuthenticated) ...[
                  ListTile(
                    leading: const Icon(Icons.rate_review_outlined, color: SikhunTheme.primary),
                    title: const Text('মতামত / ফিডব্যাক পাঠান'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _showFeedbackDialog(context),
                  ),
                  const Divider(height: 1),
                ],
                ListTile(
                  leading: const Icon(Icons.help_outline, color: SikhunTheme.primary),
                  title: Text(en ? 'How It Works & FAQ' : 'কিভাবে কাজ করে ও সাধারণ প্রশ্ন (FAQ)'),
                  trailing: const Icon(Icons.open_in_new, size: 18),
                  onTap: () => _launchWeb('${ApiEndpoints.siteUrl}/faq'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.info_outline, color: SikhunTheme.primary),
                  title: Text(en ? 'About Sikhun.com' : 'শিখুন সম্পর্কে'),
                  trailing: const Icon(Icons.open_in_new, size: 18),
                  onTap: () => _launchWeb('${ApiEndpoints.siteUrl}/about'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined, color: SikhunTheme.primary),
                  title: const Text('প্রাইভেসি পলিসি'),
                  trailing: const Icon(Icons.open_in_new, size: 18),
                  onTap: () => _launchWeb('${ApiEndpoints.siteUrl}/privacy'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.description_outlined, color: SikhunTheme.primary),
                  title: const Text('শর্তাবলি (Terms)'),
                  trailing: const Icon(Icons.open_in_new, size: 18),
                  onTap: () => _launchWeb('${ApiEndpoints.siteUrl}/terms'),
                ),
                const Divider(height: 1),
                const ListTile(
                  leading: Icon(Icons.info_outline, color: SikhunTheme.primary),
                  title: Text('ভার্সন'),
                  subtitle: Text('SIKHUN Mobile v2.2.0 (Production)'),
                ),
                if (auth.isAuthenticated) ...[
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.delete_outline, color: SikhunTheme.danger),
                    title: const Text('অ্যাকাউন্ট ডিলিট করুন', style: TextStyle(color: SikhunTheme.danger)),
                    subtitle: const Text(
                      '৩০ দিনের মধ্যে পুনরায় লগইন করে অ্যাকাউন্ট ফিরিয়ে আনতে পারবেন',
                      style: TextStyle(fontSize: 11.5),
                    ),
                    onTap: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('অ্যাকাউন্ট ডিলিট (৩০ দিন রিকভারি)'),
                          content: const Text(
                            'আপনার অ্যাকাউন্টটি নিষ্ক্রিয় হয়ে ৩০ দিন পর স্থায়ীভাবে মুছে যাবে। এই ৩০ দিনের মধ্যে পুনরায় লগইন করলে আপনার অ্যাকাউন্ট অটোমেটিক ফিরে পাবেন। আপনি কি নিশ্চিত?',
                          ),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('বাতিল')),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(backgroundColor: SikhunTheme.danger),
                              onPressed: () => Navigator.pop(ctx, true),
                              child: const Text('হ্যাঁ, ডিলিট করুন'),
                            ),
                          ],
                        ),
                      );
                      if (confirm == true && context.mounted) {
                        final res = await auth.deleteAccount();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                res.success
                                    ? 'অ্যাকাউন্ট ডিলিট শিডিউল হয়েছে (৩০ দিনের মধ্যে লগইন করে ফিরিয়ে আনা যাবে)।'
                                    : (res.message ?? 'ব্যর্থ হয়েছে'),
                              ),
                              backgroundColor: res.success ? SikhunTheme.success : SikhunTheme.danger,
                            ),
                          );
                        }
                      }
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),

          if (auth.isAuthenticated)
            ElevatedButton.icon(
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('লগআউট'),
                    content: const Text('আপনি কি শিখুন অ্যাপ থেকে লগআউট করতে চান?'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('না')),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: SikhunTheme.danger),
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('হ্যাঁ, লগআউট'),
                      ),
                    ],
                  ),
                );
                if (confirm == true) {
                  await auth.logout();
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: SikhunTheme.danger.withAlpha(25),
                foregroundColor: SikhunTheme.danger,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: const Icon(Icons.logout),
              label: const Text('লগআউট করুন', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}

class _PushNotificationToggleTile extends StatefulWidget {
  const _PushNotificationToggleTile();

  @override
  State<_PushNotificationToggleTile> createState() => _PushNotificationToggleTileState();
}

class _PushNotificationToggleTileState extends State<_PushNotificationToggleTile> {
  bool _enabled = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    FirebasePushService.instance.isPushEnabled().then((val) {
      if (mounted) setState(() => _enabled = val);
    });
  }

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      title: const Text('পুশ নোটিফিকেশন (Firebase)'),
      subtitle: const Text(
        'নতুন ভর্তি/চাকরির বিজ্ঞপ্তি, ইনভয়েস ও অফার অ্যালার্ট',
        style: TextStyle(fontSize: 11.5),
      ),
      secondary: const Icon(Icons.notifications_active_outlined),
      value: _enabled,
      onChanged: _busy
          ? null
          : (val) async {
              setState(() => _busy = true);
              final updated = await FirebasePushService.instance.setPushEnabled(val);
              if (mounted) {
                setState(() {
                  _enabled = updated;
                  _busy = false;
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      updated ? 'পুশ নোটিফিকেশন চালু করা হয়েছে!' : 'পুশ নোটিফিকেশন বন্ধ করা হয়েছে।',
                    ),
                  ),
                );
              }
            },
    );
  }
}
