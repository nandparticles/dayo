package android.content;

import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;
import java.util.Base64;
import java.util.Collections;
import java.util.HashMap;
import java.util.HashSet;
import java.util.Map;
import java.util.Properties;
import java.util.Set;

final class FileSharedPreferences implements SharedPreferences {
    private final Map<String, Object> values = new HashMap<>();
    private final Path file;

    FileSharedPreferences(Path file) {
        this.file = file;
        load();
    }

    @Override
    public synchronized Map<String, ?> getAll() {
        return Collections.unmodifiableMap(new HashMap<>(values));
    }

    @Override
    public synchronized String getString(String key, String defaultValue) {
        Object value = values.get(key);
        return value instanceof String ? (String) value : defaultValue;
    }

    @Override
    @SuppressWarnings("unchecked")
    public synchronized Set<String> getStringSet(String key, Set<String> defaultValue) {
        Object value = values.get(key);
        return value instanceof Set<?> ? new HashSet<>((Set<String>) value) : defaultValue;
    }

    @Override
    public synchronized int getInt(String key, int defaultValue) {
        Object value = values.get(key);
        return value instanceof Integer ? (Integer) value : defaultValue;
    }

    @Override
    public synchronized long getLong(String key, long defaultValue) {
        Object value = values.get(key);
        return value instanceof Long ? (Long) value : defaultValue;
    }

    @Override
    public synchronized float getFloat(String key, float defaultValue) {
        Object value = values.get(key);
        return value instanceof Float ? (Float) value : defaultValue;
    }

    @Override
    public synchronized boolean getBoolean(String key, boolean defaultValue) {
        Object value = values.get(key);
        return value instanceof Boolean ? (Boolean) value : defaultValue;
    }

    @Override
    public synchronized boolean contains(String key) {
        return values.containsKey(key);
    }

    @Override
    public Editor edit() {
        return new PreferenceEditor();
    }

    private final class PreferenceEditor implements Editor {
        private final Map<String, Object> updates = new HashMap<>();
        private final Set<String> removals = new HashSet<>();
        private boolean clear;

        @Override
        public Editor putString(String key, String value) {
            return put(key, value);
        }

        @Override
        public Editor putStringSet(String key, Set<String> value) {
            return put(key, value == null ? null : new HashSet<>(value));
        }

        @Override
        public Editor putInt(String key, int value) {
            return put(key, value);
        }

        @Override
        public Editor putLong(String key, long value) {
            return put(key, value);
        }

        @Override
        public Editor putFloat(String key, float value) {
            return put(key, value);
        }

        @Override
        public Editor putBoolean(String key, boolean value) {
            return put(key, value);
        }

        @Override
        public Editor remove(String key) {
            updates.remove(key);
            removals.add(key);
            return this;
        }

        @Override
        public Editor clear() {
            clear = true;
            return this;
        }

        @Override
        public boolean commit() {
            synchronized (FileSharedPreferences.this) {
                if (clear) {
                    values.clear();
                }
                removals.forEach(values::remove);
                updates.forEach((key, value) -> {
                    if (value == null) {
                        values.remove(key);
                    } else {
                        values.put(key, value);
                    }
                });
                save();
            }
            return true;
        }

        @Override
        public void apply() {
            commit();
        }

        private Editor put(String key, Object value) {
            if (key == null) {
                throw new NullPointerException("key");
            }
            removals.remove(key);
            updates.put(key, value);
            return this;
        }
    }

    private void load() {
        if (!Files.exists(file)) {
            return;
        }
        Properties properties = new Properties();
        try (InputStream input = Files.newInputStream(file)) {
            properties.load(input);
            for (String encodedKey : properties.stringPropertyNames()) {
                String key = new String(Base64.getUrlDecoder().decode(encodedKey), StandardCharsets.UTF_8);
                values.put(key, decodeValue(properties.getProperty(encodedKey)));
            }
        } catch (IOException | IllegalArgumentException exception) {
            throw new IllegalStateException("Could not load preferences from " + file, exception);
        }
    }

    private void save() {
        Properties properties = new Properties();
        values.forEach((key, value) -> properties.setProperty(
                Base64.getUrlEncoder().withoutPadding().encodeToString(key.getBytes(StandardCharsets.UTF_8)),
                encodeValue(value)));
        Path temporaryFile = file.resolveSibling(file.getFileName() + ".tmp");
        try (OutputStream output = Files.newOutputStream(temporaryFile)) {
            properties.store(output, null);
            try {
                Files.move(temporaryFile, file, StandardCopyOption.ATOMIC_MOVE,
                        StandardCopyOption.REPLACE_EXISTING);
            } catch (IOException atomicMoveFailure) {
                Files.move(temporaryFile, file, StandardCopyOption.REPLACE_EXISTING);
            }
        } catch (IOException exception) {
            throw new IllegalStateException("Could not save preferences to " + file, exception);
        }
    }

    private static String encodeValue(Object value) {
        if (value instanceof String string) {
            return "s:" + encode(string);
        }
        if (value instanceof Integer integer) {
            return "i:" + integer;
        }
        if (value instanceof Long number) {
            return "l:" + number;
        }
        if (value instanceof Float number) {
            return "f:" + number;
        }
        if (value instanceof Boolean bool) {
            return "b:" + bool;
        }
        if (value instanceof Set<?> set) {
            return "S:" + String.join(",", set.stream().map(item -> encode((String) item)).toList());
        }
        throw new IllegalArgumentException("Unsupported preference value type: " + value.getClass());
    }

    private static Object decodeValue(String value) {
        String data = value.substring(2);
        return switch (value.substring(0, 2)) {
            case "s:" -> decode(data);
            case "i:" -> Integer.parseInt(data);
            case "l:" -> Long.parseLong(data);
            case "f:" -> Float.parseFloat(data);
            case "b:" -> Boolean.parseBoolean(data);
            case "S:" -> {
                Set<String> result = new HashSet<>();
                if (!data.isEmpty()) {
                    for (String item : data.split(",")) {
                        result.add(decode(item));
                    }
                }
                yield result;
            }
            default -> throw new IllegalArgumentException("Unknown preference value type: " + value);
        };
    }

    private static String encode(String value) {
        return Base64.getUrlEncoder().withoutPadding()
                .encodeToString(value.getBytes(StandardCharsets.UTF_8));
    }

    private static String decode(String value) {
        return new String(Base64.getUrlDecoder().decode(value), StandardCharsets.UTF_8);
    }
}
