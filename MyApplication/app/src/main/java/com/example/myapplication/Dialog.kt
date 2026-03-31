package com.example.myapplication

open class BaseDialog(
    val sequenceNumber: Int,
    val time: String
)

class Dialog(
    val subject: String,
    val teacherName: String,
    val teacherPhotoUrl: String,
    val auditorium: String,
    sequenceNumber: Int,
    time: String
) : BaseDialog(sequenceNumber, time)