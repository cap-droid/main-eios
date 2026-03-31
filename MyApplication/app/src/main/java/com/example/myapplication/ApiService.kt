package com.example.myapplication

import retrofit2.http.GET
import retrofit2.http.Header
import retrofit2.http.Query

interface ApiService {

    @GET("v1/StudentTimeTable")
    suspend fun getStudentTimeTable(
        @Query("date") date: String,
        @Header("Authorization") token: String
    ): List<TimetableResponse>
}
