package android.webkit;

public final class WebSettings {
    private boolean javaScriptEnabled;
    private String userAgentString;
    private boolean domStorageEnabled;
    private boolean blockNetworkImage;
    private boolean useWideViewPort;
    private boolean loadWithOverviewMode;
    private int mixedContentMode;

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

    public void setDomStorageEnabled(boolean enabled) {
        domStorageEnabled = enabled;
    }

    public boolean getDomStorageEnabled() {
        return domStorageEnabled;
    }

    public void setBlockNetworkImage(boolean block) {
        blockNetworkImage = block;
    }

    public boolean getBlockNetworkImage() {
        return blockNetworkImage;
    }

    public void setUseWideViewPort(boolean use) {
        useWideViewPort = use;
    }

    public boolean getUseWideViewPort() {
        return useWideViewPort;
    }

    public void setLoadWithOverviewMode(boolean load) {
        loadWithOverviewMode = load;
    }

    public boolean getLoadWithOverviewMode() {
        return loadWithOverviewMode;
    }

    public void setMixedContentMode(int mode) {
        mixedContentMode = mode;
    }

    public int getMixedContentMode() {
        return mixedContentMode;
    }
}
