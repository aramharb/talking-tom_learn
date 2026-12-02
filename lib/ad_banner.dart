import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// AdMob: one banner at the bottom of the home screen.
///
/// Debug and profile runs always use Google's TEST banner, so the real one is never clicked while
/// developing (that can get an AdMob account banned). Only a release build shows real ads.
class Ads {
  /// The AdMob application id lives in AndroidManifest.xml (com.google.android.gms.ads.APPLICATION_ID).
  static const bannerId = 'ca-app-pub-9912715323055456/8087430380';

  /// Google's own banner for testing (any app, Android).
  static const testBannerId = 'ca-app-pub-3940256099942544/6300978111';

  static String get bannerUnit => kReleaseMode ? bannerId : testBannerId;

  static bool get supported => !kIsWeb && Platform.isAndroid;

  static bool _started = false;

  /// Starts the SDK. Safe to call more than once, and does nothing off Android (or in tests).
  /// The app is for children, so ads are asked for as child-directed and with the mildest content.
  static Future<void> init() async {
    if (_started || !supported) return;
    _started = true;
    try {
      await MobileAds.instance.updateRequestConfiguration(RequestConfiguration(
        tagForChildDirectedTreatment: TagForChildDirectedTreatment.yes,
        tagForUnderAgeOfConsent: TagForUnderAgeOfConsent.yes,
        maxAdContentRating: MaxAdContentRating.g,
      ));
      await MobileAds.instance.initialize();
    } catch (_) {
      _started = false;
    }
  }
}

/// The banner. Takes no room until an ad has really loaded, so a phone that is offline sees no gap.
class AdBanner extends StatefulWidget {
  const AdBanner({super.key});
  @override
  State<AdBanner> createState() => _AdBannerState();
}

class _AdBannerState extends State<AdBanner> {
  BannerAd? _ad;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    if (Ads.supported) _load();
  }

  Future<void> _load() async {
    await Ads.init();
    if (!mounted || !Ads._started) return;
    final ad = BannerAd(
      adUnitId: Ads.bannerUnit,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('Banner failed to load: ${error.code} ${error.message}');
          ad.dispose();
          if (mounted) setState(() => _ad = null);
        },
      ),
    );
    _ad = ad;
    await ad.load();
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (ad == null || !_loaded) return const SizedBox.shrink();
    return SizedBox(
      key: const ValueKey('ad-banner'),
      width: ad.size.width.toDouble(),
      height: ad.size.height.toDouble(),
      child: AdWidget(ad: ad),
    );
  }
}
