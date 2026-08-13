package com.example.data.dao

import androidx.room.Dao
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import com.example.data.model.WeeklyBill
import kotlinx.coroutines.flow.Flow

@Dao
interface WeeklyBillDao {
    @Query("SELECT * FROM weekly_bills ORDER BY startDate DESC")
    fun getAllWeeklyBills(): Flow<List<WeeklyBill>>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertWeeklyBill(bill: WeeklyBill)

    @Query("DELETE FROM weekly_bills WHERE id = :id")
    suspend fun deleteWeeklyBillById(id: String)

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertAll(bills: List<WeeklyBill>)
}
