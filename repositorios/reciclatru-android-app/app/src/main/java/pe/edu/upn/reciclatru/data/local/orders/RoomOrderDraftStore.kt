package pe.edu.upn.reciclatru.data.local.orders

import kotlinx.coroutines.CoroutineDispatcher
import kotlinx.coroutines.withContext
import pe.edu.upn.reciclatru.data.local.room.orders.OrderDraftDao
import pe.edu.upn.reciclatru.data.local.room.orders.toEntity
import pe.edu.upn.reciclatru.data.local.room.orders.toModel
import pe.edu.upn.reciclatru.data.local.session.SessionStore
import pe.edu.upn.reciclatru.di.IoDispatcher
import pe.edu.upn.reciclatru.domain.repository.orders.OrderDraftStore
import pe.edu.upn.reciclatru.model.orders.OrderDraftItem
import javax.inject.Inject
import javax.inject.Singleton

@Singleton
class RoomOrderDraftStore @Inject constructor(
    private val dao: OrderDraftDao,
    private val sessionStore: SessionStore,
    @param:IoDispatcher private val ioDispatcher: CoroutineDispatcher,
) : OrderDraftStore {

    override suspend fun load(): List<OrderDraftItem> = withContext(ioDispatcher) {
        val userId = sessionStore.awaitSession()?.userId ?: return@withContext emptyList()
        dao.getAll(userId).map { it.toModel() }
    }

    override suspend fun save(items: List<OrderDraftItem>) = withContext(ioDispatcher) {
        val userId = sessionStore.awaitSession()?.userId ?: return@withContext
        dao.replaceAll(userId, items.mapIndexed { position, item -> item.toEntity(userId, position) })
    }

    override suspend fun clear() = withContext(ioDispatcher) {
        val userId = sessionStore.awaitSession()?.userId ?: return@withContext
        dao.deleteAll(userId)
    }
}