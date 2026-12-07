import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:provider/provider.dart';

import '../providers/calculator_provider.dart';
import '../utils/ad_manager.dart';

/// Bottom banner. Takes no space until an ad has loaded, retries with
/// backoff after a failure, and disappears while ads are removed.
class BannerAdWidget extends StatefulWidget {
  const BannerAdWidget({super.key});

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> {
  BannerAd? _bannerAd;
  bool _isLoaded = false;
  int _attempts = 0;
  Timer? _retryTimer;

  @override
  void initState() {
    super.initState();
    _loadAd();
  }

  Future<void> _loadAd() async {
    await AdManager.ensureReady();
    if (!mounted) return;
    _bannerAd = BannerAd(
      adUnitId: AdManager.bannerAdUnitId,
      request: const AdRequest(),
      size: AdSize.banner,
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          _attempts = 0;
          if (mounted) setState(() => _isLoaded = true);
        },
        onAdFailedToLoad: (ad, err) {
          ad.dispose();
          _bannerAd = null;
          AdManager.recordError('Banner', err);
          if (mounted) setState(() => _isLoaded = false);
          if (mounted && _attempts < AdManager.maxRetries) {
            _attempts++;
            _retryTimer = Timer(AdManager.retryDelay(_attempts), _loadAd);
          }
        },
      ),
    )..load();
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<CalculatorProvider>(context);
    final ad = _bannerAd;

    if (provider.areAdsRemoved || !_isLoaded || ad == null) {
      return const SizedBox.shrink();
    }

    return Container(
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(vertical: 4),
      color: provider.isDarkMode
          ? Colors.white10
          : Colors.black.withValues(alpha: 0.05),
      child: SizedBox(
        width: ad.size.width.toDouble(),
        height: ad.size.height.toDouble(),
        child: AdWidget(ad: ad),
      ),
    );
  }

  @override
  void dispose() {
    _retryTimer?.cancel();
    _bannerAd?.dispose();
    super.dispose();
  }
}
