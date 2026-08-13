package com.example.data.dao

import androidx.room.Dao
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import androidx.room.Update
import com.example.data.model.MilkRecord
import kotlinx.coroutines.flow.Flow

@Dao
interface MilkDao {
    @Query("SELECT * FROM milk_records ORDER BY date DESC")
    fun getAllMilkRecords(): Flow<List<MilkRecord>>

    @Query("SELECT * FROM milk_records WHERE date = :date LIMIT 1")
    suspend fun getMilkRecordByDate(date: String): MilkRecord?

    @Query("SELECT * FROM milk_records WHERE date >= :startDate AND date <= :endDate ORDER BY date DESC")
    fun getMilkRecordsBetweenDates(startDate: String, endDate: String): Flow<List<MilkRecord>>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertOrUpdateMilkRecord(record: MilkRecord)

    @Update
    suspend fun updateMilkRecord(record: MilkRecord)

    @Query("DELETE FROM milk_records WHERE id = :id")
    suspend fun deleteMilkRecordById(id: String)

    @Query("DELETE FROM milk_records")
    suspend fun deleteAllMilkRecords()

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertAll(records: List<MilkRecord>)
}
