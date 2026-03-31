package com.example.myapplication

import android.content.Context
import android.content.Intent
import android.widget.Toast
import com.example.myapplication.RetrofitClient.apiService
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import retrofit2.HttpException
import java.io.IOException

class Controller(private val context: Context) {

    private val tokenManager = TokenManager.getInstance(context)

    suspend fun authenticate(username: String, password: String): Error? {
        val err = withContext(Dispatchers.IO) {
            tokenManager.authenticate(username, password)
        }
        return err
    }

    private suspend fun <T> executeApiRequest(call: suspend (String) -> T): T? {
        return withContext(Dispatchers.IO) {
            val (accessToken, err) = tokenManager.getValidAccessToken()
            if (err != null) {
                handleError(err)
                return@withContext null
            }

            try {
                return@withContext call("Bearer $accessToken")
            } catch (e: IOException) {
                handleNetworkError()
                return@withContext null
            } catch (e: HttpException) {
                if (e.code() == 401 || e.code() == 400) {
                    val (newAccessToken, newErr) = tokenManager.getValidAccessToken()
                    if (newErr != null) {
                        handleError(newErr)
                        return@withContext null
                    }
                    try {
                        return@withContext call("Bearer $newAccessToken")
                    } catch (e: IOException) {
                        handleNetworkError()
                        return@withContext null
                    } catch (e: HttpException) {
                        handleHttpError(e)
                        return@withContext null
                    }
                }
                handleHttpError(e)
                return@withContext null
            } catch (e: Exception) {
                handleError(Error.UnknownError)
                return@withContext null
            }
        }
    }

    suspend fun getStudentTimeTable(date: String): List<TimetableResponse>? {
        return executeApiRequest { token ->
            apiService.getStudentTimeTable(date, token)
        }
    }

    private fun handleNetworkError() {
        showToast("Network error. Please check your connection.")
    }

    private fun handleHttpError(exception: HttpException) {
        when (exception.code()) {
            401, 400 -> {
                tokenManager.clearTokens()
                navigateToLoginScreen()
                showToast("Session expired. Please log in again.")
            }
            else -> showToast("Server error. Please try again later.")
        }
    }

    private fun handleError(error: Error) {
        when (error) {
            is Error.MissingRefreshToken -> {
                navigateToLoginScreen()
            }
            is Error.NetworkError -> showToast("Network error. Please check your connection.")
            is Error.UnknownError -> showToast("An unexpected error occurred. Please try again.")
            is Error.HttpError -> {
            }
        }
    }

    private fun navigateToLoginScreen() {
        val intent = Intent(context, LoginActivity::class.java)
        intent.flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK
        context.startActivity(intent)
    }

    private fun showToast(message: String) {
        Toast.makeText(context, message, Toast.LENGTH_SHORT).show()
    }
}
