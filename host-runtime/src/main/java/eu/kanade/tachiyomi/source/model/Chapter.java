package eu.kanade.tachiyomi.source.model;

import kotlinx.serialization.json.JsonObject;
import java.util.Map;

public final class Chapter implements SChapter {
    private String url = "";
    private String name = "";
    private float chapterNumber;
    private String scanlator;
    private long dateUpload;
    private JsonObject memo = new JsonObject(Map.of());

    @Override public String getUrl() { return url; }
    @Override public void setUrl(String value) { url = value; }
    @Override public String getName() { return name; }
    @Override public void setName(String value) { name = value; }
    @Override public float getChapter_number() { return chapterNumber; }
    @Override public void setChapter_number(float value) { chapterNumber = value; }
    @Override public String getScanlator() { return scanlator; }
    @Override public void setScanlator(String value) { scanlator = value; }
    @Override public long getDate_upload() { return dateUpload; }
    @Override public void setDate_upload(long value) { dateUpload = value; }
    @Override public JsonObject getMemo() { return memo; }
    @Override public void setMemo(JsonObject value) { memo = value; }
}
