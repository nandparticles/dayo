package org.dayo.runtime;

import java.nio.file.Path;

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
            System.out.printf("Loaded %s using %s%n",
                    extensionClass.getName(), extensionClass.getClassLoader());
            var constructor = extensionClass.getDeclaredConstructor();
            constructor.setAccessible(true);
            Object source = constructor.newInstance();
            var name = extensionClass.getMethod("getName").invoke(source);
            var lang = extensionClass.getMethod("getLang").invoke(source);
            var id = extensionClass.getMethod("getId").invoke(source);
            var baseUrl = extensionClass.getMethod("getBaseUrl").invoke(source);
            System.out.printf("Instantiated name=%s lang=%s id=%s baseUrl=%s%n",
                    name, lang, id, baseUrl);
            if (source instanceof eu.kanade.tachiyomi.source.Source sourceApi) {
                String popular = org.dayo.runtime.MangaRpc.fetchPopular(sourceApi, 1);
                com.google.gson.JsonObject payload =
                        com.google.gson.JsonParser.parseString(popular).getAsJsonObject();
                if (!payload.has("mangas") || !payload.get("mangas").isJsonArray()) {
                    throw new IllegalStateException("fetchPopular returned invalid JSON");
                }
                System.out.println(payload);

                eu.kanade.tachiyomi.source.model.MangasPage popularPage =
                        org.dayo.runtime.MangaSourceBridge.fetchPopular(sourceApi, 1);
                if (popularPage.getMangas().isEmpty()) {
                    throw new IllegalStateException("fetchPopular returned no manga");
                }
                eu.kanade.tachiyomi.source.model.SManga manga = popularPage.getMangas().get(0);
                if (sourceApi instanceof eu.kanade.tachiyomi.source.CatalogueSource catalogue) {
                    String details = org.dayo.runtime.MangaRpc.getEntryDetails(catalogue, manga);
                    String chapters = org.dayo.runtime.MangaRpc.getChapterList(catalogue, manga);
                    com.google.gson.JsonObject chapterPayload =
                            com.google.gson.JsonParser.parseString(chapters).getAsJsonObject();
                    System.out.println(com.google.gson.JsonParser.parseString(details));
                    System.out.println(chapterPayload);

                    var chapterArray = chapterPayload.getAsJsonArray("chapters");
                    if (!chapterArray.isEmpty()) {
                        var chapterUrl = chapterArray.get(0).getAsJsonObject().get("url").getAsString();
                        eu.kanade.tachiyomi.source.model.SChapter chapter =
                                org.dayo.runtime.MangaSourceBridge
                                        .getChapterList(catalogue, manga)
                                        .stream()
                                        .filter(item -> item.getUrl().equals(chapterUrl))
                                        .findFirst()
                                        .orElseThrow();
                        String pages = org.dayo.runtime.MangaRpc.getPageList(sourceApi, chapter);
                        var pagePayload =
                                com.google.gson.JsonParser.parseString(pages).getAsJsonObject();
                        if (!pagePayload.has("pages") || pagePayload.get("pages").getAsJsonArray().isEmpty()) {
                            throw new IllegalStateException("getPageList returned no pages");
                        }
                        System.out.println(pagePayload);
                    } else {
                        throw new IllegalStateException("getChapterList returned no chapters");
                    }
                }
            }
        }
    }
}
