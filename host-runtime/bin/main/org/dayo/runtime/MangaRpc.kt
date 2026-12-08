package org.dayo.runtime

import com.google.gson.Gson
import com.google.gson.JsonArray
import com.google.gson.JsonObject
import eu.kanade.tachiyomi.source.CatalogueSource
import eu.kanade.tachiyomi.source.Source
import eu.kanade.tachiyomi.source.model.Page
import eu.kanade.tachiyomi.source.model.SChapter
import eu.kanade.tachiyomi.source.model.SManga

object MangaRpc {
    private val gson = Gson()

    @JvmStatic
    fun fetchPopular(source: Source, page: Int): String {
        val result = MangaSourceBridge.fetchPopular(source, page)
        return gson.toJson(
            JsonObject().apply {
                add("mangas", JsonArray().apply { result.mangas.forEach { add(manga(it)) } })
                addProperty("hasNextPage", result.hasNextPage)
            },
        )
    }

    @JvmStatic
    fun getEntryDetails(source: CatalogueSource, entry: SManga): String =
        gson.toJson(manga(MangaSourceBridge.getEntryDetails(source, entry)))

    @JvmStatic
    fun getChapterList(source: CatalogueSource, entry: SManga): String =
        gson.toJson(
            JsonObject().apply {
                add(
                    "chapters",
                    JsonArray().apply {
                        MangaSourceBridge.getChapterList(source, entry).forEach { add(chapter(it)) }
                    },
                )
            },
        )

    @JvmStatic
    fun getPageList(source: Source, chapter: SChapter): String =
        gson.toJson(
            JsonObject().apply {
                add(
                    "pages",
                    JsonArray().apply {
                        MangaSourceBridge.getPageList(source, chapter).forEach { add(page(it)) }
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
