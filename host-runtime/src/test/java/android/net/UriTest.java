package android.net;

import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertEquals;

class UriTest {
    @Test
    void buildsUponPreservesEscapedPathAndQuery() {
        Uri uri = Uri.parse("https://example.test/a%2Fb?x=hello%20world");

        assertEquals("https://example.test/a%2Fb?x=hello%20world",
                uri.buildUpon().build().toString());
    }

    @Test
    void appendsEncodedPathAndQueryParameters() {
        Uri uri = Uri.parse("https://example.test/api")
                .buildUpon()
                .appendPath("a b")
                .appendQueryParameter("q", "hello world")
                .build();

        assertEquals("https://example.test/api/a%20b?q=hello%20world", uri.toString());
    }

    @Test
    void decodesQueryParameterWithoutTreatingEscapedSeparatorsAsDelimiters() {
        Uri uri = Uri.parse("https://example.test/a%2Fb?q=one%26two+three&next=3");

        assertEquals("one&two+three", uri.getQueryParameter("q"));
        assertEquals("3", uri.getQueryParameter("next"));
        assertEquals("a/b", uri.getLastPathSegment());
    }
}
