package android.webkit;

import android.net.Uri;

import java.util.Collections;
import java.util.Map;

public interface WebResourceRequest {
    Uri getUrl();

    boolean isForMainFrame();

    boolean isRedirect();

    Map<String, String> getRequestHeaders();

    default String getMethod() {
        return "GET";
    }
}
