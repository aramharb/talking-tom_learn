import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Tries a failed ad load again, waiting longer each time, so a phone that was offline when the app
/// started still gets its ads later. One instance per ad placement.
class AdRetry {
  static const delays = [Duration(seconds: 30), Duration(minutes: 1), Duration(minutes: 2), Duration(minutes: 5)];

  int _failures = 0;
  Timer? _timer;

  void failed(VoidCallback load) {
    _timer?.cancel();
    _timer = Timer(delays[_failures < delays.length ? _failures : delays.length - 1], load);
    _failures++;
  }

  /// A load worked (or the placement is gone): drop any waiting retry and start again from the shortest wait.
  void reset() {
    _timer?.cancel();
    _timer = null;
    _failures = 0;
  }
}

/// All the ads of the app, in one place. Every format is a no-op off Android (and in tests).
///
/// Rules this app follows, from the AdMob / Flutter documentation and Google Play's Families policy
/// (it is a children's app):
///  * Ads are requested child-directed, for under-age users and with the mildest rating (G): no
///    personalised ads.
///  * Only ONE ad placement is on screen at a time (banner on Home; native ad and the rewarded
///    button in the Shop; never both a banner and a native ad on one page).
///  * Interstitials only appear at natural breaks (a finished quiz round), never when the app
///    opens, never in the middle of a question, at most one every few rounds and minutes.
///  * Rewarded ads are always the child's own choice (a button or a "yes please" dialog) and the
///    reward is given in the reward callback only.
///  * Ads are loaded ahead, shown only once loaded, disposed when closed and reloaded.
///  * Debug and profile runs use Google's TEST ads. A format with an empty real id below is simply
///    switched off in the release build.
class Ads {
  // ---- real ids from AdMob. Paste the others here when the ad units are created. ----
  static const bannerId = 'ca-app-pub-9912715323055456/8087430380';
  static const interstitialId = '';
  static const rewardedId = '';
  static const rewardedInterstitialId = '';
  static const nativeId = '';

  /// App open ads are NOT allowed in apps for children (Designed for Families), so this stays off.
  static const appOpenId = '';
  static const appOpenEnabled = false;

  // ---- Google's test ids (Android) ----
  static const _testBanner = 'ca-app-pub-3940256099942544/6300978111';
  static const _testInterstitial = 'ca-app-pub-3940256099942544/1033173712';
  static const _testRewarded = 'ca-app-pub-3940256099942544/5224354917';
  static const _testRewardedInterstitial = 'ca-app-pub-3940256099942544/5354046379';
  static const _testNative = 'ca-app-pub-3940256099942544/2247696110';
  static const _testAppOpen = 'ca-app-pub-3940256099942544/9257395921';

  /// --dart-define=REAL_ADS=true shows the real ads in a debug run (a quick look only).
  static const _realAds = bool.fromEnvironment('REAL_ADS');
  static bool get _real => kReleaseMode || _realAds;

  static String _pick(String real, String test) => _real ? real : test;
  static String get bannerUnit => _pick(bannerId, _testBanner);
  static String get interstitialUnit => _pick(interstitialId, _testInterstitial);
  static String get rewardedUnit => _pick(rewardedId, _testRewarded);
  static String get rewardedInterstitialUnit => _pick(rewardedInterstitialId, _testRewardedInterstitial);
  static String get nativeUnit => _pick(nativeId, _testNative);
  static String get appOpenUnit => _pick(appOpenId, _testAppOpen);

  static bool get supported => !kIsWeb && Platform.isAndroid;

  static bool _started = false;
  static bool get started => _started;

  /// Starts the SDK once and begins loading the full-screen ads. Child-directed settings first.
  static Future<void> init() async {
    if (_started || !supported) return;
    _started = true;
    try {
      await MobileAds.instance.updateRequestConfiguration(RequestConfiguration(
        ageRestrictedTreatment: AgeRestrictedTreatment.child,
        // belt and braces for older SDK paths: child-directed (COPPA) and under the age of consent (GDPR-K)
        // ignore: deprecated_member_use
        tagForChildDirectedTreatment: TagForChildDirectedTreatment.yes,
        // ignore: deprecated_member_use
        tagForUnderAgeOfConsent: TagForUnderAgeOfConsent.yes,
        maxAdContentRating: MaxAdContentRating.g,
      ));
      await MobileAds.instance.initialize();
    } catch (_) {
      _started = false;
      return;
    }
    _loadInterstitial();
    _loadRewarded();
    _loadRewardedInterstitial();
  }

  static const _request = AdRequest();

  // ===================================================================================
  // Interstitial: a full-screen ad at a calm moment (after a finished quiz round)
  // ===================================================================================
  static InterstitialAd? _interstitial;
  static DateTime? _interstitialLoadedAt;
  static final _interstitialRetry = AdRetry();
  static int _rounds = 0;
  static DateTime _lastFullScreen = DateTime.now(); // the app opening counts as a "last ad"

  /// An interstitial every 3rd finished round, and never within 4 minutes of another full-screen ad
  /// (or of the app opening).
  static const roundsBetween = 3;
  static const minGap = Duration(minutes: 4);

  static void _loadInterstitial() {
    if (!supported || !_started || _interstitial != null) return;
    if (_real && interstitialId.isEmpty) return;
    InterstitialAd.load(
      adUnitId: interstitialUnit,
      request: _request,
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialRetry.reset();
          _interstitial?.dispose();
          _interstitial = ad;
          _interstitialLoadedAt = DateTime.now();
        },
        onAdFailedToLoad: (e) {
          debugPrint('Interstitial failed: ${e.code} ${e.message}');
          _interstitialRetry.failed(_loadInterstitial);
        },
      ),
    );
  }

  /// Call when a quiz round has finished. Shows an interstitial only when it is time and one is ready.
  static void roundFinished() {
    _rounds++;
    if (_rounds % roundsBetween != 0) return;
    if (DateTime.now().difference(_lastFullScreen) < minGap) return;
    final ad = _interstitial;
    if (ad == null) {
      _loadInterstitial();
      return;
    }
    // an ad that has waited more than an hour has expired
    if (DateTime.now().difference(_interstitialLoadedAt!) > const Duration(hours: 1)) {
      ad.dispose();
      _interstitial = null;
      _loadInterstitial();
      return;
    }
    _interstitial = null;
    _lastFullScreen = DateTime.now();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _lastFullScreen = DateTime.now();
        _loadInterstitial();
      },
      onAdFailedToShowFullScreenContent: (ad, e) {
        ad.dispose();
        _loadInterstitial();
      },
    );
    ad.show();
  }

  // ===================================================================================
  // Rewarded: the child chooses to watch a video and gets coins
  // ===================================================================================
  static RewardedAd? _rewarded;
  static final _rewardedRetry = AdRetry();
  static const rewardCoins = 15;

  static bool get rewardedReady => supported && _started && _rewarded != null;

  /// Rebuilds the button that offers the video when one becomes ready.
  static final ValueNotifier<int> rewardedChanged = ValueNotifier(0);

  static void _loadRewarded() {
    if (!supported || !_started || _rewarded != null) return;
    if (_real && rewardedId.isEmpty) return;
    RewardedAd.load(
      adUnitId: rewardedUnit,
      request: _request,
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedRetry.reset();
          _rewarded?.dispose();
          _rewarded = ad;
          rewardedChanged.value++;
        },
        onAdFailedToLoad: (e) {
          debugPrint('Rewarded failed: ${e.code} ${e.message}');
          _rewardedRetry.failed(_loadRewarded);
        },
      ),
    );
  }

  /// Shows the rewarded video. [onReward] runs only if the child watched enough to earn it.
  static bool showRewarded(VoidCallback onReward) {
    final ad = _rewarded;
    if (ad == null) return false;
    _rewarded = null;
    _lastFullScreen = DateTime.now();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _lastFullScreen = DateTime.now();
        _loadRewarded();
        rewardedChanged.value++;
      },
      onAdFailedToShowFullScreenContent: (ad, e) {
        ad.dispose();
        _loadRewarded();
        rewardedChanged.value++;
      },
    );
    ad.show(onUserEarnedReward: (ad, reward) => onReward());
    rewardedChanged.value++;
    return true;
  }

  // ===================================================================================
  // Rewarded interstitial: needs an intro screen with a clear reward and a way to say no
  // ===================================================================================
  static RewardedInterstitialAd? _rewardedInterstitial;
  static final _rewardedInterstitialRetry = AdRetry();

  static void _loadRewardedInterstitial() {
    if (!supported || !_started || _rewardedInterstitial != null) return;
    if (_real && rewardedInterstitialId.isEmpty) return;
    RewardedInterstitialAd.load(
      adUnitId: rewardedInterstitialUnit,
      request: _request,
      rewardedInterstitialAdLoadCallback: RewardedInterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedInterstitialRetry.reset();
          _rewardedInterstitial?.dispose();
          _rewardedInterstitial = ad;
        },
        onAdFailedToLoad: (e) {
          debugPrint('Rewarded interstitial failed: ${e.code} ${e.message}');
          _rewardedInterstitialRetry.failed(_loadRewardedInterstitial);
        },
      ),
    );
  }

  /// After a perfect round: asks (never forces) whether to watch a short video for bonus coins.
  static Future<void> offerBonus(BuildContext context, VoidCallback onReward) async {
    if (_rewardedInterstitial == null) return;
    if (DateTime.now().difference(_lastFullScreen) < const Duration(minutes: 2)) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('🎁 Bonus!'),
        content: Text('This is an ad for kids. Ask a grown-up if you may watch a short video and get $rewardCoins bonus coins.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No thanks')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('A grown-up said yes')),
        ],
      ),
    );
    final ad = _rewardedInterstitial;
    if (yes != true || ad == null) return;
    _rewardedInterstitial = null;
    _lastFullScreen = DateTime.now();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _lastFullScreen = DateTime.now();
        _loadRewardedInterstitial();
      },
      onAdFailedToShowFullScreenContent: (ad, e) {
        ad.dispose();
        _loadRewardedInterstitial();
      },
    );
    ad.show(onUserEarnedReward: (ad, reward) => onReward());
  }

  // ===================================================================================
  // App open: switched off (not allowed in apps for children). The code is here for a version of
  // the app that is not in the Designed for Families programme.
  // ===================================================================================
  static AppOpenAd? _appOpen;

  static void loadAppOpen() {
    if (!appOpenEnabled || !supported || !_started || _appOpen != null) return;
    AppOpenAd.load(
      adUnitId: appOpenUnit,
      request: _request,
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) => _appOpen = ad,
        onAdFailedToLoad: (e) => debugPrint('App open failed: ${e.code} ${e.message}'),
      ),
    );
  }

  /// Shown when the app comes back to the front (never at the very first launch).
  static void showAppOpenIfReady() {
    if (!appOpenEnabled) return;
    final ad = _appOpen;
    if (ad == null) {
      loadAppOpen();
      return;
    }
    if (DateTime.now().difference(_lastFullScreen) < minGap) return;
    _appOpen = null;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _lastFullScreen = DateTime.now();
        loadAppOpen();
      },
      onAdFailedToShowFullScreenContent: (ad, e) {
        ad.dispose();
        loadAppOpen();
      },
    );
    ad.show();
  }
}

/// The adaptive banner. Takes no room until an ad has really loaded, so an offline phone sees no gap.
class AdBanner extends StatefulWidget {
  const AdBanner({super.key});
  @override
  State<AdBanner> createState() => _AdBannerState();
}

class _AdBannerState extends State<AdBanner> {
  BannerAd? _ad;
  bool _loaded = false;
  bool _requested = false;
  final _retry = AdRetry();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_requested && Ads.supported) {
      _requested = true;
      _load(MediaQuery.sizeOf(context).width.truncate());
    }
  }

  Future<void> _load(int width) async {
    await Ads.init();
    if (!mounted || !Ads.started) return;
    // an adaptive banner fits the width of the screen: the recommended size
    // (the "large" adaptive banners are taller; the normal one leaves the game screen its room)
    // ignore: deprecated_member_use
    final size = await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(width) ?? AdSize.banner;
    if (!mounted) return;
    final ad = BannerAd(
      adUnitId: Ads.bannerUnit,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          _retry.reset();
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('Banner failed to load: ${error.code} ${error.message}');
          // a failed refresh keeps the banner already showing: AdMob tries again by itself
          if (_loaded) return;
          ad.dispose();
          if (!mounted) return;
          setState(() => _ad = null);
          _retry.failed(() => _load(width));
        },
      ),
    );
    _ad = ad;
    await ad.load();
  }

  @override
  void dispose() {
    _retry.reset();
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

/// A native ad drawn with Google's small template, for a calm place inside a list (the Shop).
/// Takes no room until it has loaded.
class NativeAdCard extends StatefulWidget {
  const NativeAdCard({super.key});
  @override
  State<NativeAdCard> createState() => _NativeAdCardState();
}

class _NativeAdCardState extends State<NativeAdCard> {
  NativeAd? _ad;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    if (Ads.supported && !(Ads._real && Ads.nativeId.isEmpty)) _load();
  }

  Future<void> _load() async {
    await Ads.init();
    if (!mounted || !Ads.started) return;
    final ad = NativeAd(
      adUnitId: Ads.nativeUnit,
      request: const AdRequest(),
      nativeTemplateStyle: NativeTemplateStyle(
        templateType: TemplateType.small,
        mainBackgroundColor: Colors.white,
        cornerRadius: 14,
      ),
      listener: NativeAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, e) {
          debugPrint('Native failed: ${e.code} ${e.message}');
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
    _ad?.dispose(); // disposed when the screen is left, to free memory
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (ad == null || !_loaded) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: ConstrainedBox(
        key: const ValueKey('native-ad'),
        constraints: const BoxConstraints(minWidth: 320, minHeight: 90, maxHeight: 120),
        child: AdWidget(ad: ad),
      ),
    );
  }
}

/// The rewarded-video button: "Watch a video: +15 coins". Only visible when a video is ready.
class RewardedButton extends StatelessWidget {
  final VoidCallback onReward;
  const RewardedButton({super.key, required this.onReward});

  @override
  Widget build(BuildContext context) {
    if (!Ads.supported) return const SizedBox.shrink();
    return ValueListenableBuilder<int>(
      valueListenable: Ads.rewardedChanged,
      builder: (context, _, child) {
        if (!Ads.rewardedReady) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: FilledButton.icon(
            key: const ValueKey('rewarded-button'),
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF43A047), minimumSize: const Size.fromHeight(46)),
            onPressed: () => Ads.showRewarded(onReward),
            icon: const Text('🎬', style: TextStyle(fontSize: 20)),
            label: Text('Ad for kids: watch a short video, +${Ads.rewardCoins} coins', style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
        );
      },
    );
  }
}
