package com.example.data.model

import androidx.room.Entity
import androidx.room.PrimaryKey

@Entity(tableName = "app_settings")
data class AppSettings(
    @PrimaryKey val id: Int = 1,
    val cowGestationDays: Int = 283,
    val buffaloGestationDays: Int = 310,
    val weekStartsWith: String = "Monday", // "Monday" or "Sunday"
    val themeMode: String = "System" // "System", "Light", "Dark"
)
