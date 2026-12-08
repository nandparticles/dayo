package org.dayo.runtime

import eu.kanade.tachiyomi.source.CatalogueSource
import eu.kanade.tachiyomi.source.Source
import eu.kanade.tachiyomi.source.model.Page
import eu.kanade.tachiyomi.source.model.SChapter
import eu.kanade.tachiyomi.source.model.SManga
import kotlinx.coroutines.runBlocking

object MangaSourceBridge {
    @JvmStatic
    fun fetchPopular(source: Source, page: Int) = runBlocking {
        source.getPopularManga(page)
    }

    @JvmStatic
    fun getEntryDetails(source: CatalogueSource, manga: SManga): SManga = runBlocking {
        source.getMangaUpdate(manga, emptyList(), fetchDetails = true, fetchChapters = false).manga
    }

    @JvmStatic
    fun getChapterList(source: CatalogueSource, manga: SManga): List<SChapter> = runBlocking {
        source.getMangaUpdate(manga, emptyList(), fetchDetails = false, fetchChapters = true).chapters
    }

    @JvmStatic
    fun getPageList(source: Source, chapter: SChapter): List<Page> = runBlocking {
        source.getPageList(chapter)
    }
}
