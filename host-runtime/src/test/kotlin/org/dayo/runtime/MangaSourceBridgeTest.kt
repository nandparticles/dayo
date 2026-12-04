package org.dayo.runtime

import eu.kanade.tachiyomi.source.CatalogueSource
import eu.kanade.tachiyomi.source.model.FilterList
import eu.kanade.tachiyomi.source.model.MangasPage
import eu.kanade.tachiyomi.source.model.Page
import eu.kanade.tachiyomi.source.model.SChapter
import eu.kanade.tachiyomi.source.model.SManga
import eu.kanade.tachiyomi.source.model.SMangaUpdate
import eu.kanade.tachiyomi.source.model.UpdateStrategy
import kotlinx.serialization.json.JsonObject
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertSame
import org.junit.jupiter.api.Test

class MangaSourceBridgeTest {
    @Test
    fun dispatchesPopularDetailsChaptersAndPagesThroughApiMethods() {
        val manga = TestManga()
        val chapter = TestChapter()
        val source = TestSource(manga, chapter)

        assertSame(manga, MangaSourceBridge.fetchPopular(source, 1).mangas.single())
        assertSame(manga, MangaSourceBridge.getEntryDetails(source, manga))
        assertSame(chapter, MangaSourceBridge.getChapterList(source, manga).single())
        assertSame(chapter.page, MangaSourceBridge.getPageList(source, chapter).single())
        assertEquals(listOf(1), source.popularPages)
        assertEquals(listOf(true to false, false to true), source.updateFlags)
    }

    private class TestSource(
        private val manga: SManga,
        private val chapter: TestChapter,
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

        override suspend fun getPageList(chapter: SChapter) = listOf(this.chapter.page)
    }

    private class TestManga : SManga {
        override var url = "manga"
        override var title = "Fixture manga"
        override var thumbnail_url: String? = null
        override var artist: String? = null
        override var author: String? = null
        override var status = SManga.UNKNOWN
        override var description: String? = null
        override var genre: String? = null
        override var update_strategy = UpdateStrategy.ALWAYS_UPDATE
        override var memo = JsonObject(emptyMap())
        override var initialized = true
    }

    private class TestChapter : SChapter {
        val page = Page(0, "page", null, null)
        override var url = "chapter"
        override var name = "Fixture chapter"
        override var chapter_number = 1f
        override var scanlator: String? = null
        override var date_upload = 0L
        override var memo = JsonObject(emptyMap())
    }
}
