package eu.kanade.tachiyomi.network;

import okhttp3.Interceptor;
import okhttp3.Request;
import okhttp3.Response;
import java.io.IOException;

public final class UserAgentInterceptor implements Interceptor {
    private static final String USER_AGENT =
            "Mozilla/5.0 (Linux; Android 10; K) "
            + "AppleWebKit/537.36 (KHTML, like Gecko) "
            + "Chrome/149.0.0.0 Mobile Safari/537.36";

    @Override
    public Response intercept(Chain chain) throws IOException {
        Request request = chain.request();
        if (request.header("User-Agent") != null) {
            return chain.proceed(request);
        }
        return chain.proceed(request.newBuilder().header("User-Agent", USER_AGENT).build());
    }
}
