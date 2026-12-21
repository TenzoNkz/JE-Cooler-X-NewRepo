package com.horizontalzzz.jexfyz

import android.content.Context
import android.content.ContextWrapper
import android.content.SharedPreferences
import com.horizontalzzz.jexfyz.data.storage.UsageStatsRepository
import org.junit.Assert.*
import org.junit.Test

private class UsageMemoryPreferences : SharedPreferences {
    private val values = mutableMapOf<String, Any?>()
    override fun getAll(): MutableMap<String, *> = values.toMutableMap()
    override fun getString(key: String, defValue: String?): String? = values[key] as? String ?: defValue
    override fun getStringSet(key: String, defValues: MutableSet<String>?): MutableSet<String>? = (values[key] as? Set<String>)?.toMutableSet() ?: defValues?.toMutableSet()
    override fun getInt(key: String, defValue: Int): Int = values[key] as? Int ?: defValue
    override fun getLong(key: String, defValue: Long): Long = values[key] as? Long ?: defValue
    override fun getFloat(key: String, defValue: Float): Float = values[key] as? Float ?: defValue
    override fun getBoolean(key: String, defValue: Boolean): Boolean = values[key] as? Boolean ?: defValue
    override fun contains(key: String): Boolean = values.containsKey(key)
    override fun edit(): SharedPreferences.Editor = object : SharedPreferences.Editor {
        private val changes = mutableMapOf<String, Any?>()
        private val removed = mutableSetOf<String>()
        private var shouldClear = false
        override fun putString(key: String, value: String?) = apply { changes[key] = value }
        override fun putStringSet(key: String, value: MutableSet<String>?) = apply { changes[key] = value?.toSet() }
        override fun putInt(key: String, value: Int) = apply { changes[key] = value }
        override fun putLong(key: String, value: Long) = apply { changes[key] = value }
        override fun putFloat(key: String, value: Float) = apply { changes[key] = value }
        override fun putBoolean(key: String, value: Boolean) = apply { changes[key] = value }
        override fun remove(key: String) = apply { removed += key }
        override fun clear() = apply { shouldClear = true }
        override fun commit(): Boolean { apply(); return true }
        override fun apply() { if (shouldClear) values.clear(); removed.forEach(values::remove); values.putAll(changes) }
    }
    override fun registerOnSharedPreferenceChangeListener(listener: SharedPreferences.OnSharedPreferenceChangeListener?) = Unit
    override fun unregisterOnSharedPreferenceChangeListener(listener: SharedPreferences.OnSharedPreferenceChangeListener?) = Unit
}

private class UsageMemoryContext : ContextWrapper(null) {
    private val preferences = UsageMemoryPreferences()
    override fun getSharedPreferences(name: String, mode: Int): SharedPreferences = preferences
}

class UsageStatsRepositoryTest {
    @Test fun storesOrderedSamplesAndExpiresValuesOlderThanThirtyDays() {
        val repository = UsageStatsRepository(UsageMemoryContext())
        val now = 90L * 24 * 60 * 60 * 1000
        repository.record("BATTERY", "26.0", 7, now - 31L * 24 * 60 * 60 * 1000)
        repository.record("HOT", "31.5", 7, now)
        repository.record("FAN", "ON", 7, now + 1000)
        val samples = repository.readAll()
        assertEquals(2, samples.size)
        assertEquals(listOf("HOT", "FAN"), samples.map { it.metric })
        repository.clear()
        assertTrue(repository.readAll().isEmpty())
    }

    @Test fun rejectsUnknownMetrics() {
        val repository = UsageStatsRepository(UsageMemoryContext())
        try {
            repository.record("UNTRUSTED", "1", 1, 1)
            fail("Expected metric rejection")
        } catch (_: IllegalArgumentException) {
            // expected
        }
    }
}
