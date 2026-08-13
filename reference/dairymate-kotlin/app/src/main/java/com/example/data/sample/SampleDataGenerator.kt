package com.example.data.sample

import com.example.data.model.AppSettings
import com.example.data.model.BreedingRecord
import com.example.data.model.MilkPriceSettings
import com.example.data.model.MilkRecord
import com.example.data.model.WeeklyBill

object SampleDataGenerator {

    val defaultPriceSettings = MilkPriceSettings(
        id = 1,
        cowRate = 42.0,
        buffaloRate = 60.0
    )

    val defaultAppSettings = AppSettings(
        id = 1,
        cowGestationDays = 283,
        buffaloGestationDays = 310,
        weekStartsWith = "Monday",
        themeMode = "System"
    )

    fun getSampleMilkRecords(): List<MilkRecord> {
        return listOf(
            MilkRecord(
                id = "milk_12_aug",
                date = "2026-08-12",
                cowDay = 20.5,
                cowNight = 18.5,
                buffaloDay = 15.0,
                buffaloNight = 14.0
            ),
            MilkRecord(
                id = "milk_11_aug",
                date = "2026-08-11",
                cowDay = 21.0,
                cowNight = 20.0,
                buffaloDay = 16.0,
                buffaloNight = 14.5
            ),
            MilkRecord(
                id = "milk_10_aug",
                date = "2026-08-10",
                cowDay = 20.0,
                cowNight = 19.0,
                buffaloDay = 15.5,
                buffaloNight = 14.5
            ),
            MilkRecord(
                id = "milk_09_aug",
                date = "2026-08-09",
                cowDay = 19.5,
                cowNight = 18.0,
                buffaloDay = 15.0,
                buffaloNight = 14.0
            ),
            MilkRecord(
                id = "milk_08_aug",
                date = "2026-08-08",
                cowDay = 21.0,
                cowNight = 19.5,
                buffaloDay = 15.5,
                buffaloNight = 14.0
            ),
            MilkRecord(
                id = "milk_07_aug",
                date = "2026-08-07",
                cowDay = 19.0,
                cowNight = 18.0,
                buffaloDay = 14.5,
                buffaloNight = 13.5
            ),
            MilkRecord(
                id = "milk_06_aug",
                date = "2026-08-06",
                cowDay = 20.0,
                cowNight = 18.5,
                buffaloDay = 15.0,
                buffaloNight = 14.5
            ),
            MilkRecord(
                id = "milk_05_aug",
                date = "2026-08-05",
                cowDay = 20.5,
                cowNight = 19.0,
                buffaloDay = 15.0,
                buffaloNight = 14.0
            ),
            MilkRecord(
                id = "milk_04_aug",
                date = "2026-08-04",
                cowDay = 21.0,
                cowNight = 19.5,
                buffaloDay = 15.5,
                buffaloNight = 14.5
            ),
            MilkRecord(
                id = "milk_03_aug",
                date = "2026-08-03",
                cowDay = 20.0,
                cowNight = 18.0,
                buffaloDay = 14.5,
                buffaloNight = 14.0
            ),
            MilkRecord(
                id = "milk_02_aug",
                date = "2026-08-02",
                cowDay = 19.5,
                cowNight = 18.5,
                buffaloDay = 15.0,
                buffaloNight = 13.5
            ),
            MilkRecord(
                id = "milk_01_aug",
                date = "2026-08-01",
                cowDay = 20.0,
                cowNight = 19.0,
                buffaloDay = 15.0,
                buffaloNight = 14.0
            ),
            MilkRecord(
                id = "milk_31_jul",
                date = "2026-07-31",
                cowDay = 19.0,
                cowNight = 18.0,
                buffaloDay = 14.0,
                buffaloNight = 13.5
            ),
            MilkRecord(
                id = "milk_30_jul",
                date = "2026-07-30",
                cowDay = 18.5,
                cowNight = 17.5,
                buffaloDay = 14.0,
                buffaloNight = 13.0
            )
        )
    }

    fun getSampleWeeklyBills(): List<WeeklyBill> {
        return listOf(
            WeeklyBill(
                id = "bill_06_12_aug",
                startDate = "2026-08-06",
                endDate = "2026-08-12",
                cowQuantity = 256.0,
                buffaloQuantity = 172.0,
                cowRate = 42.0,
                buffaloRate = 60.0,
                cowAmount = 10752.0,
                buffaloAmount = 10320.0,
                totalAmount = 21072.0
            ),
            WeeklyBill(
                id = "bill_30_jul_05_aug",
                startDate = "2026-07-30",
                endDate = "2026-08-05",
                cowQuantity = 245.0,
                buffaloQuantity = 167.8,
                cowRate = 42.0,
                buffaloRate = 60.0,
                cowAmount = 10290.0,
                buffaloAmount = 10068.0,
                totalAmount = 20358.0
            ),
            WeeklyBill(
                id = "bill_23_29_jul",
                startDate = "2026-07-23",
                endDate = "2026-07-29",
                cowQuantity = 238.0,
                buffaloQuantity = 164.2,
                cowRate = 42.0,
                buffaloRate = 60.0,
                cowAmount = 9996.0,
                buffaloAmount = 9852.0,
                totalAmount = 19848.0
            )
        )
    }

    fun getSampleBreedingRecords(): List<BreedingRecord> {
        return listOf(
            BreedingRecord(
                id = "br_gauri_current",
                animalName = "Gauri",
                category = "Cow",
                breedingDate = "2026-08-12",
                expectedCalvingDate = "2027-05-22",
                status = "Active",
                notes = "Vaccination completed. Good health."
            ),
            BreedingRecord(
                id = "br_laxmi_current",
                animalName = "Laxmi",
                category = "Buffalo",
                breedingDate = "2026-07-25",
                expectedCalvingDate = "2027-05-31",
                status = "Active",
                notes = "Healthy buffalo, high yield."
            ),
            BreedingRecord(
                id = "br_champa",
                animalName = "Champa",
                category = "Buffalo",
                breedingDate = "2026-05-15",
                expectedCalvingDate = "2027-03-21",
                status = "Active",
                notes = "Artificial insemination completed."
            ),
            BreedingRecord(
                id = "br_kapila",
                animalName = "Kapila",
                category = "Cow",
                breedingDate = "2025-12-01",
                expectedCalvingDate = "2026-09-10",
                status = "Active",
                notes = "Expected second calving soon."
            ),
            BreedingRecord(
                id = "br_radha",
                animalName = "Radha",
                category = "Cow",
                breedingDate = "2025-07-10",
                expectedCalvingDate = "2026-04-19",
                actualCalvingDate = "2026-04-18",
                status = "Calved",
                notes = "Healthy female calf born. Mother doing well."
            ),
            BreedingRecord(
                id = "br_gauri_previous",
                animalName = "Gauri",
                category = "Cow",
                breedingDate = "2025-05-10",
                expectedCalvingDate = "2026-02-17",
                actualCalvingDate = "2026-02-15",
                status = "Calved",
                notes = "First calving cycle successful."
            ),
            BreedingRecord(
                id = "br_saraswati",
                animalName = "Saraswati",
                category = "Buffalo",
                breedingDate = "2026-01-01",
                expectedCalvingDate = "2026-11-07",
                status = "Active",
                notes = "Regular checkup completed."
            )
        )
    }
}
