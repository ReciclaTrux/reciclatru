package pe.edu.upn.reciclatru.data.repository.explore

import kotlinx.coroutines.CoroutineDispatcher
import kotlinx.coroutines.withContext
import pe.edu.upn.reciclatru.data.local.preferences.UserPreferencesStore
import pe.edu.upn.reciclatru.data.local.room.explore.MyAcceptanceDao
import pe.edu.upn.reciclatru.data.local.room.explore.toEntity
import pe.edu.upn.reciclatru.data.local.room.explore.toModel
import pe.edu.upn.reciclatru.data.local.session.SessionStore
import pe.edu.upn.reciclatru.data.remote.api.explore.ExploreApi
import pe.edu.upn.reciclatru.data.remote.apiCall
import pe.edu.upn.reciclatru.data.remote.mapper.explore.toMyAcceptancesPage
import pe.edu.upn.reciclatru.data.remote.mapper.explore.toQuery
import pe.edu.upn.reciclatru.data.repository.allowsSavedData
import pe.edu.upn.reciclatru.di.IoDispatcher
import pe.edu.upn.reciclatru.domain.repository.explore.MyAcceptancesRepository
import pe.edu.upn.reciclatru.model.explore.AcceptancesTab
import pe.edu.upn.reciclatru.model.explore.MyAcceptancesPage
import java.time.Instant
import javax.inject.Inject
import javax.inject.Singleton

@Singleton
class MyAcceptancesRepositoryImpl @Inject constructor(
    private val api: ExploreApi,
    private val myAcceptanceDao: MyAcceptanceDao,
    private val sessionStore: SessionStore,
    private val userPreferences: UserPreferencesStore,
    @param:IoDispatcher private val ioDispatcher: CoroutineDispatcher,
) : MyAcceptancesRepository {

    override suspend fun getMyAcceptances(tab: AcceptancesTab, cursor: String?): MyAcceptancesPage =
        withContext(ioDispatcher) {
            val result = apiCall { api.getMyAcceptances(tab = tab.toQuery(), limit = PageSize, cursor = cursor) }
            val userId = sessionStore.awaitSession()?.userId
            if (cursor != null || userId == null) {
                return@withContext result.getOrElse { error -> throw error }.toMyAcceptancesPage()
            }
            val syncKey = "acceptances_${tab.name}_$userId"
            result.fold(
                onSuccess = { response ->
                    val page = response.toMyAcceptancesPage()
                    myAcceptanceDao.replaceAll(
                        userId = userId,
                        tab = tab.name,
                        acceptances = page.items.mapIndexed { position, acceptance ->
                            acceptance.toEntity(userId, tab, position)
                        },
                    )
                    userPreferences.saveLastSync(syncKey, Instant.now())
                    page
                },
                onFailure = { error ->
                    if (!error.allowsSavedData()) throw error
                    val saved = myAcceptanceDao.getAll(userId, tab.name).mapNotNull { it.toModel() }
                    if (saved.isEmpty()) throw error
                    val savedAt = userPreferences.getLastSync(syncKey) ?: throw error
                    MyAcceptancesPage(items = saved, nextCursor = null, savedAt = savedAt)
                },
            )
        }

    private companion object {
        const val PageSize = 20
    }
}
