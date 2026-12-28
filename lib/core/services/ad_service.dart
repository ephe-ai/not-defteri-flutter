import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdService extends ChangeNotifier {
  static const _interstitialInterval = Duration(minutes: 3);
  static const _interstitialLifetime = Duration(minutes: 45);
  static const _testPublisher = 'ca-app-pub-3940256099942544';

  final _clock = Stopwatch()..start();
  InterstitialAd? _interstitial;
  Duration? _interstitialLoadedAt;
  Duration? _lastInterstitialShownAt;
  bool _loadingInterstitial = false;
  bool _showingInterstitial = false;
  bool _disposed = false;
  bool _initialized = false;
  bool _canRequestAds = false;
  bool _privacyOptionsRequired = false;
  bool _showingPrivacyOptions = false;

  bool get _isIOS => defaultTargetPlatform == TargetPlatform.iOS;
  bool get _supported =>
      !kIsWeb &&
      (_isIOS ||
          (!kReleaseMode && defaultTargetPlatform == TargetPlatform.android));

  bool get canShowAds => _initialized && _canRequestAds;
  bool get privacyOptionsRequired => _privacyOptionsRequired;

  String get bannerId => kReleaseMode
      ? 'ca-app-pub-6752028352912386/7878155163'
      : '$_testPublisher/${_isIOS ? '2934735716' : '6300978111'}';

  String get nativeId => kReleaseMode
      ? 'ca-app-pub-6752028352912386/7195628884'
      : '$_testPublisher/${_isIOS ? '3986624511' : '2247696110'}';

  String get _interstitialId => kReleaseMode
      ? 'ca-app-pub-6752028352912386/6565073495'
      : '$_testPublisher/${_isIOS ? '4411468910' : '1033173712'}';

  static const request = AdRequest(nonPersonalizedAds: true);

  Future<void> start() async {
    if (!_supported || _disposed) return;

    try {
      if (kReleaseMode) {
        final consentUpdated = Completer<bool>();
        ConsentInformation.instance.requestConsentInfoUpdate(
          ConsentRequestParameters(),
          () => consentUpdated.complete(true),
          (_) => consentUpdated.complete(false),
        );
        if (await consentUpdated.future && !_disposed) {
          await ConsentForm.loadAndShowConsentFormIfRequired((_) {});
        }
        await _refreshConsent();
      } else {
        _canRequestAds = true;
      }

      if (_disposed || !_canRequestAds) return;
      await _initializeAds();
    } catch (error) {
      if (kDebugMode) debugPrint('AdMob initialization: $error');
    }
  }

  Future<void> _initializeAds() async {
    if (!_initialized) {
      await MobileAds.instance.updateRequestConfiguration(
        RequestConfiguration(maxAdContentRating: MaxAdContentRating.g),
      );
      if (_disposed) return;
      await MobileAds.instance.initialize();
      if (_disposed) return;
      _initialized = true;
      notifyListeners();
    }
    await prepareFolderMoveAd();
  }

  Future<void> _refreshConsent() async {
    final consent = ConsentInformation.instance;
    final canRequestAds = await consent.canRequestAds();
    final options = await consent.getPrivacyOptionsRequirementStatus();
    if (_disposed) return;

    _canRequestAds = canRequestAds;
    _privacyOptionsRequired =
        options == PrivacyOptionsRequirementStatus.required;
    if (!_canRequestAds) _discardInterstitial();
    notifyListeners();
  }

  Future<void> showPrivacyOptions() async {
    if (!_privacyOptionsRequired || _showingPrivacyOptions) return;
    _showingPrivacyOptions = true;
    _canRequestAds = false;
    _discardInterstitial();
    notifyListeners();
    try {
      await ConsentForm.showPrivacyOptionsForm((_) {});
    } catch (error) {
      if (kDebugMode) debugPrint('AdMob privacy options: $error');
    } finally {
      try {
        await _refreshConsent();
        if (!_disposed && _canRequestAds) await _initializeAds();
      } catch (error) {
        if (kDebugMode) debugPrint('AdMob consent: $error');
      }

      _showingPrivacyOptions = false;
    }
  }

  Future<void> prepareFolderMoveAd() async {
    if (_disposed ||
        !canShowAds ||
        _loadingInterstitial ||
        _showingInterstitial) {
      return;
    }
    if (_interstitial != null) {
      if (_clock.elapsed - _interstitialLoadedAt! < _interstitialLifetime) {
        return;
      }
      _discardInterstitial();
    }

    _loadingInterstitial = true;
    try {
      await InterstitialAd.load(
        adUnitId: _interstitialId,
        request: request,
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            _loadingInterstitial = false;
            if (_disposed || !canShowAds) {
              unawaited(ad.dispose());
              return;
            }
            _interstitial = ad;
            _interstitialLoadedAt = _clock.elapsed;
          },
          onAdFailedToLoad: (_) => _loadingInterstitial = false,
        ),
      );
    } catch (error) {
      _loadingInterstitial = false;
      if (kDebugMode) debugPrint('AdMob interstitial load: $error');
    }
  }

  Future<void> showFolderMoveAd() async {
    final lastShownAt = _lastInterstitialShownAt;
    if (_disposed ||
        !canShowAds ||
        _showingInterstitial ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed ||
        (kReleaseMode &&
            lastShownAt != null &&
            _clock.elapsed - lastShownAt < _interstitialInterval)) {
      return;
    }

    final ad = _interstitial;
    final loadedAt = _interstitialLoadedAt;
    if (ad == null || _clock.elapsed - loadedAt! >= _interstitialLifetime) {
      unawaited(prepareFolderMoveAd());
      return;
    }
    _interstitial = null;
    _interstitialLoadedAt = null;
    _showingInterstitial = true;

    void finish(InterstitialAd ad) {
      if (!_showingInterstitial) return;
      _showingInterstitial = false;
      unawaited(ad.dispose());
      unawaited(prepareFolderMoveAd());
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (ad) {
        _lastInterstitialShownAt = _clock.elapsed;
        if (kDebugMode) {
          debugPrint('AdMob test interstitial shown: ${ad.adUnitId}');
        }
      },
      onAdDismissedFullScreenContent: finish,
      onAdFailedToShowFullScreenContent: (ad, _) => finish(ad),
    );
    try {
      await ad.show();
    } catch (_) {
      finish(ad);
    }
  }

  void _discardInterstitial() {
    final ad = _interstitial;
    _interstitial = null;
    _interstitialLoadedAt = null;
    if (ad != null) unawaited(ad.dispose());
  }

  @override
  void dispose() {
    _disposed = true;
    _discardInterstitial();
    super.dispose();
  }
}
