package com.example.data.dao

import androidx.room.Dao
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import androidx.room.Update
import com.example.data.model.BreedingRecord
import kotlinx.coroutines.flow.Flow

@Dao
interface BreedingDao {
    @Query("SELECT * FROM breeding_records ORDER BY breedingDate DESC")
    fun getAllBreedingRecords(): Flow<List<BreedingRecord>>

    @Query("SELECT * FROM breeding_records WHERE animalName = :animalName ORDER BY breedingDate DESC")
    fun getBreedingHistoryByAnimal(animalName: String): Flow<List<BreedingRecord>>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertBreedingRecord(record: BreedingRecord)

    @Update
    suspend fun updateBreedingRecord(record: BreedingRecord)

    @Query("DELETE FROM breeding_records WHERE id = :id")
    suspend fun deleteBreedingRecordById(id: String)

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertAll(records: List<BreedingRecord>)
}
