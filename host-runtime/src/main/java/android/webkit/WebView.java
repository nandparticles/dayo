package android.webkit;

import android.content.Context;

import java.util.Objects;

public class WebView {
    private final WebSettings settings = new WebSettings();
    private WebViewHost host;
    private WebViewClient webViewClient;

    public WebView(Context context) {
        Objects.requireNonNull(context, "context");
    }

    public void setHost(WebViewHost host) {
        this.host = Objects.requireNonNull(host, "host");
    }

    public WebSettings getSettings() {
        return settings;
    }

    public void setWebViewClient(WebViewClient client) {
        webViewClient = client;
    }

    public WebViewClient getWebViewClient() {
        return webViewClient;
    }

    public void loadUrl(String url) {
        requireHost().loadUrl(url);
    }

    public void evaluateJavascript(String script, ValueCallback<String> resultCallback) {
        requireHost().evaluateJavascript(script, resultCallback);
    }

    public String getUrl() {
        return null;
    }

    public String getTitle() {
        return null;
    }

    public String getUserAgent() {
        String configured = settings.getUserAgentString();
        return configured != null ? configured : requireHost().getUserAgent();
    }

    public void stopLoading() {
    }

    public void destroy() {
        host = null;
    }

    private WebViewHost requireHost() {
        if (host == null) {
            throw new IllegalStateException("No native WebView host is attached");
        }
        return host;
    }
}
