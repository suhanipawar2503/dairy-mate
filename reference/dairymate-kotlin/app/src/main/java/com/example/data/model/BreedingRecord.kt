package com.example.data.model

import androidx.room.Entity
import androidx.room.PrimaryKey
import java.util.UUID

@Entity(tableName = "breeding_records")
data class BreedingRecord(
    @PrimaryKey val id: String = UUID.randomUUID().toString(),
    val animalName: String,
    val category: String, // "Cow" or "Buffalo"
    val breedingDate: String, // YYYY-MM-DD
    val expectedCalvingDate: String, // YYYY-MM-DD
    val actualCalvingDate: String? = null, // YYYY-MM-DD or null
    val status: String = "Active", // "Active", "Calved", "Cancelled"
    val notes: String = "",
    val createdAt: Long = System.currentTimeMillis(),
    val updatedAt: Long = System.currentTimeMillis()
)
