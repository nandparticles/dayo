package android.webkit;

public final class WebSettings {
    private boolean javaScriptEnabled;
    private String userAgentString;

    public void setJavaScriptEnabled(boolean enabled) {
        javaScriptEnabled = enabled;
    }

    public boolean getJavaScriptEnabled() {
        return javaScriptEnabled;
    }

    public void setUserAgentString(String userAgent) {
        userAgentString = userAgent;
    }

    public String getUserAgentString() {
        return userAgentString;
    }
}
