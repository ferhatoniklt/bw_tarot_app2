import 'package:google_mobile_ads/google_mobile_ads.dart';
class AdHelper {
  // Banner test reklam ID'si
  static String get bannerAdUnitId => 'ca-app-pub-4870041250013322/3252156700';

  // Ödüllü test reklam ID'si
  static String get rewardedAdUnitId => 'ca-app-pub-4870041250013322/3252156700';

  static BannerAd loadBannerAd(Function(BannerAd) onAdLoaded) {
    final ad = BannerAd(
      adUnitId: bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) => onAdLoaded(ad as BannerAd),
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
        },
      ),
    );
    ad.load();
    return ad;
  }

  static void loadRewardedAd(
    Function(RewardedAd) onAdLoaded, {
    Function()? onAdFailed,
  }) {
    RewardedAd.load(
      adUnitId: rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: onAdLoaded,
        onAdFailedToLoad: (LoadAdError error) {
          if (onAdFailed != null) onAdFailed();
        },
      ),
    );
  }
}
