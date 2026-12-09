package org.dayo.runtime

import eu.kanade.tachiyomi.source.CatalogueSource
import eu.kanade.tachiyomi.source.model.FilterList
import eu.kanade.tachiyomi.source.model.MangasPage
import eu.kanade.tachiyomi.source.model.Page
import eu.kanade.tachiyomi.source.model.SChapter
import eu.kanade.tachiyomi.source.model.SManga
import eu.kanade.tachiyomi.source.model.SMangaUpdate
import eu.kanade.tachiyomi.source.model.Manga
import eu.kanade.tachiyomi.source.model.Chapter
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertThrows
import org.junit.jupiter.api.Test
import com.google.gson.JsonParser
import com.google.gson.JsonObject

class MangaSourceBridgeTest {
    @Test
    fun dispatchesPopularDetailsChaptersAndPagesThroughApiMethods() {
        val manga = Manga().apply {
            setUrl("manga")
            setTitle("Fixture manga")
        }
        val chapter = Chapter().apply {
            setUrl("chapter")
            setName("Fixture chapter")
        }
        val page = Page(0, "page", "image", null)
        val source = TestSource(manga, chapter, page)

        val popular = JsonParser.parseString(MangaRpc.fetchPopular(source, 1)).asJsonObject
        assertEquals("Fixture manga", popular["mangas"].asJsonArray[0].asJsonObject["title"].asString)
        assertEquals(false, popular["hasNextPage"].asBoolean)

        val details = JsonParser.parseString(MangaRpc.getEntryDetails(source, manga)).asJsonObject
        assertEquals("manga", details["url"].asString)

        val chapters = JsonParser.parseString(MangaRpc.getChapterList(source, manga))
            .asJsonObject["chapters"].asJsonArray
        assertEquals("Fixture chapter", chapters[0].asJsonObject["name"].asString)

        val pages = JsonParser.parseString(MangaRpc.getPageList(source, chapter))
            .asJsonObject["pages"].asJsonArray
        assertEquals("page", pages[0].asJsonObject["url"].asString)
        assertEquals("image", pages[0].asJsonObject["imageUrl"].asString)
        assertEquals(listOf(1), source.popularPages)
        assertEquals(listOf(true to false, false to true), source.updateFlags)
    }

    @Test
    fun validatesStrictSmokeResponseShapeAndRejectsUnexpectedFieldsAndTypes() {
        val manga = Manga().apply {
            setUrl("manga")
            setTitle("Fixture manga")
        }
        val chapter = Chapter().apply {
            setUrl("chapter")
            setName("Fixture chapter")
        }
        val source = TestSource(manga, chapter, Page(0, "page", "image", null))
        val popular = MangaSourceBridge.fetchPopular(source, 1)
        val details = MangaSourceBridge.getEntryDetails(source, manga)
        val chapters = MangaSourceBridge.getChapterList(source, manga)
        val pages = MangaSourceBridge.getPageList(source, chapter)
        val result = JsonObject().apply {
            add("source", JsonObject().apply {
                addProperty("name", source.name)
                addProperty("lang", source.lang)
                addProperty("id", source.id)
                addProperty("baseUrl", "https://example.test")
            })
            add("fetchPopular", JsonParser.parseString(MangaRpc.serializePopular(popular)))
            add("getEntryDetails", JsonParser.parseString(MangaRpc.serializeManga(details)))
            add("getChapterList", JsonParser.parseString(MangaRpc.serializeChapters(chapters)))
            add("getPageList", JsonParser.parseString(MangaRpc.serializePages(pages)))
        }

        MangaRpcSchema.validateSmokeResult(result)

        val withUnexpectedField = result.deepCopy().apply {
            getAsJsonObject("getEntryDetails").addProperty("unexpected", true)
        }
        assertThrows(IllegalArgumentException::class.java) {
            MangaRpcSchema.validateSmokeResult(withUnexpectedField)
        }

        val withWrongType = result.deepCopy().apply {
            getAsJsonObject("getEntryDetails").addProperty("status", "ONGOING")
        }
        assertThrows(IllegalArgumentException::class.java) {
            MangaRpcSchema.validateSmokeResult(withWrongType)
        }
    }

    private class TestSource(
        private val manga: SManga,
        private val chapter: Chapter,
        private val page: Page,
    ) : CatalogueSource {
        override val id = 1L
        override val name = "Fixture"
        override val lang = "en"
        override val supportsLatest = true
        val popularPages = mutableListOf<Int>()
        val updateFlags = mutableListOf<Pair<Boolean, Boolean>>()

        override suspend fun getPopularManga(page: Int): MangasPage {
            popularPages += page
            return MangasPage(listOf(manga), false)
        }

        override suspend fun getLatestUpdates(page: Int) = MangasPage(emptyList(), false)

        override suspend fun getSearchManga(page: Int, query: String, filters: FilterList) =
            MangasPage(emptyList(), false)

        override suspend fun getMangaUpdate(
            manga: SManga,
            chapters: List<SChapter>,
            fetchDetails: Boolean,
            fetchChapters: Boolean,
        ): SMangaUpdate {
            updateFlags += fetchDetails to fetchChapters
            return SMangaUpdate(manga, if (fetchChapters) listOf(chapter) else chapters)
        }

        override suspend fun getPageList(chapter: SChapter) = listOf(page)
    }
}
