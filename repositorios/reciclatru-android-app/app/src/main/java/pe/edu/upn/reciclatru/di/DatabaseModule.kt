package pe.edu.upn.reciclatru.di

import android.content.Context
import androidx.room.Room
import dagger.Module
import dagger.Provides
import dagger.hilt.InstallIn
import dagger.hilt.android.qualifiers.ApplicationContext
import dagger.hilt.components.SingletonComponent
import pe.edu.upn.reciclatru.data.local.room.ReciclaTruDatabase
import pe.edu.upn.reciclatru.data.local.room.explore.MyAcceptanceDao
import pe.edu.upn.reciclatru.data.local.room.orders.OrderDraftDao
import pe.edu.upn.reciclatru.data.local.room.orders.OrderSummaryDao
import javax.inject.Singleton

@Module
@InstallIn(SingletonComponent::class)
object DatabaseModule {

    @Provides
    @Singleton
    fun provideDatabase(
        @ApplicationContext context: Context,
    ): ReciclaTruDatabase = Room.databaseBuilder(context, ReciclaTruDatabase::class.java, "reciclatru.db")
        .fallbackToDestructiveMigration(dropAllTables = true)
        .build()

    @Provides
    fun provideOrderSummaryDao(database: ReciclaTruDatabase): OrderSummaryDao = database.orderSummaryDao()

    @Provides
    fun provideMyAcceptanceDao(database: ReciclaTruDatabase): MyAcceptanceDao = database.myAcceptanceDao()

    @Provides
    fun provideOrderDraftDao(database: ReciclaTruDatabase): OrderDraftDao = database.orderDraftDao()
}