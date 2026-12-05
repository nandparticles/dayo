package eu.kanade.tachiyomi.source.online;

import android.content.Context;
import eu.kanade.tachiyomi.network.NetworkHelper;
import eu.kanade.tachiyomi.source.CatalogueSource;
import eu.kanade.tachiyomi.source.model.Page;
import eu.kanade.tachiyomi.source.model.SChapter;
import eu.kanade.tachiyomi.source.model.SManga;
import kotlin.Lazy;
import okhttp3.Headers;
import okhttp3.OkHttpClient;
import okhttp3.Request;

import java.util.Objects;

public abstract class HttpSource implements CatalogueSource {
    private final NetworkHelper network;
    private final int versionId;
    private final long id;
    private Lazy<Headers> headers$delegate;
    private final OkHttpClient client;

    public HttpSource() {
        network = new NetworkHelper(currentContext());
        versionId = 1;
        id = 0L;
        client = network.getClient();
    }

    public final NetworkHelper getNetwork() {
        return network;
    }

    public abstract String getBaseUrl();

    public String getHomeUrl() {
        return getBaseUrl();
    }

    public int getVersionId() {
        return versionId;
    }

    @Override
    public long getId() {
        return id == 0L ? superId() : id;
    }

    public final Headers getHeaders() {
        if (headers$delegate == null) {
            return headersBuilder().build();
        }
        return Objects.requireNonNull(headers$delegate.getValue());
    }

    public OkHttpClient getClient() {
        return client;
    }

    protected Headers.Builder headersBuilder() {
        return new Headers.Builder()
                .add("User-Agent", network.defaultUserAgentProvider());
    }

    public String toString() {
        return getName();
    }

    public Object getImageUrl(Page page, kotlin.coroutines.Continuation<? super String> continuation) {
        throw new UnsupportedOperationException("Use imageRequest for local runtime");
    }

    protected Request imageRequest(Page page) {
        return new Request.Builder()
                .url(Objects.requireNonNull(page.getImageUrl()))
                .headers(getHeaders())
                .build();
    }

    public final void setUrlWithoutDomain(SChapter chapter, String url) {
        throw new UnsupportedOperationException("setUrlWithoutDomain");
    }

    public final void setUrlWithoutDomain(SManga manga, String url) {
        throw new UnsupportedOperationException("setUrlWithoutDomain");
    }

    public abstract String getMangaUrl(SManga manga);

    public abstract String getChapterUrl(SChapter chapter);

    private long superId() {
        return 0L;
    }

    private static Context currentContext() {
        return new android.app.Application();
    }
}
