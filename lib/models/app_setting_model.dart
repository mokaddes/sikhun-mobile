class AppSettingModel {
  final String siteName;
  final String siteNameBn;
  final String? siteTagline;
  final String? siteTaglineBn;
  final String? logoUrl;
  final String? faviconUrl;
  final String? seoImageUrl;
  final String? siteEmail;
  final String? sitePhone;
  final String? siteWhatsapp;
  final String? facebookUrl;
  final String? youtubeUrl;
  final String appVersion;

  AppSettingModel({
    this.siteName = 'SIKHUN',
    this.siteNameBn = 'শিখুন',
    this.siteTagline,
    this.siteTaglineBn = 'আপনার এআই পড়ার টেবিল',
    this.logoUrl,
    this.faviconUrl,
    this.seoImageUrl,
    this.siteEmail = 'info@sikhun.com',
    this.sitePhone = '+8801521478130',
    this.siteWhatsapp = '+8801521478130',
    this.facebookUrl = 'https://www.facebook.com/sikhun.page',
    this.youtubeUrl = 'https://www.youtube.com/channel/UCH9OZfiw80Ex6CSJhIOeGqQ',
    this.appVersion = '2.2.0',
  });

  factory AppSettingModel.fromJson(Map<String, dynamic> json) {
    final phone = json['site_phone']?.toString() ?? '+8801521478130';
    return AppSettingModel(
      siteName: json['site_name']?.toString() ?? 'SIKHUN',
      siteNameBn: json['site_name_bn']?.toString() ?? 'শিখুন',
      siteTagline: json['site_tagline']?.toString(),
      siteTaglineBn: json['site_tagline_bn']?.toString() ?? 'আপনার এআই পড়ার টেবিল',
      logoUrl: json['logo_url']?.toString(),
      faviconUrl: json['favicon_url']?.toString(),
      seoImageUrl: json['seo_image_url']?.toString(),
      siteEmail: json['site_email']?.toString() ?? 'info@sikhun.com',
      sitePhone: phone,
      siteWhatsapp: json['site_whatsapp']?.toString() ?? phone,
      facebookUrl: json['social_facebook']?.toString() ??
          json['facebook_url']?.toString() ??
          'https://www.facebook.com/sikhun.page',
      youtubeUrl: json['social_youtube']?.toString() ??
          json['youtube_url']?.toString() ??
          'https://www.youtube.com/channel/UCH9OZfiw80Ex6CSJhIOeGqQ',
      appVersion: json['app_version']?.toString() ?? '2.2.0',
    );
  }
}
