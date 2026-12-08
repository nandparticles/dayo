package android.text;

import org.jsoup.Jsoup;

public final class Html {
    public static final int FROM_HTML_MODE_LEGACY = 0;
    public static final int FROM_HTML_MODE_COMPACT = 1;
    public static final int FROM_HTML_OPTION_USE_CSS_COLORS = 256;

    private Html() {
    }

    public static Spanned fromHtml(String source) {
        return fromHtml(source, FROM_HTML_MODE_LEGACY);
    }

    public static Spanned fromHtml(String source, int flags) {
        return new SimpleSpannedString(Jsoup.parse(source).text());
    }

    public static String toHtml(Spanned text) {
        return org.jsoup.nodes.Entities.escape(text.toString());
    }
}
