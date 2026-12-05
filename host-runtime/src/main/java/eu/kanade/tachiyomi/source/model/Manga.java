package eu.kanade.tachiyomi.source.model;

import kotlinx.serialization.json.JsonObject;
import java.util.Map;

public final class Manga implements SManga {
    private String url = "";
    private String title = "";
    private String thumbnailUrl;
    private String artist;
    private String author;
    private int status = UNKNOWN;
    private String description;
    private String genre;
    private UpdateStrategy updateStrategy = UpdateStrategy.ALWAYS_UPDATE;
    private JsonObject memo = new JsonObject(Map.of());
    private boolean initialized;

    @Override public String getUrl() { return url; }
    @Override public void setUrl(String value) { url = value; }
    @Override public String getTitle() { return title; }
    @Override public void setTitle(String value) { title = value; }
    @Override public String getThumbnail_url() { return thumbnailUrl; }
    @Override public void setThumbnail_url(String value) { thumbnailUrl = value; }
    @Override public String getArtist() { return artist; }
    @Override public void setArtist(String value) { artist = value; }
    @Override public String getAuthor() { return author; }
    @Override public void setAuthor(String value) { author = value; }
    @Override public int getStatus() { return status; }
    @Override public void setStatus(int value) { status = value; }
    @Override public String getDescription() { return description; }
    @Override public void setDescription(String value) { description = value; }
    @Override public String getGenre() { return genre; }
    @Override public void setGenre(String value) { genre = value; }
    @Override public UpdateStrategy getUpdate_strategy() { return updateStrategy; }
    @Override public void setUpdate_strategy(UpdateStrategy value) { updateStrategy = value; }
    @Override public JsonObject getMemo() { return memo; }
    @Override public void setMemo(JsonObject value) { memo = value; }
    @Override public boolean getInitialized() { return initialized; }
    @Override public void setInitialized(boolean value) { initialized = value; }
}
