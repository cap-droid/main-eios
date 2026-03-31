package com.example.myapplication

import android.content.Context
import android.content.SharedPreferences
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import retrofit2.HttpException
import java.io.IOException
import java.util.concurrent.TimeUnit

class TokenManager private constructor(
    context: Context
) {

    private val sharedPreferences: SharedPreferences =
        context.applicationContext.getSharedPreferences("auth_prefs", Context.MODE_PRIVATE)
    private val clientId = "8"
    private val clientSecret = "qweasd"
    private val mutex = Mutex()

    companion object {
        @Volatile
        private var INSTANCE: TokenManager? = null

        fun getInstance(context: Context): TokenManager =
            INSTANCE ?: synchronized(this) {
                INSTANCE ?: TokenManager(context).also { INSTANCE = it }
            }
    }

    private fun getAccessToken(): String? = sharedPreferences.getString("access_token", null)

    private fun getRefreshToken(): String? = sharedPreferences.getString("refresh_token", null)

    private fun saveTokens(oAuthResponse: OAuthResponse) {
        val expiresAt = System.currentTimeMillis() + TimeUnit.SECONDS.toMillis(oAuthResponse.expiresIn.toLong())
        sharedPreferences.edit().apply {
            putString("access_token", oAuthResponse.accessToken)
            putString("refresh_token", oAuthResponse.refreshToken)
            putLong("expires_at", expiresAt)
            apply()
        }
    }

    private fun isAccessTokenExpired(): Boolean {
        val expiresAt = sharedPreferences.getLong("expires_at", 0L)
        return System.currentTimeMillis() >= expiresAt
    }

    private suspend fun refreshAccessToken(): Error? {
        val refreshToken = getRefreshToken() ?: return Error.MissingRefreshToken
        return try {
            RetrofitClient.authService.refreshTokens(
                grantType = "refresh_token",
                clientId = clientId,
                clientSecret = clientSecret,
                refreshToken = refreshToken
            ).also { saveTokens(it) }
            null
        } catch (e: HttpException) {
            Error.HttpError(e.code())
        } catch (e: IOException) {
            Error.NetworkError
        } catch (e: Exception) {
            Error.UnknownError
        }
    }

    suspend fun getValidAccessToken(): Pair<String?, Error?> {
        return mutex.withLock {
            val accessToken = getAccessToken()
            if (accessToken == null || isAccessTokenExpired()) {
                val error = refreshAccessToken()
                if (error != null) {
                    clearTokens()
                    return@withLock Pair(null, error)
                }
                Pair(getAccessToken(), null)
            } else {
                Pair(accessToken, null)
            }
        }
    }

    suspend fun authenticate(username: String, password: String): Error? {
        return try {
            val response = RetrofitClient.authService.getTokens(
                grantType = "password",
                clientId = clientId,
                clientSecret = clientSecret,
                username = username,
                password = password
            )
            saveTokens(response)
            null
        } catch (e: HttpException) {
            Error.HttpError(e.code())
        } catch (e: IOException) {
            Error.NetworkError
        } catch (e: Exception) {
            Error.UnknownError
        }
    }

    fun clearTokens() {
        sharedPreferences.edit().apply {
            remove("access_token")
            remove("refresh_token")
            remove("expires_at")
            apply()
        }
    }
}


