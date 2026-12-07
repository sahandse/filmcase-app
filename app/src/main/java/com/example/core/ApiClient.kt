package com.example.core

import com.example.data.model.RawApiResponse
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.withContext
import okhttp3.HttpUrl.Companion.toHttpUrlOrNull
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.logging.HttpLoggingInterceptor
import java.io.IOException
import java.net.ConnectException
import java.net.SocketTimeoutException
import java.net.UnknownHostException
import java.util.concurrent.TimeUnit

class ApiClient {

    private val client: OkHttpClient = OkHttpClient.Builder()
        .connectTimeout(ApiConstants.CONNECT_TIMEOUT_SECONDS, TimeUnit.SECONDS)
        .readTimeout(ApiConstants.READ_TIMEOUT_SECONDS, TimeUnit.SECONDS)
        .writeTimeout(ApiConstants.WRITE_TIMEOUT_SECONDS, TimeUnit.SECONDS)
        .retryOnConnectionFailure(true)
        .addInterceptor(
            HttpLoggingInterceptor().apply {
                level = HttpLoggingInterceptor.Level.NONE
            }
        )
        .build()

    private val _rawResponses = MutableStateFlow<Map<String, RawApiResponse>>(emptyMap())
    val rawResponses: StateFlow<Map<String, RawApiResponse>> = _rawResponses.asStateFlow()

    suspend fun getRaw(
        pathOrUrl: String,
        queryParams: Map<String, String> = emptyMap(),
        recordKey: String? = null
    ): RawApiResponse = withContext(Dispatchers.IO) {
        val fullUrl = buildUrl(pathOrUrl, queryParams)
        val endpointKey = recordKey ?: normalizeEndpointKey(pathOrUrl, queryParams)
        val startMs = System.currentTimeMillis()

        val request = Request.Builder()
            .url(fullUrl)
            .get()
            .header("Accept", "application/json")
            .header("Accept-Language", "fa-IR,fa;q=0.9,en;q=0.8")
            .header("User-Agent", "FilmCase-Android/1.0")
            .build()

        val result = try {
            client.newCall(request).execute().use { response ->
                val elapsed = System.currentTimeMillis() - startMs
                val bodyString = response.body?.string().orEmpty()
                val pretty = SafeJsonParser.prettyPrint(bodyString)
                val errorMsg = if (response.isSuccessful) {
                    null
                } else {
                    "خطای سرور (${response.code}). لطفاً دوباره تلاش کنید."
                }
                RawApiResponse(
                    endpoint = endpointKey,
                    requestUrl = fullUrl,
                    statusCode = response.code,
                    durationMs = elapsed,
                    rawBody = bodyString,
                    prettyBody = pretty,
                    errorMessage = errorMsg
                )
            }
        } catch (e: CancellationException) {
            throw e
        } catch (e: UnknownHostException) {
            errorResponse(endpointKey, fullUrl, startMs, "اتصال اینترنت برقرار نیست یا آدرس سرور در دسترس نمی‌باشد.")
        } catch (e: ConnectException) {
            errorResponse(endpointKey, fullUrl, startMs, "امکان برقراری ارتباط با سرور وجود ندارد.")
        } catch (e: SocketTimeoutException) {
            errorResponse(endpointKey, fullUrl, startMs, "پاسخ‌دهی سرور بیش از حد طول کشید. دوباره تلاش کنید.")
        } catch (e: IOException) {
            errorResponse(endpointKey, fullUrl, startMs, "خطای شبکه: ${e.localizedMessage ?: "ارتباط قطع شد"}")
        } catch (e: Exception) {
            errorResponse(endpointKey, fullUrl, startMs, "خطای غیرمنتظره: ${e.localizedMessage ?: "نامشخص"}")
        }

        _rawResponses.update { current ->
            current.toMutableMap().apply {
                remove(endpointKey)
                put(endpointKey, result)
                while (size > 12) remove(keys.first())
            }
        }
        result
    }

    private fun errorResponse(
        endpointKey: String,
        url: String,
        startMs: Long,
        message: String
    ): RawApiResponse {
        return RawApiResponse(
            endpoint = endpointKey,
            requestUrl = url,
            statusCode = 0,
            durationMs = System.currentTimeMillis() - startMs,
            rawBody = "",
            prettyBody = "",
            errorMessage = message
        )
    }

    private fun buildUrl(pathOrUrl: String, queryParams: Map<String, String>): String {
        val raw = when {
            pathOrUrl.startsWith("http://", ignoreCase = true) ||
                pathOrUrl.startsWith("https://", ignoreCase = true) -> pathOrUrl
            pathOrUrl.startsWith("/") -> "${ApiConstants.BASE_API_URL}$pathOrUrl"
            else -> "${ApiConstants.BASE_API_URL}/$pathOrUrl"
        }
        val parsed = raw.toHttpUrlOrNull() ?: return raw
        if (queryParams.isEmpty()) return parsed.toString()

        val builder = parsed.newBuilder()
        queryParams.forEach { (key, value) ->
            if (value.isNotBlank()) {
                builder.removeAllQueryParameters(key)
                builder.addQueryParameter(key, value)
            }
        }
        return builder.build().toString()
    }

    private fun normalizeEndpointKey(pathOrUrl: String, queryParams: Map<String, String>): String {
        val stripped = pathOrUrl
            .removePrefix(ApiConstants.BASE_API_URL)
            .ifBlank { "/" }
        if (queryParams.isEmpty()) return stripped
        val suffix = queryParams.entries
            .filter { it.value.isNotBlank() }
            .joinToString("&") { "${it.key}=${it.value}" }
        if (suffix.isBlank()) return stripped
        return if (stripped.contains("?")) "$stripped&$suffix" else "$stripped?$suffix"
    }
}
