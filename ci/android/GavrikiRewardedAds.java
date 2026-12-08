package ru.vertikal.ads;

import android.app.Activity;
import android.os.Handler;
import android.os.Looper;
import android.os.SystemClock;

import androidx.annotation.NonNull;

import com.google.android.gms.ads.AdError;
import com.google.android.gms.ads.AdRequest;
import com.google.android.gms.ads.FullScreenContentCallback;
import com.google.android.gms.ads.LoadAdError;
import com.google.android.gms.ads.MobileAds;
import com.google.android.gms.ads.RequestConfiguration;
import com.google.android.gms.ads.rewarded.RewardedAd;
import com.google.android.gms.ads.rewarded.RewardedAdLoadCallback;
import com.google.android.ump.ConsentInformation;
import com.google.android.ump.ConsentRequestParameters;
import com.google.android.ump.UserMessagingPlatform;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;

import java.util.Arrays;
import java.util.HashSet;
import java.util.Set;

public final class GavrikiRewardedAds extends GodotPlugin {
    private static final long RETRY_DELAY_MS = 30000;
    private static final long AD_MAX_AGE_MS = 55 * 60 * 1000;

    private final Handler uiHandler = new Handler(Looper.getMainLooper());
    private final Runnable retryLoad = this::loadAd;
    private ConsentInformation consent;
    private String unitId;
    private RewardedAd loadedAd;
    private long loadedAt;
    private int loadGeneration;
    private boolean loading;
    private boolean initialized;
    private boolean initializing;
    private boolean requestingConsent;
    private boolean updatedConsent;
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
                new SignalInfo("privacy_required", Boolean.class),
                new SignalInfo("privacy_opened"),
                new SignalInfo("privacy_closed"),
                new SignalInfo("reward_earned"),
                new SignalInfo("ad_closed", Boolean.class)));
    }

    @UsedByGodot
    public void prepare(String adUnitId) {
        uiHandler.post(() -> {
            Activity activity = getActivity();
            if (activity == null || destroyed) {
                return;
            }
            unitId = adUnitId;
            if (updatedConsent) {
                publishPrivacyStatus();
                initializeOrLoad();
                return;
            }
            if (requestingConsent) {
                return;
            }
            requestingConsent = true;
            consent = UserMessagingPlatform.getConsentInformation(activity);
            consent.requestConsentInfoUpdate(activity, new ConsentRequestParameters.Builder().build(), () -> {
                if (destroyed) {
                    return;
                }
                boolean formNeeded = consent.getConsentStatus() == ConsentInformation.ConsentStatus.REQUIRED;
                if (formNeeded) {
                    emitSignal("privacy_opened");
                }
                UserMessagingPlatform.loadAndShowConsentFormIfRequired(activity, error -> {
                    if (formNeeded && !destroyed) {
                        emitSignal("privacy_closed");
                    }
                    finishConsentRequest(error == null);
                });
            }, error -> finishConsentRequest(false));
        });
    }

    private void finishConsentRequest(boolean success) {
        if (destroyed) {
            return;
        }
        requestingConsent = false;
        updatedConsent = success;
        publishPrivacyStatus();
        initializeOrLoad();
    }

    private void publishPrivacyStatus() {
        emitSignal("privacy_required", consent.getPrivacyOptionsRequirementStatus()
                == ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED);
    }

    private void initializeOrLoad() {
        Activity activity = getActivity();
        if (activity == null || !consent.canRequestAds()) {
            return;
        }
        if (initialized) {
            loadAd();
        } else if (!initializing) {
            initializing = true;
            MobileAds.setRequestConfiguration(new RequestConfiguration.Builder()
                    .setMaxAdContentRating(RequestConfiguration.MAX_AD_CONTENT_RATING_G).build());
            MobileAds.initialize(activity, status -> uiHandler.post(() -> {
                if (!destroyed) {
                    initialized = true;
                    initializing = false;
                    loadAd();
                }
            }));
        }
    }

    private boolean adIsFresh() {
        return loadedAd != null && SystemClock.elapsedRealtime() - loadedAt < AD_MAX_AGE_MS;
    }

    private void loadAd() {
        Activity activity = getActivity();
        if (destroyed || activity == null || !initialized || loading || !consent.canRequestAds()) {
            return;
        }
        if (adIsFresh()) {
            emitSignal("availability", true);
            return;
        }
        loadedAd = null;
        loading = true;
        int generation = ++loadGeneration;
        uiHandler.removeCallbacks(retryLoad);
        RewardedAd.load(activity, unitId, new AdRequest.Builder().build(), new RewardedAdLoadCallback() {
            @Override
            public void onAdLoaded(@NonNull RewardedAd ad) {
                if (destroyed || generation != loadGeneration) {
                    return;
                }
                loading = false;
                loadedAd = ad;
                loadedAt = SystemClock.elapsedRealtime();
                emitSignal("availability", true);
            }

            @Override
            public void onAdFailedToLoad(@NonNull LoadAdError error) {
                if (destroyed || generation != loadGeneration) {
                    return;
                }
                loading = false;
                emitSignal("availability", false);
                uiHandler.postDelayed(retryLoad, RETRY_DELAY_MS);
            }
        });
    }

    @UsedByGodot
    public void showReward() {
        uiHandler.post(() -> {
            Activity activity = getActivity();
            if (destroyed) {
                return;
            }
            if (activity == null || !adIsFresh() || !consent.canRequestAds()) {
                closeAd(true);
                return;
            }
            RewardedAd ad = loadedAd;
            loadedAd = null;
            ad.setFullScreenContentCallback(new FullScreenContentCallback() {
                @Override
                public void onAdDismissedFullScreenContent() {
                    closeAd(false);
                }

                @Override
                public void onAdFailedToShowFullScreenContent(@NonNull AdError error) {
                    closeAd(true);
                }
            });
            ad.show(activity, item -> {
                if (!destroyed) {
                    emitSignal("reward_earned");
                }
            });
        });
    }

    private void closeAd(boolean failed) {
        if (!destroyed) {
            emitSignal("ad_closed", failed);
            loadAd();
        }
    }

    @UsedByGodot
    public void showPrivacy() {
        uiHandler.post(() -> {
            if (destroyed) {
                return;
            }
            Activity activity = getActivity();
            if (activity == null) {
                emitSignal("privacy_closed");
                return;
            }
            uiHandler.removeCallbacks(retryLoad);
            loadGeneration++;
            loading = false;
            loadedAd = null;
            emitSignal("availability", false);
            UserMessagingPlatform.showPrivacyOptionsForm(activity, error -> {
                if (!destroyed) {
                    emitSignal("privacy_closed");
                    publishPrivacyStatus();
                    initializeOrLoad();
                }
            });
        });
    }

    @Override
    public void onMainDestroy() {
        destroyed = true;
        uiHandler.removeCallbacksAndMessages(null);
        loadedAd = null;
    }
}
