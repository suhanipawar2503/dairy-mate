package com.example.data.repository

import com.example.data.database.DairyMateDatabase
import com.example.data.model.AppSettings
import com.example.data.model.BreedingRecord
import com.example.data.model.MilkPriceSettings
import com.example.data.model.MilkRecord
import com.example.data.model.WeeklyBill
import com.example.data.sample.SampleDataGenerator
import com.example.util.Calculations
import com.example.util.DateUtils
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.firstOrNull

class DairyRepository(private val db: DairyMateDatabase) {

    val milkDao = db.milkDao()
    val weeklyBillDao = db.weeklyBillDao()
    val breedingDao = db.breedingDao()
    val settingsDao = db.settingsDao()

    val allMilkRecords: Flow<List<MilkRecord>> = milkDao.getAllMilkRecords()
    val allWeeklyBills: Flow<List<WeeklyBill>> = weeklyBillDao.getAllWeeklyBills()
    val allBreedingRecords: Flow<List<BreedingRecord>> = breedingDao.getAllBreedingRecords()
    val milkPriceSettings: Flow<MilkPriceSettings?> = settingsDao.getMilkPriceSettings()
    val appSettings: Flow<AppSettings?> = settingsDao.getAppSettings()

    suspend fun initializeSampleDataIfNeeded() {
        val existingMilk = milkDao.getMilkRecordByDate("2026-08-12")
        if (existingMilk == null) {
            milkDao.insertAll(SampleDataGenerator.getSampleMilkRecords())
            weeklyBillDao.insertAll(SampleDataGenerator.getSampleWeeklyBills())
            breedingDao.insertAll(SampleDataGenerator.getSampleBreedingRecords())
            settingsDao.insertMilkPriceSettings(SampleDataGenerator.defaultPriceSettings)
            settingsDao.insertAppSettings(SampleDataGenerator.defaultAppSettings)
        }
    }

    suspend fun getMilkRecordByDate(date: String): MilkRecord? {
        return milkDao.getMilkRecordByDate(date)
    }

    suspend fun saveMilkRecord(record: MilkRecord) {
        val existing = milkDao.getMilkRecordByDate(record.date)
        if (existing != null && existing.id != record.id) {
            // Update existing record for this date keeping existing ID
            val updated = record.copy(id = existing.id, updatedAt = System.currentTimeMillis())
            milkDao.insertOrUpdateMilkRecord(updated)
        } else {
            milkDao.insertOrUpdateMilkRecord(record)
        }
    }

    suspend fun deleteMilkRecord(id: String) {
        milkDao.deleteMilkRecordById(id)
    }

    suspend fun saveBreedingRecord(record: BreedingRecord) {
        breedingDao.insertBreedingRecord(record)
    }

    suspend fun updateBreedingRecord(record: BreedingRecord) {
        breedingDao.updateBreedingRecord(record)
    }

    suspend fun deleteBreedingRecord(id: String) {
        breedingDao.deleteBreedingRecordById(id)
    }

    suspend fun saveWeeklyBill(bill: WeeklyBill) {
        weeklyBillDao.insertWeeklyBill(bill)
    }

    suspend fun deleteWeeklyBill(id: String) {
        weeklyBillDao.deleteWeeklyBillById(id)
    }

    suspend fun savePriceSettings(cowRate: Double, buffaloRate: Double) {
        val current = settingsDao.getMilkPriceSettingsOneShot() ?: SampleDataGenerator.defaultPriceSettings
        val updated = current.copy(cowRate = cowRate, buffaloRate = buffaloRate)
        settingsDao.insertMilkPriceSettings(updated)
    }

    suspend fun saveAppSettings(cowGestation: Int, buffaloGestation: Int, weekStart: String, theme: String) {
        val current = settingsDao.getAppSettingsOneShot() ?: SampleDataGenerator.defaultAppSettings
        val updated = current.copy(
            cowGestationDays = cowGestation,
            buffaloGestationDays = buffaloGestation,
            weekStartsWith = weekStart,
            themeMode = theme
        )
        settingsDao.insertAppSettings(updated)
    }

    fun getBreedingHistoryByAnimal(animalName: String): Flow<List<BreedingRecord>> {
        return breedingDao.getBreedingHistoryByAnimal(animalName)
    }

    /**
     * Calculates weekly bill snapshot using given rates
     */
    suspend fun generateWeeklyBillForRange(startDate: String, endDate: String, records: List<MilkRecord>): WeeklyBill {
        val prices = settingsDao.getMilkPriceSettingsOneShot() ?: SampleDataGenerator.defaultPriceSettings
        val filtered = records.filter { it.date in startDate..endDate }
        return Calculations.calculateWeeklyBill(
            records = filtered,
            cowRate = prices.cowRate,
            buffaloRate = prices.buffaloRate,
            startDate = startDate,
            endDate = endDate
        )
    }
}
