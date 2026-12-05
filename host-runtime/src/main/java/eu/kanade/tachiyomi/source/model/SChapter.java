package eu.kanade.tachiyomi.source.model;

import kotlinx.serialization.json.JsonObject;

public interface SChapter {
    Companion Companion = new Companion();

    String getUrl();
    void setUrl(String value);
    String getName();
    void setName(String value);
    float getChapter_number();
    void setChapter_number(float value);
    String getScanlator();
    void setScanlator(String value);
    long getDate_upload();
    void setDate_upload(long value);
    JsonObject getMemo();
    void setMemo(JsonObject value);

    final class Companion {
        public SChapter create() {
            return new Chapter();
        }
    }
}
