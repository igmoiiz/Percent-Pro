import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../providers/calculator_provider.dart';
import 'consent_manager.dart';

class AdManager {
  AdManager._();

  // Actual Production IDs
  static const String _prodInterstitialId =
      'ca-app-pub-7995233823810215/9706871767';
  static const String _prodRewardedId =
      'ca-app-pub-7995233823810215/5306472656';
  static const String _prodBannerId = 'ca-app-pub-7995233823810215/6530044087';

  // Google Test IDs (Universal)
  static const String _testInterstitialId =
      'ca-app-pub-3940256099942544/1033173712';
  static const String _testRewardedId =
      'ca-app-pub-3940256099942544/5224354917';
  static const String _testBannerId = 'ca-app-pub-3940256099942544/6300978111';

  /// Hashed IDs of your own phones, so they get test ads from the real
  /// ad units (clicking your own live ads violates AdMob policy).
  /// Run the app once and look in logcat for:
  ///   "Use RequestConfiguration.Builder().setTestDeviceIds(Arrays.asList("...")"
  /// then paste that ID here.
  static const List<String> testDeviceIds = [];

  static String get bannerAdUnitId =>
      kDebugMode ? _testBannerId : _prodBannerId;
  static String get interstitialAdUnitId =>
      kDebugMode ? _testInterstitialId : _prodInterstitialId;
  static String get rewardedAdUnitId =>
      kDebugMode ? _testRewardedId : _prodRewardedId;

  // --- Initialization ---

  static Future<void>? _ready;

  /// Completes once consent has been gathered and the SDK initialised.
  /// Always completes (with timeouts), so ad loading can never hang forever.
  static Future<void> ensureReady() => _ready ??= _init();

  static Future<void> _init() async {
    try {
      await ConsentManager.gatherConsent().timeout(const Duration(seconds: 20));
    } catch (e) {
      debugPrint('Ads: consent step did not finish: $e');
    }
    try {
      if (testDeviceIds.isNotEmpty) {
        await MobileAds.instance.updateRequestConfiguration(
          RequestConfiguration(testDeviceIds: testDeviceIds),
        );
      }
      await MobileAds.instance.initialize().timeout(const Duration(seconds: 15));
    } catch (e) {
      debugPrint('Ads: SDK initialisation did not finish: $e');
    }
  }

  // --- Diagnostics ---

  /// Last ad error, shown in Settings (long-press the version label).
  static final ValueNotifier<String?> lastError = ValueNotifier(null);

  static void recordError(String format, LoadAdError error) {
    final text =
        '$format: code ${error.code} (${describeCode(error.code)}) '
        '${error.domain} – ${error.message}';
    debugPrint('Ads: $text');
    lastError.value = '$text\n${DateTime.now().toLocal()}';
  }

  static String describeCode(int code) => switch (code) {
    0 => 'internal error',
    1 => 'invalid request / wrong ad unit',
    2 => 'network error',
    3 => 'no fill – AdMob had no ad to serve',
    8 => 'app ID missing or invalid',
    9 => 'mediation no fill',
    _ => 'see AdMob error codes',
  };

  /// Delay before retry [attempt] (1-based): 10s, 20s, 40s, 80s.
  static Duration retryDelay(int attempt) =>
      Duration(seconds: 10 * (1 << (attempt - 1)));
  static const int maxRetries = 4;

  // --- Interstitial Ads ---

  static InterstitialAd? _interstitialAd;
  static int _interstitialAttempts = 0;
  static bool _interstitialLoading = false;
  static DateTime? _lastInterstitialShown;

  /// Minimum gap between two interstitials.
  static const Duration interstitialCooldown = Duration(seconds: 90);

  static Future<void> loadInterstitial() async {
    if (_interstitialAd != null || _interstitialLoading) return;
    _interstitialLoading = true;
    await ensureReady();
    InterstitialAd.load(
      adUnitId: interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialLoading = false;
          _interstitialAttempts = 0;
          _interstitialAd = ad;
        },
        onAdFailedToLoad: (err) {
          _interstitialLoading = false;
          _interstitialAd = null;
          recordError('Interstitial', err);
          if (_interstitialAttempts < maxRetries) {
            _interstitialAttempts++;
            Future.delayed(retryDelay(_interstitialAttempts), loadInterstitial);
          }
        },
      ),
    );
  }

  static void showInterstitial({required VoidCallback onAdClosed}) {
    final ad = _interstitialAd;
    if (ad == null) {
      onAdClosed();
      _interstitialAttempts = 0;
      loadInterstitial();
      return;
    }
    _interstitialAd = null;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        loadInterstitial();
        onAdClosed();
      },
      onAdFailedToShowFullScreenContent: (ad, err) {
        ad.dispose();
        loadInterstitial();
        onAdClosed();
      },
    );
    _lastInterstitialShown = DateTime.now();
    ad.show();
  }

  // --- Rewarded Ads ---

  static RewardedAd? _rewardedAd;
  static int _rewardedAttempts = 0;
  static bool _rewardedLoading = false;

  /// True while a rewarded video is ready to show.
  static final ValueNotifier<bool> rewardedReady = ValueNotifier(false);

  static Future<void> loadRewarded() async {
    if (_rewardedAd != null || _rewardedLoading) return;
    _rewardedLoading = true;
    await ensureReady();
    RewardedAd.load(
      adUnitId: rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedLoading = false;
          _rewardedAttempts = 0;
          _rewardedAd = ad;
          rewardedReady.value = true;
        },
        onAdFailedToLoad: (err) {
          _rewardedLoading = false;
          _rewardedAd = null;
          rewardedReady.value = false;
          recordError('Rewarded', err);
          if (_rewardedAttempts < maxRetries) {
            _rewardedAttempts++;
            Future.delayed(retryDelay(_rewardedAttempts), loadRewarded);
          }
        },
      ),
    );
  }

  /// Returns false (and starts a fresh load) if no video is ready yet.
  static bool showRewarded({
    required void Function(RewardItem) onRewardEarned,
    required VoidCallback onAdClosed,
    required VoidCallback onAdFailed,
  }) {
    final ad = _rewardedAd;
    if (ad == null) {
      _rewardedAttempts = 0;
      loadRewarded();
      return false;
    }
    _rewardedAd = null;
    rewardedReady.value = false;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        loadRewarded();
        onAdClosed();
      },
      onAdFailedToShowFullScreenContent: (ad, err) {
        ad.dispose();
        loadRewarded();
        onAdFailed();
      },
    );
    ad.show(onUserEarnedReward: (ad, reward) => onRewardEarned(reward));
    return true;
  }

  // --- Trigger Logic ---

  static void showInterstitialIfNeeded(CalculatorProvider provider) {
    if (provider.areAdsRemoved) return;

    provider.incrementCalcCount();
    final last = _lastInterstitialShown;
    final coolingDown =
        last != null && DateTime.now().difference(last) < interstitialCooldown;
    if (provider.calcCount >= 3 && !coolingDown) {
      AdManager.showInterstitial(onAdClosed: provider.resetCalcCount);
    }
  }
}
