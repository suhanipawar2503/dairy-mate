package com.example.data.model

import androidx.room.Entity
import androidx.room.PrimaryKey
import java.util.UUID

@Entity(tableName = "milk_records")
data class MilkRecord(
    @PrimaryKey val id: String = UUID.randomUUID().toString(),
    val date: String, // YYYY-MM-DD
    val cowDay: Double = 0.0,
    val cowNight: Double = 0.0,
    val buffaloDay: Double = 0.0,
    val buffaloNight: Double = 0.0,
    val createdAt: Long = System.currentTimeMillis(),
    val updatedAt: Long = System.currentTimeMillis()
) {
    val cowTotal: Double get() = cowDay + cowNight
    val buffaloTotal: Double get() = buffaloDay + buffaloNight
    val dayTotal: Double get() = cowDay + buffaloDay
    val nightTotal: Double get() = cowNight + buffaloNight
    val totalMilk: Double get() = cowTotal + buffaloTotal
}
