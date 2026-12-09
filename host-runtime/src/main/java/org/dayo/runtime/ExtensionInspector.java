package org.dayo.runtime;

import com.google.gson.Gson;
import com.google.gson.JsonObject;
import com.google.gson.JsonParser;
import eu.kanade.tachiyomi.source.CatalogueSource;
import eu.kanade.tachiyomi.source.model.MangasPage;
import eu.kanade.tachiyomi.source.model.SChapter;
import eu.kanade.tachiyomi.source.model.SManga;

import java.nio.file.Path;
import java.util.List;

public final class ExtensionInspector {
    private ExtensionInspector() {
    }

    public static void main(String[] args) throws Exception {
        if (args.length != 2) {
            throw new IllegalArgumentException(
                    "Usage: host-runtime <extension.jar> <fully-qualified-class-name>");
        }

        try (ExtensionClassLoader classLoader = new ExtensionClassLoader(
                Path.of(args[0]), ExtensionInspector.class.getClassLoader())) {
            Class<?> extensionClass = Class.forName(args[1], false, classLoader);
            System.err.printf("Loaded %s using %s%n",
                    extensionClass.getName(), extensionClass.getClassLoader());
            var constructor = extensionClass.getDeclaredConstructor();
            constructor.setAccessible(true);
            Object source = constructor.newInstance();
            JsonObject metadata = new JsonObject();
            metadata.addProperty("name", (String) extensionClass.getMethod("getName").invoke(source));
            metadata.addProperty("lang", (String) extensionClass.getMethod("getLang").invoke(source));
            metadata.addProperty(
                    "id",
                    ((Number) extensionClass.getMethod("getId").invoke(source)).longValue());
            metadata.addProperty("baseUrl", (String) extensionClass.getMethod("getBaseUrl").invoke(source));

            if (!(source instanceof CatalogueSource catalogue)) {
                throw new IllegalStateException("Loaded extension is not a CatalogueSource");
            }

            JsonObject result = new JsonObject();
            result.add("source", metadata);

            MangasPage popular = MangaSourceBridge.fetchPopular(catalogue, 1);
            result.add("fetchPopular", JsonParser.parseString(MangaRpc.serializePopular(popular)));
            SManga manga = popular.getMangas().stream().findFirst()
                    .orElseThrow(() -> new IllegalStateException("fetchPopular returned no manga"));

            SManga details = MangaSourceBridge.getEntryDetails(catalogue, manga);
            result.add("getEntryDetails", JsonParser.parseString(MangaRpc.serializeManga(details)));

            List<SChapter> chapters = MangaSourceBridge.getChapterList(catalogue, manga);
            result.add("getChapterList", JsonParser.parseString(MangaRpc.serializeChapters(chapters)));
            SChapter chapter = chapters.stream().findFirst()
                    .orElseThrow(() -> new IllegalStateException("getChapterList returned no chapters"));

            result.add(
                    "getPageList",
                    JsonParser.parseString(
                            MangaRpc.serializePages(MangaSourceBridge.getPageList(catalogue, chapter))));

            MangaRpcSchema.validateSmokeResult(result);
            System.out.println(new Gson().toJson(result));
        }
    }
}
