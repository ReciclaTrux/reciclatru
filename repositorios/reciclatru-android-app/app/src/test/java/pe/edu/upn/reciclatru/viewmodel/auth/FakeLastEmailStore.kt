package pe.edu.upn.reciclatru.viewmodel.auth

import pe.edu.upn.reciclatru.domain.repository.auth.LastEmailStore

class FakeLastEmailStore(
    private val email: String? = null,
) : LastEmailStore {
    override suspend fun getLastEmail(): String? = email
}
