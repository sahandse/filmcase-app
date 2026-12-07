package com.example.data.auth

import android.content.Context
import com.example.core.ApiConstants
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import org.json.JSONObject

data class AuthUser(
    val id: Long,
    val name: String,
    val email: String
)

class AuthRepository(private val context: Context) {
    private val prefs = context.getSharedPreferences("filmcase_auth", Context.MODE_PRIVATE)
    private val client = OkHttpClient()

    private val baseUrl: String
        get() = ApiConstants.BASE_API_URL

    fun token(): String? = prefs.getString("token", null)
    fun email(): String? = prefs.getString("email", null)
    fun name(): String? = prefs.getString("name", null)
    fun isLoggedIn(): Boolean = !token().isNullOrBlank()

    fun clear() {
        prefs.edit().clear().apply()
    }

    suspend fun login(email: String, password: String): Result<AuthUser> = withContext(Dispatchers.IO) {
        postAuth("auth/login", mapOf("email" to email, "password" to password))
    }

    suspend fun register(name: String, email: String, password: String): Result<AuthUser> =
        withContext(Dispatchers.IO) {
            postAuth(
                "auth/register",
                mapOf(
                    "name" to name,
                    "email" to email,
                    "password" to password,
                    "password_confirmation" to password
                )
            )
        }

    suspend fun logout(): Unit = withContext(Dispatchers.IO) {
        val t = token() ?: return@withContext
        runCatching {
            val request = Request.Builder()
                .url("$baseUrl/auth/logout")
                .header("Authorization", "Bearer $t")
                .post("".toRequestBody("application/json".toMediaType()))
                .build()
            client.newCall(request).execute().close()
        }
        clear()
    }

    suspend fun me(): Result<AuthUser> = withContext(Dispatchers.IO) {
        val t = token() ?: return@withContext Result.failure(IllegalStateException("Not logged in"))
        runCatching {
            val request = Request.Builder()
                .url("$baseUrl/auth/me")
                .header("Authorization", "Bearer $t")
                .get()
                .build()
            client.newCall(request).execute().use { response ->
                if (!response.isSuccessful) error("HTTP ${response.code}")
                val body = response.body?.string().orEmpty()
                val data = JSONObject(body).getJSONObject("data")
                AuthUser(
                    id = data.getLong("id"),
                    name = data.getString("name"),
                    email = data.getString("email")
                )
            }
        }
    }

    private fun postAuth(path: String, body: Map<String, String>): Result<AuthUser> {
        return runCatching {
            val json = JSONObject(body).toString()
            val request = Request.Builder()
                .url("$baseUrl/$path")
                .post(json.toRequestBody("application/json".toMediaType()))
                .build()
            client.newCall(request).execute().use { response ->
                val raw = response.body?.string().orEmpty()
                if (!response.isSuccessful) {
                    val message = runCatching { JSONObject(raw).getString("message") }.getOrNull()
                    error(message ?: "HTTP ${response.code}")
                }
                val data = JSONObject(raw).getJSONObject("data")
                val token = data.getString("token")
                val user = data.getJSONObject("user")
                val authUser = AuthUser(
                    id = user.getLong("id"),
                    name = user.getString("name"),
                    email = user.getString("email")
                )
                prefs.edit()
                    .putString("token", token)
                    .putString("email", authUser.email)
                    .putString("name", authUser.name)
                    .putLong("user_id", authUser.id)
                    .apply()
                authUser
            }
        }
    }
}
