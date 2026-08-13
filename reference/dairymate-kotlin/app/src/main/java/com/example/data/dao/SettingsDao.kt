package com.example.data.dao

import androidx.room.Dao
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import com.example.data.model.AppSettings
import com.example.data.model.MilkPriceSettings
import kotlinx.coroutines.flow.Flow

@Dao
interface SettingsDao {
    @Query("SELECT * FROM milk_price_settings WHERE id = 1 LIMIT 1")
    fun getMilkPriceSettings(): Flow<MilkPriceSettings?>

    @Query("SELECT * FROM milk_price_settings WHERE id = 1 LIMIT 1")
    suspend fun getMilkPriceSettingsOneShot(): MilkPriceSettings?

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertMilkPriceSettings(settings: MilkPriceSettings)

    @Query("SELECT * FROM app_settings WHERE id = 1 LIMIT 1")
    fun getAppSettings(): Flow<AppSettings?>

    @Query("SELECT * FROM app_settings WHERE id = 1 LIMIT 1")
    suspend fun getAppSettingsOneShot(): AppSettings?

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertAppSettings(settings: AppSettings)
}
