package eu.kanade.tachiyomi.network;

import android.content.Context;
import okhttp3.OkHttpClient;
import okhttp3.Interceptor;
import okhttp3.Request;
import okhttp3.Response;

import java.net.CookieManager;
import java.net.CookiePolicy;
import java.util.concurrent.TimeUnit;

public final class NetworkHelper {
    private final OkHttpClient client;

    public NetworkHelper(Context context) {
        CookieManager cookieManager = new CookieManager(null, CookiePolicy.ACCEPT_ALL);
        java.net.CookieHandler.setDefault(cookieManager);
        client = new OkHttpClient.Builder()
                .cookieJar(new okhttp3.JavaNetCookieJar(cookieManager))
                .connectTimeout(30, TimeUnit.SECONDS)
                .readTimeout(30, TimeUnit.SECONDS)
                .callTimeout(2, TimeUnit.MINUTES)
                .addInterceptor(new UncaughtExceptionInterceptor())
                .addInterceptor(new UserAgentInterceptor())
                .addInterceptor(new CloudflareInterceptor())
                .build();
    }

    public OkHttpClient getClient() {
        return client;
    }

    public String defaultUserAgentProvider() {
        return "Mozilla/5.0 (Linux; Android 10; K) "
                + "AppleWebKit/537.36 (KHTML, like Gecko) "
                + "Chrome/149.0.0.0 Mobile Safari/537.36";
    }
}
