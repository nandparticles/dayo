package eu.kanade.tachiyomi.network;

import okhttp3.Interceptor;
import okhttp3.Response;
import java.io.IOException;

public final class UncaughtExceptionInterceptor implements Interceptor {
    @Override
    public Response intercept(Chain chain) throws IOException {
        return chain.proceed(chain.request());
    }
}
