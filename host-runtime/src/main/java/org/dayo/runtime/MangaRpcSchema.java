package org.dayo.runtime;

import com.google.gson.JsonArray;
import com.google.gson.JsonElement;
import com.google.gson.JsonObject;

import java.math.BigDecimal;
import java.util.Set;

public final class MangaRpcSchema {
    private static final Set<String> RESPONSE_FIELDS = Set.of(
            "source",
            "fetchPopular",
            "getEntryDetails",
            "getChapterList",
            "getPageList");
    private static final Set<String> SOURCE_FIELDS = Set.of("name", "lang", "id", "baseUrl");
    private static final Set<String> MANGA_FIELDS = Set.of(
            "url", "title", "thumbnailUrl", "artist", "author", "status", "description", "genre");
    private static final Set<String> REQUIRED_MANGA_FIELDS = Set.of("url", "title", "status");
    private static final Set<String> CHAPTER_FIELDS =
            Set.of("url", "name", "chapterNumber", "scanlator", "dateUpload");
    private static final Set<String> REQUIRED_CHAPTER_FIELDS =
            Set.of("url", "name", "chapterNumber", "dateUpload");
    private static final Set<String> PAGE_FIELDS = Set.of("index", "url", "imageUrl");
    private static final Set<String> REQUIRED_PAGE_FIELDS = Set.of("index", "url");

    private MangaRpcSchema() {
    }

    public static void validateSmokeResult(JsonObject result) {
        requireFields(result, RESPONSE_FIELDS, "$");

        JsonObject source = requireObject(result.get("source"), "$.source");
        requireFields(source, SOURCE_FIELDS, "$.source");
        requireString(source.get("name"), "$.source.name", false);
        requireString(source.get("lang"), "$.source.lang", false);
        requireInteger(source.get("id"), "$.source.id", true);
        requireString(source.get("baseUrl"), "$.source.baseUrl", false);

        JsonObject popular = requireObject(result.get("fetchPopular"), "$.fetchPopular");
        requireFields(popular, Set.of("mangas", "hasNextPage"), "$.fetchPopular");
        requireBoolean(popular.get("hasNextPage"), "$.fetchPopular.hasNextPage");
        for (JsonElement manga : requireNonEmptyArray(popular.get("mangas"), "$.fetchPopular.mangas")) {
            validateManga(requireObject(manga, "$.fetchPopular.mangas[]"), "$.fetchPopular.mangas[]");
        }

        validateManga(
                requireObject(result.get("getEntryDetails"), "$.getEntryDetails"),
                "$.getEntryDetails");

        JsonObject chapters = requireObject(result.get("getChapterList"), "$.getChapterList");
        requireFields(chapters, Set.of("chapters"), "$.getChapterList");
        for (JsonElement chapter : requireNonEmptyArray(chapters.get("chapters"), "$.getChapterList.chapters")) {
            validateChapter(requireObject(chapter, "$.getChapterList.chapters[]"), "$.getChapterList.chapters[]");
        }

        JsonObject pages = requireObject(result.get("getPageList"), "$.getPageList");
        requireFields(pages, Set.of("pages"), "$.getPageList");
        for (JsonElement page : requireNonEmptyArray(pages.get("pages"), "$.getPageList.pages")) {
            validatePage(requireObject(page, "$.getPageList.pages[]"), "$.getPageList.pages[]");
        }
    }

    private static void validateManga(JsonObject manga, String path) {
        requireRequiredAndAllowedFields(manga, REQUIRED_MANGA_FIELDS, MANGA_FIELDS, path);
        requireString(manga.get("url"), path + ".url", false);
        requireString(manga.get("title"), path + ".title", false);
        requireString(manga.get("thumbnailUrl"), path + ".thumbnailUrl", true);
        requireString(manga.get("artist"), path + ".artist", true);
        requireString(manga.get("author"), path + ".author", true);
        requireInteger(manga.get("status"), path + ".status", false);
        requireString(manga.get("description"), path + ".description", true);
        requireString(manga.get("genre"), path + ".genre", true);
    }

    private static void validateChapter(JsonObject chapter, String path) {
        requireRequiredAndAllowedFields(chapter, REQUIRED_CHAPTER_FIELDS, CHAPTER_FIELDS, path);
        requireString(chapter.get("url"), path + ".url", false);
        requireString(chapter.get("name"), path + ".name", false);
        requireNumber(chapter.get("chapterNumber"), path + ".chapterNumber");
        requireString(chapter.get("scanlator"), path + ".scanlator", true);
        requireInteger(chapter.get("dateUpload"), path + ".dateUpload", true);
    }

    private static void validatePage(JsonObject page, String path) {
        requireRequiredAndAllowedFields(page, REQUIRED_PAGE_FIELDS, PAGE_FIELDS, path);
        requireInteger(page.get("index"), path + ".index", false);
        requireString(page.get("url"), path + ".url", false);
        requireString(page.get("imageUrl"), path + ".imageUrl", true);
    }

    private static JsonObject requireObject(JsonElement value, String path) {
        if (value == null || !value.isJsonObject()) {
            throw invalid(path, "expected object");
        }
        return value.getAsJsonObject();
    }

    private static JsonArray requireNonEmptyArray(JsonElement value, String path) {
        if (value == null || !value.isJsonArray() || value.getAsJsonArray().isEmpty()) {
            throw invalid(path, "expected non-empty array");
        }
        return value.getAsJsonArray();
    }

    private static void requireFields(JsonObject value, Set<String> expected, String path) {
        if (!value.keySet().equals(expected)) {
            throw invalid(path, "expected exactly " + expected + ", got " + value.keySet());
        }
    }

    private static void requireRequiredAndAllowedFields(
            JsonObject value,
            Set<String> required,
            Set<String> allowed,
            String path) {
        if (!value.keySet().containsAll(required) || !allowed.containsAll(value.keySet())) {
            throw invalid(path, "expected required fields " + required + " and only allowed fields " + allowed
                    + ", got " + value.keySet());
        }
    }

    private static void requireString(JsonElement value, String path, boolean nullable) {
        if (nullable && (value == null || value.isJsonNull())) {
            return;
        }
        if (value == null || !value.isJsonPrimitive() || !value.getAsJsonPrimitive().isString()) {
            throw invalid(path, nullable ? "expected string or null" : "expected string");
        }
    }

    private static void requireBoolean(JsonElement value, String path) {
        if (value == null || !value.isJsonPrimitive() || !value.getAsJsonPrimitive().isBoolean()) {
            throw invalid(path, "expected boolean");
        }
    }

    private static void requireNumber(JsonElement value, String path) {
        if (value == null || !value.isJsonPrimitive() || !value.getAsJsonPrimitive().isNumber()) {
            throw invalid(path, "expected number");
        }
        try {
            value.getAsJsonPrimitive().getAsBigDecimal();
        } catch (NumberFormatException exception) {
            throw invalid(path, "expected finite JSON number");
        }
    }

    private static void requireInteger(JsonElement value, String path, boolean longRange) {
        if (value == null || !value.isJsonPrimitive() || !value.getAsJsonPrimitive().isNumber()) {
            throw invalid(path, "expected integer");
        }
        try {
            BigDecimal number = value.getAsJsonPrimitive().getAsBigDecimal();
            if (longRange) {
                number.longValueExact();
            } else {
                number.intValueExact();
            }
        } catch (ArithmeticException | NumberFormatException exception) {
            throw invalid(path, "expected in-range integer");
        }
    }

    private static IllegalArgumentException invalid(String path, String reason) {
        return new IllegalArgumentException(path + ": " + reason);
    }
}
