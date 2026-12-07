package com.example.data.cache

import android.content.Context
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.longPreferencesKey
import androidx.datastore.preferences.core.stringPreferencesKey
import androidx.datastore.preferences.preferencesDataStore
import kotlinx.coroutines.flow.first
import java.util.concurrent.ConcurrentHashMap

private val Context.filmCaseCacheDataStore by preferencesDataStore(name = "filmcase_api_cache")

class SimpleDiskCache(private val context: Context) {

    private data class MemoryEntry(val rawJson: String, val savedAtMs: Long)

    private val memory = ConcurrentHashMap<String, MemoryEntry>()

    suspend fun getFresh(key: String, ttlMs: Long): String? {
        val now = System.currentTimeMillis()
        memory[key]?.let { entry ->
            if (now - entry.savedAtMs <= ttlMs) {
                return entry.rawJson
            }
        }
        return try {
            val prefs = context.filmCaseCacheDataStore.data.first()
            val body = prefs[stringPreferencesKey("${key}_body")] ?: return null
            val savedAt = prefs[longPreferencesKey("${key}_ts")] ?: 0L
            memory[key] = MemoryEntry(body, savedAt)
            if (now - savedAt <= ttlMs) body else null
        } catch (_: Exception) {
            null
        }
    }

    suspend fun getStale(key: String): String? {
        memory[key]?.let { return it.rawJson }
        return try {
            val prefs = context.filmCaseCacheDataStore.data.first()
            prefs[stringPreferencesKey("${key}_body")]
        } catch (_: Exception) {
            null
        }
    }

    suspend fun put(key: String, rawJson: String) {
        val now = System.currentTimeMillis()
        memory[key] = MemoryEntry(rawJson, now)
        try {
            context.filmCaseCacheDataStore.edit { prefs ->
                prefs[stringPreferencesKey("${key}_body")] = rawJson
                prefs[longPreferencesKey("${key}_ts")] = now
            }
        } catch (_: Exception) {
            // Keep in-memory cache even if disk write fails
        }
    }

    suspend fun clearAll() {
        memory.clear()
        try {
            context.filmCaseCacheDataStore.edit { it.clear() }
        } catch (_: Exception) {
            // Ignore cleanup errors
        }
    }
}
