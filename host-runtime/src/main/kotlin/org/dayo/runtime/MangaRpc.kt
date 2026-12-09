package org.dayo.runtime

import com.google.gson.Gson
import com.google.gson.JsonArray
import com.google.gson.JsonObject
import eu.kanade.tachiyomi.source.CatalogueSource
import eu.kanade.tachiyomi.source.Source
import eu.kanade.tachiyomi.source.model.MangasPage
import eu.kanade.tachiyomi.source.model.Page
import eu.kanade.tachiyomi.source.model.SChapter
import eu.kanade.tachiyomi.source.model.SManga

object MangaRpc {
    private val gson = Gson()

    @JvmStatic
    fun fetchPopular(source: Source, page: Int): String =
        serializePopular(MangaSourceBridge.fetchPopular(source, page))

    @JvmStatic
    fun serializePopular(result: MangasPage): String =
        gson.toJson(
            JsonObject().apply {
                add("mangas", JsonArray().apply { result.mangas.forEach { add(manga(it)) } })
                addProperty("hasNextPage", result.hasNextPage)
            },
        )

    @JvmStatic
    fun getEntryDetails(source: CatalogueSource, entry: SManga): String =
        serializeManga(MangaSourceBridge.getEntryDetails(source, entry))

    @JvmStatic
    fun serializeManga(value: SManga): String = gson.toJson(manga(value))

    @JvmStatic
    fun getChapterList(source: CatalogueSource, entry: SManga): String =
        serializeChapters(MangaSourceBridge.getChapterList(source, entry))

    @JvmStatic
    fun serializeChapters(values: List<SChapter>): String =
        gson.toJson(
            JsonObject().apply {
                add(
                    "chapters",
                    JsonArray().apply {
                        values.forEach { add(chapter(it)) }
                    },
                )
            },
        )

    @JvmStatic
    fun getPageList(source: Source, chapter: SChapter): String =
        serializePages(MangaSourceBridge.getPageList(source, chapter))

    @JvmStatic
    fun serializePages(values: List<Page>): String =
        gson.toJson(
            JsonObject().apply {
                add(
                    "pages",
                    JsonArray().apply {
                        values.forEach { add(page(it)) }
                    },
                )
            },
        )

    private fun manga(value: SManga) =
        JsonObject().apply {
            addProperty("url", value.url)
            addProperty("title", value.title)
            addProperty("thumbnailUrl", value.thumbnail_url)
            addProperty("artist", value.artist)
            addProperty("author", value.author)
            addProperty("status", value.status)
            addProperty("description", value.description)
            addProperty("genre", value.genre)
        }

    private fun chapter(value: SChapter) =
        JsonObject().apply {
            addProperty("url", value.url)
            addProperty("name", value.name)
            addProperty("chapterNumber", value.chapter_number)
            addProperty("scanlator", value.scanlator)
            addProperty("dateUpload", value.date_upload)
        }

    private fun page(value: Page) =
        JsonObject().apply {
            addProperty("index", value.index)
            addProperty("url", value.url)
            addProperty("imageUrl", value.imageUrl)
        }
}
