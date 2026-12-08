package android.os;

import java.util.concurrent.Executors;
import java.util.concurrent.ScheduledExecutorService;
import java.util.concurrent.TimeUnit;

public class Handler {
    private final ScheduledExecutorService executor = Executors.newSingleThreadScheduledExecutor();

    public Handler(Looper looper) {
    }

    public boolean post(Runnable runnable) {
        executor.execute(runnable);
        return true;
    }

    public boolean postDelayed(Runnable runnable, long delayMillis) {
        executor.schedule(runnable, delayMillis, TimeUnit.MILLISECONDS);
        return true;
    }
}
