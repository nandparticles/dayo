package android.webkit;

public interface WebViewHost {
    void addJavascriptInterface(Object object, String name);

    void removeJavascriptInterface(String name);

    void loadUrl(String url);

    void loadDataWithBaseURL(
            String baseUrl,
            String data,
            String mimeType,
            String encoding,
            String historyUrl);

    void evaluateJavascript(String script, ValueCallback<String> resultCallback);

    String getUserAgent();
}
