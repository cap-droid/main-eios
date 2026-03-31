package com.example.myapplication

sealed class Error {
    data object MissingRefreshToken : Error()
    data object NetworkError : Error()
    data object UnknownError : Error()
    data class HttpError(val code: Int) : Error()
}