package android.util;

import org.junit.jupiter.api.Test;

import java.nio.charset.StandardCharsets;

import static org.junit.jupiter.api.Assertions.assertEquals;

class Base64Test {
    @Test
    void supportsUrlSafeAndUnpaddedEncoding() {
        byte[] source = "subject?value".getBytes(StandardCharsets.UTF_8);
        String encoded = Base64.encodeToString(source, Base64.URL_SAFE | Base64.NO_WRAP | Base64.NO_PADDING);

        assertEquals("subject?value", new String(Base64.decode(encoded, Base64.URL_SAFE), StandardCharsets.UTF_8));
    }
}
