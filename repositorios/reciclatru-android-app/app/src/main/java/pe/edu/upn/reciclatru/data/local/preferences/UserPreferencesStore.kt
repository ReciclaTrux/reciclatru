package pe.edu.upn.reciclatru.data.local.preferences

import androidx.datastore.core.DataStore
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.emptyPreferences
import androidx.datastore.preferences.core.longPreferencesKey
import androidx.datastore.preferences.core.stringPreferencesKey
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.catch
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.map
import pe.edu.upn.reciclatru.di.UserPreferences
import pe.edu.upn.reciclatru.domain.repository.auth.LastEmailStore
import java.io.IOException
import java.time.Instant
import javax.inject.Inject
import javax.inject.Singleton

@Singleton
class UserPreferencesStore @Inject constructor(
    @param:UserPreferences private val dataStore: DataStore<Preferences>,
) : LastEmailStore {

    private val syncCache = java.util.concurrent.ConcurrentHashMap<String, Instant>()

    private val preferences: Flow<Preferences> = dataStore.data
        .catch { cause -> if (cause is IOException) emit(emptyPreferences()) else throw cause }

    val lastEmail: Flow<String?> = preferences.map { it[LastEmailKey] }

    override suspend fun getLastEmail(): String? = lastEmail.first()

    suspend fun saveLastEmail(email: String) {
        dataStore.edit { it[LastEmailKey] = email }
    }

    suspend fun getLastSync(key: String): Instant? =
        syncCache[key] ?: preferences.map { it[syncKey(key)] }.first()?.let(Instant::ofEpochMilli)

    suspend fun saveLastSync(key: String, time: Instant) {
        syncCache[key] = time
        dataStore.edit { it[syncKey(key)] = time.toEpochMilli() }
    }

    private fun syncKey(key: String) = longPreferencesKey("last_sync_$key")

    private companion object {
        val LastEmailKey = stringPreferencesKey("last_email")
    }
}