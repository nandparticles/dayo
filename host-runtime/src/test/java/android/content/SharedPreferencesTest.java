package android.content;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;

import java.nio.file.Path;
import java.util.Set;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

class SharedPreferencesTest {
    @TempDir
    Path dataDirectory;

    @Test
    void appliesTypedValuesRemovalAndClear() {
        SharedPreferences preferences = new Context(dataDirectory)
                .getSharedPreferences("test", Context.MODE_PRIVATE);

        preferences.edit()
                .putString("name", "source")
                .putInt("count", 2)
                .putStringSet("tags", Set.of("a", "b"))
                .apply();

        assertEquals("source", preferences.getString("name", null));
        assertEquals(2, preferences.getInt("count", 0));
        assertEquals(Set.of("a", "b"), preferences.getStringSet("tags", Set.of()));
        assertEquals("source", new Context(dataDirectory)
                .getSharedPreferences("test", Context.MODE_PRIVATE).getString("name", null));

        preferences.edit().remove("name").commit();
        assertFalse(preferences.contains("name"));

        preferences.edit().clear().apply();
        assertTrue(preferences.getAll().isEmpty());
    }
}
