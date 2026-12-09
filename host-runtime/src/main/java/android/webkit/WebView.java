package android.webkit;

import android.content.Context;

import java.util.Objects;

public class WebView {
    private final WebSettings settings = new WebSettings();
    private WebViewHost host;
    private WebViewClient webViewClient;
    private WebChromeClient webChromeClient;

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

    public void setWebChromeClient(WebChromeClient client) {
        webChromeClient = client;
    }

    public WebChromeClient getWebChromeClient() {
        return webChromeClient;
    }

    public static ClassLoader getWebViewClassLoader() {
        return WebView.class.getClassLoader();
    }

    public void addJavascriptInterface(Object object, String name) {
        requireHost().addJavascriptInterface(object, name);
    }

    public void removeJavascriptInterface(String name) {
        requireHost().removeJavascriptInterface(name);
    }

    public void loadUrl(String url) {
        requireHost().loadUrl(url);
    }

    public void loadDataWithBaseURL(
            String baseUrl,
            String data,
            String mimeType,
            String encoding,
            String historyUrl) {
        requireHost().loadDataWithBaseURL(baseUrl, data, mimeType, encoding, historyUrl);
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
