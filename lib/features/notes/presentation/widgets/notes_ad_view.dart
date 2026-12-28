import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../../../core/services/ad_service.dart';

class NotesAdView extends StatefulWidget {
  const NotesAdView.banner(this.ads, {super.key}) : _isBanner = true;

  const NotesAdView.native(this.ads, {super.key}) : _isBanner = false;

  static const nativeMinWidth = 320.0;

  final AdService ads;
  final bool _isBanner;

  @override
  State<NotesAdView> createState() => _NotesAdViewState();
}

class _NotesAdViewState extends State<NotesAdView> {
  AdWithView? _ad;
  bool _loaded = false;
  Timer? _retry;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final AdWithView ad;
    if (widget._isBanner) {
      ad = BannerAd(
        size: AdSize.banner,
        adUnitId: widget.ads.bannerId,
        request: AdService.request,
        listener: BannerAdListener(
          onAdLoaded: _markLoaded,
          onAdFailedToLoad: (ad, error) => _onLoadFailed(ad, error),
        ),
      );
    } else {
      ad = NativeAd(
        adUnitId: widget.ads.nativeId,
        request: AdService.request,
        nativeTemplateStyle: NativeTemplateStyle(
          templateType: TemplateType.medium,
          cornerRadius: 12,
        ),
        listener: NativeAdListener(
          onAdLoaded: _markLoaded,
          onAdFailedToLoad: (ad, error) => _onLoadFailed(ad, error),
        ),
      );
    }
    _ad = ad;
    try {
      await ad.load();
    } catch (error) {
      _onLoadFailed(ad, error);
    }
  }

  void _markLoaded(Ad ad) {
    if (!mounted || _ad != ad) return;
    setState(() => _loaded = true);
    if (kDebugMode) debugPrint('AdMob test ad loaded: ${ad.adUnitId}');
  }

  void _onLoadFailed(Ad ad, Object error) {
    if (_ad != ad) return;
    if (kDebugMode) debugPrint('AdMob ad load: $error');
    if (_loaded) return;

    _ad = null;
    unawaited(ad.dispose());
    if (mounted && widget._isBanner) {
      _retry = Timer(const Duration(minutes: 1), _retryBanner);
    }
  }

  void _retryBanner() {
    if (!mounted || !widget.ads.canShowAds) return;
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed ||
        ModalRoute.of(context)?.isCurrent == false) {
      _retry = Timer(const Duration(minutes: 1), _retryBanner);
      return;
    }
    unawaited(_load());
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (!_loaded || ad == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: SizedBox(
          width: widget._isBanner ? AdSize.banner.width.toDouble() : 400,
          height: widget._isBanner ? AdSize.banner.height.toDouble() : 360,
          child: AdWidget(ad: ad),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _retry?.cancel();
    final ad = _ad;
    _ad = null;
    if (ad != null) unawaited(ad.dispose());
    super.dispose();
  }
}
