package com.example.data.model

import androidx.room.Entity
import androidx.room.PrimaryKey

@Entity(tableName = "milk_price_settings")
data class MilkPriceSettings(
    @PrimaryKey val id: Int = 1,
    val cowRate: Double = 42.0,
    val buffaloRate: Double = 60.0
)
