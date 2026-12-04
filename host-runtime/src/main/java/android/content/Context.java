package android.content;

import java.io.File;
import java.nio.charset.StandardCharsets;
import java.nio.file.Path;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.ConcurrentMap;
import java.util.Base64;

public class Context {
    public static final int MODE_PRIVATE = 0;

    private final Path dataDirectory;
    private final ConcurrentMap<String, SharedPreferences> preferences = new ConcurrentHashMap<>();

    public Context() {
        this(Path.of(System.getProperty("java.io.tmpdir"), "dayo"));
    }

    public Context(Path dataDirectory) {
        this.dataDirectory = dataDirectory.toAbsolutePath().normalize();
    }

    public Context getApplicationContext() {
        return this;
    }

    public File getFilesDir() {
        return directory("files");
    }

    public File getCacheDir() {
        return directory("cache");
    }

    public String getPackageName() {
        return "org.dayo.extension";
    }

    public SharedPreferences getSharedPreferences(String name, int mode) {
        if (mode != MODE_PRIVATE) {
            throw new IllegalArgumentException("Only MODE_PRIVATE is supported");
        }
        String fileName = Base64.getUrlEncoder().withoutPadding()
                .encodeToString(name.getBytes(StandardCharsets.UTF_8));
        Path preferencesDirectory = dataDirectory.resolve("shared_prefs");
        File directory = preferencesDirectory.toFile();
        if (!directory.isDirectory() && !directory.mkdirs()) {
            throw new IllegalStateException("Could not create runtime directory: " + directory);
        }
        return preferences.computeIfAbsent(name,
                ignored -> new FileSharedPreferences(preferencesDirectory.resolve(fileName + ".properties")));
    }

    private File directory(String name) {
        File directory = dataDirectory.resolve(name).toFile();
        if (!directory.isDirectory() && !directory.mkdirs()) {
            throw new IllegalStateException("Could not create runtime directory: " + directory);
        }
        return directory;
    }
}
