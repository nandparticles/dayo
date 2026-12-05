package android.webkit;

public final class ConsoleMessage {
    public enum MessageLevel {
        TIP,
        LOG,
        WARNING,
        ERROR,
        DEBUG
    }

    private final String message;
    private final String sourceId;
    private final int lineNumber;
    private final MessageLevel messageLevel;

    public ConsoleMessage(String message, String sourceId, int lineNumber, MessageLevel messageLevel) {
        this.message = message;
        this.sourceId = sourceId;
        this.lineNumber = lineNumber;
        this.messageLevel = messageLevel;
    }

    public String message() {
        return message;
    }

    public String sourceId() {
        return sourceId;
    }

    public int lineNumber() {
        return lineNumber;
    }

    public MessageLevel messageLevel() {
        return messageLevel;
    }
}
