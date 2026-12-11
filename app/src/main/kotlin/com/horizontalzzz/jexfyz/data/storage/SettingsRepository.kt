package com.horizontalzzz.jexfyz.data.storage

import android.content.Context
import android.content.SharedPreferences
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

enum class JeLanguage { ENGLISH, INDONESIA }
enum class JeAppearance { DEFAULT, LIGHT, DARK }

data class JeSettings(
    val language: JeLanguage = JeLanguage.ENGLISH,
    val appearance: JeAppearance = JeAppearance.DEFAULT,
    val notifySafety: Boolean = true,
    val notifyFirmware: Boolean = true,
    val notifyBluetooth: Boolean = true,
    val autoConnect: Boolean = false,
)

class SettingsRepository(context: Context) {
    private val prefs: SharedPreferences = context.getSharedPreferences("je_x_fyz_settings_v1", Context.MODE_PRIVATE)

    fun load(): JeSettings = JeSettings(
        language = runCatching { JeLanguage.valueOf(prefs.getString("language", "ENGLISH")!!) }.getOrDefault(JeLanguage.ENGLISH),
        appearance = runCatching { JeAppearance.valueOf(prefs.getString("appearance", "DEFAULT")!!) }.getOrDefault(JeAppearance.DEFAULT),
        notifySafety = prefs.getBoolean("notifySafety", true),
        notifyFirmware = prefs.getBoolean("notifyFirmware", true),
        notifyBluetooth = prefs.getBoolean("notifyBluetooth", true),
        autoConnect = prefs.getBoolean("autoConnect", false),
    )

    fun save(settings: JeSettings) {
        prefs.edit()
            .putString("language", settings.language.name)
            .putString("appearance", settings.appearance.name)
            .putBoolean("notifySafety", settings.notifySafety)
            .putBoolean("notifyFirmware", settings.notifyFirmware)
            .putBoolean("notifyBluetooth", settings.notifyBluetooth)
            .putBoolean("autoConnect", settings.autoConnect)
            .apply()
    }

    fun knownCoolerId(): String? = prefs.getString("knownCoolerId", null)
    fun saveKnownCoolerId(value: String) { prefs.edit().putString("knownCoolerId", value).apply() }
    fun forgetKnownCooler() { prefs.edit().remove("knownCoolerId").apply() }

    fun saveWifiCredential(name: String, value: String) {
        val encrypted = encrypt(value) ?: return
        prefs.edit().putString("wifi.$name", encrypted).apply()
    }

    fun readWifiCredential(name: String): String? = prefs.getString("wifi.$name", null)?.let(::decrypt)
    fun deleteWifiCredential(name: String) { prefs.edit().remove("wifi.$name").apply() }

    private fun encrypt(value: String): String? = runCatching {
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE, getOrCreateKey())
        val bytes = cipher.doFinal(value.toByteArray(Charsets.UTF_8))
        Base64.encodeToString(cipher.iv + bytes, Base64.NO_WRAP)
    }.getOrNull()

    private fun decrypt(value: String): String? = runCatching {
        val bytes = Base64.decode(value, Base64.NO_WRAP)
        val iv = bytes.copyOfRange(0, 12)
        val ciphertext = bytes.copyOfRange(12, bytes.size)
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.DECRYPT_MODE, getOrCreateKey(), GCMParameterSpec(128, iv))
        cipher.doFinal(ciphertext).toString(Charsets.UTF_8)
    }.getOrNull()

    private fun getOrCreateKey(): SecretKey {
        val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        (store.getKey(KEY_ALIAS, null) as? SecretKey)?.let { return it }
        val generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
        generator.init(KeyGenParameterSpec.Builder(KEY_ALIAS, KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setRandomizedEncryptionRequired(true)
            .build())
        return generator.generateKey()
    }

    companion object { private const val KEY_ALIAS = "je_x_fyz_wifi_aes_gcm_v1" }
}
