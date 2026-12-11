package com.horizontalzzz.jexfyz.security

/**
 * Honest status for the inherited BLE identity gap.
 *
 * Encryption/bonding and SYNC_READY do not authenticate the official App.
 * The trusted enrollment/backend/Firmware grant design has not been deployed;
 * this class deliberately does not generate a fake shared secret or claim trust.
 */
object DeviceAuthorization {
    const val STATUS = "NOT IMPLEMENTED"
    const val EXPLANATION = "Encrypted BLE and SYNC_READY do not prove official App identity. Trusted owner enrollment and Firmware-side signature verification are not deployed."
    fun isOfficialAppAuthorized(): Boolean = false
}
