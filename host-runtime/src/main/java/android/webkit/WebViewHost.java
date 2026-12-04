package android.webkit;

public interface WebViewHost {
    void loadUrl(String url);

    void evaluateJavascript(String script, ValueCallback<String> resultCallback);

    String getUserAgent();
}
