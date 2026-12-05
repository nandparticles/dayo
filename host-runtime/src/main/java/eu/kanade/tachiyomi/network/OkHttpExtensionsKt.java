package eu.kanade.tachiyomi.network;

import kotlin.coroutines.Continuation;
import okhttp3.Call;
import okhttp3.Callback;
import okhttp3.Response;

import java.io.IOException;

public final class OkHttpExtensionsKt {
    private OkHttpExtensionsKt() {
    }

    public static Object await(Call call, Continuation<? super Response> continuation) {
        try {
            return call.execute();
        } catch (IOException exception) {
            throw new IllegalStateException("OkHttp call failed", exception);
        }
    }

    public static Object awaitSuccess(Call call, Continuation<? super Response> continuation) {
        try {
            Response response = call.execute();
            if (!response.isSuccessful()) {
                response.close();
                throw new IllegalStateException("HTTP " + response.code());
            }
            return response;
        } catch (IOException exception) {
            throw new IllegalStateException("OkHttp call failed", exception);
        }
    }
}
