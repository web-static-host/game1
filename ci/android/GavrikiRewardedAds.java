package ru.vertikal.ads;

import android.app.Activity;
import android.os.Handler;
import android.os.Looper;
import android.os.SystemClock;
import android.util.Log;

import androidx.annotation.NonNull;

import com.yandex.mobile.ads.common.AdError;
import com.yandex.mobile.ads.common.AdRequest;
import com.yandex.mobile.ads.common.AdRequestError;
import com.yandex.mobile.ads.common.ImpressionData;
import com.yandex.mobile.ads.common.YandexAds;
import com.yandex.mobile.ads.rewarded.Reward;
import com.yandex.mobile.ads.rewarded.RewardedAd;
import com.yandex.mobile.ads.rewarded.RewardedAdEventListener;
import com.yandex.mobile.ads.rewarded.RewardedAdLoadListener;
import com.yandex.mobile.ads.rewarded.RewardedAdLoader;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;

import java.util.Arrays;
import java.util.HashSet;
import java.util.Set;

public final class GavrikiRewardedAds extends GodotPlugin {
    private static final String TAG = "GavrikiRewardedAds";
    private static final String DEMO_UNIT = "demo-rewarded-yandex";
    private static final long RETRY_DELAY_MS = 30000;
    private static final long MAX_AD_AGE_MS = 50 * 60 * 1000;

    private final Handler uiHandler = new Handler(Looper.getMainLooper());
    private final Runnable retryLoad = this::loadAd;
    private String adUnitId;
    private RewardedAdLoader loader;
    private RewardedAd loadedAd;
    private RewardedAd showingAd;
    private long loadedAt;
    private boolean initializing;
    private boolean loading;
    private boolean destroyed;

    public GavrikiRewardedAds(Godot godot) {
        super(godot);
    }

    @Override
    @NonNull
    public String getPluginName() {
        return "GavrikiRewardedAds";
    }

    @Override
    @NonNull
    public Set<SignalInfo> getPluginSignals() {
        return new HashSet<>(Arrays.asList(
                new SignalInfo("availability", Boolean.class),
                new SignalInfo("reward_earned"),
                new SignalInfo("ad_closed", Boolean.class)));
    }

    @UsedByGodot
    public void prepare(String unitId) {
        if (unitId == null || (!DEMO_UNIT.equals(unitId) && !unitId.matches("R-M-[0-9]+-[0-9]+"))) {
            return;
        }
        uiHandler.post(() -> {
            Activity activity = getActivity();
            if (activity == null || destroyed) {
                return;
            }
            if (loader != null) {
                loadAd();
            } else if (!initializing) {
                adUnitId = unitId;
                initializing = true;
                YandexAds.setUserConsent(false);
                YandexAds.setLocationTracking(false);
                YandexAds.initialize(activity.getApplicationContext(), () -> uiHandler.post(() -> {
                    if (!destroyed) {
                        loader = new RewardedAdLoader(activity);
                        initializing = false;
                        Log.i(TAG, "Yandex Ads SDK initialized");
                        loadAd();
                    }
                }));
            }
        });
    }

    private boolean freshAd() {
        return loadedAd != null && SystemClock.elapsedRealtime() - loadedAt < MAX_AD_AGE_MS;
    }

    private void loadAd() {
        if (destroyed || loader == null || loading || showingAd != null) {
            return;
        }
        uiHandler.removeCallbacks(retryLoad);
        if (freshAd()) {
            emitSignal("availability", true);
            return;
        }
        loadedAd = null;
        loading = true;
        emitSignal("availability", false);
        loader.loadAd(new AdRequest.Builder(adUnitId).build(), new RewardedAdLoadListener() {
            @Override
            public void onAdLoaded(@NonNull RewardedAd ad) {
                if (destroyed) {
                    return;
                }
                loading = false;
                loadedAd = ad;
                loadedAt = SystemClock.elapsedRealtime();
                Log.i(TAG, "Yandex rewarded ad loaded");
                emitSignal("availability", true);
                uiHandler.postDelayed(retryLoad, MAX_AD_AGE_MS);
            }

            @Override
            public void onAdFailedToLoad(@NonNull AdRequestError error) {
                if (destroyed) {
                    return;
                }
                loading = false;
                Log.w(TAG, "Yandex rewarded ad load failed: " + error.getCode() + " " + error.getDescription());
                uiHandler.postDelayed(retryLoad, RETRY_DELAY_MS);
            }
        });
    }

    @UsedByGodot
    public void showReward() {
        uiHandler.post(() -> {
            Activity activity = getActivity();
            if (destroyed || showingAd != null) {
                return;
            }
            if (activity == null || !freshAd()) {
                emitSignal("ad_closed", true);
                loadAd();
                return;
            }
            RewardedAd ad = loadedAd;
            loadedAd = null;
            showingAd = ad;
            uiHandler.removeCallbacks(retryLoad);
            ad.setAdEventListener(new RewardedAdEventListener() {
                private boolean rewarded;

                @Override
                public void onAdShown() {
                    Log.i(TAG, "Yandex rewarded ad shown");
                }

                @Override
                public void onRewarded(@NonNull Reward reward) {
                    if (!destroyed && showingAd == ad && !rewarded) {
                        rewarded = true;
                        Log.i(TAG, "Yandex reward earned");
                        emitSignal("reward_earned");
                    }
                }

                @Override
                public void onAdDismissed() {
                    Log.i(TAG, "Yandex rewarded ad dismissed; rewarded=" + rewarded);
                    closeAd(ad, false);
                }

                @Override
                public void onAdFailedToShow(@NonNull AdError error) {
                    Log.w(TAG, "Yandex rewarded ad show failed: " + error);
                    closeAd(ad, true);
                }

                @Override
                public void onAdClicked() {}

                @Override
                public void onAdImpression(ImpressionData impressionData) {}
            });
            ad.show(activity);
        });
    }

    private void closeAd(RewardedAd ad, boolean failed) {
        if (destroyed || showingAd != ad) {
            return;
        }
        showingAd = null;
        ad.setAdEventListener(null);
        emitSignal("ad_closed", failed);
        loadAd();
    }

    @Override
    public void onMainDestroy() {
        destroyed = true;
        uiHandler.removeCallbacksAndMessages(null);
        if (loader != null) {
            loader.cancelLoading();
        }
        if (showingAd != null) {
            showingAd.setAdEventListener(null);
        }
        loadedAd = null;
        showingAd = null;
    }
}
