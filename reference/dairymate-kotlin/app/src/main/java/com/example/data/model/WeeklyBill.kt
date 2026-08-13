package com.example.data.model

import androidx.room.Entity
import androidx.room.PrimaryKey
import java.util.UUID

@Entity(tableName = "weekly_bills")
data class WeeklyBill(
    @PrimaryKey val id: String = UUID.randomUUID().toString(),
    val startDate: String, // YYYY-MM-DD
    val endDate: String,   // YYYY-MM-DD
    val cowQuantity: Double,
    val buffaloQuantity: Double,
    val cowRate: Double,
    val buffaloRate: Double,
    val cowAmount: Double,
    val buffaloAmount: Double,
    val totalAmount: Double,
    val createdAt: Long = System.currentTimeMillis()
) {
    val totalMilk: Double get() = cowQuantity + buffaloQuantity
}
