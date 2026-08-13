package com.example.data.database

import android.content.Context
import androidx.room.Database
import androidx.room.Room
import androidx.room.RoomDatabase
import com.example.data.dao.BreedingDao
import com.example.data.dao.MilkDao
import com.example.data.dao.SettingsDao
import com.example.data.dao.WeeklyBillDao
import com.example.data.model.AppSettings
import com.example.data.model.BreedingRecord
import com.example.data.model.MilkPriceSettings
import com.example.data.model.MilkRecord
import com.example.data.model.WeeklyBill

@Database(
    entities = [
        MilkRecord::class,
        WeeklyBill::class,
        BreedingRecord::class,
        MilkPriceSettings::class,
        AppSettings::class
    ],
    version = 1,
    exportSchema = false
)
abstract class DairyMateDatabase : RoomDatabase() {
    abstract fun milkDao(): MilkDao
    abstract fun weeklyBillDao(): WeeklyBillDao
    abstract fun breedingDao(): BreedingDao
    abstract fun settingsDao(): SettingsDao

    companion object {
        @Volatile
        private var INSTANCE: DairyMateDatabase? = null

        fun getDatabase(context: Context): DairyMateDatabase {
            return INSTANCE ?: synchronized(this) {
                val instance = Room.databaseBuilder(
                    context.applicationContext,
                    DairyMateDatabase::class.java,
                    "dairymate_database"
                )
                .fallbackToDestructiveMigration()
                .build()
                INSTANCE = instance
                instance
            }
        }
    }
}
