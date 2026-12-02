package pe.edu.upn.reciclatru.domain.repository.auth

interface LastEmailStore {
    suspend fun getLastEmail(): String?
}