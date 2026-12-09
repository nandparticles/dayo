package android.webkit;

import android.content.Context;
import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertArrayEquals;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

class WebViewTest {
    @Test
    void routesLoadAndJavascriptCallsToAttachedHost() {
        WebView webView = new WebView(new Context());
        StringBuilder lastUrl = new StringBuilder();
        WebViewHost host = new WebViewHost() {
            @Override
            public void loadUrl(String url) {
                lastUrl.append(url);
            }

            @Override
            public void loadDataWithBaseURL(
                    String baseUrl,
                    String data,
                    String mimeType,
                    String encoding,
                    String historyUrl) {
            }

            @Override
            public void evaluateJavascript(String script, ValueCallback<String> callback) {
                callback.onReceiveValue("\"done\"");
            }

            @Override
            public String getUserAgent() {
                return "DayoTest/1";
            }
        };
        webView.setHost(host);

        webView.loadUrl("https://example.test");
        assertEquals("https://example.test", lastUrl.toString());
        assertEquals("DayoTest/1", webView.getUserAgent());
        webView.evaluateJavascript("1 + 1", result -> assertEquals("\"done\"", result));
    }

    @Test
    void routesLoadDataWithBaseUrlToAttachedHost() {
        WebView webView = new WebView(new Context());
        String[][] loadedData = new String[1][];
        webView.setHost(new WebViewHost() {
            @Override
            public void loadUrl(String url) {
            }

            @Override
            public void loadDataWithBaseURL(
                    String baseUrl,
                    String data,
                    String mimeType,
                    String encoding,
                    String historyUrl) {
                loadedData[0] = new String[] {baseUrl, data, mimeType, encoding, historyUrl};
            }

            @Override
            public void evaluateJavascript(String script, ValueCallback<String> resultCallback) {
            }

            @Override
            public String getUserAgent() {
                return "DayoTest/1";
            }
        });

        webView.loadDataWithBaseURL(
                "https://example.test/",
                "<html></html>",
                "text/html",
                "UTF-8",
                null);

        assertArrayEquals(
                new String[] {"https://example.test/", "<html></html>", "text/html", "UTF-8", null},
                loadedData[0]);
    }

    @Test
    void failsClearlyWhenNoHostIsAttached() {
        WebView webView = new WebView(new Context());

        assertThrows(IllegalStateException.class, () -> webView.loadUrl("https://example.test"));
        assertThrows(
                IllegalStateException.class,
                () -> webView.loadDataWithBaseURL(null, "<html></html>", "text/html", "UTF-8", null));
    }
}
