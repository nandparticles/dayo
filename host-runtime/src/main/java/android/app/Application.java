package android.app;

import android.content.Context;

import java.nio.file.Path;

public class Application extends Context {
    public Application() {
        super();
    }

    public Application(Path dataDirectory) {
        super(dataDirectory);
    }

    public void onCreate() {
    }
}
