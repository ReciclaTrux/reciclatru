/// Mapeador del perfil de usuario remoto al modelo de dominio.
library;

import '../../../../model/profile/user_profile.dart';
import '../../dto/profile/party_profile_dtos.dart';

/// Traduce la salida remota del perfil al modelo de dominio.
UserProfile mapUserProfile(PartyProfileOutputDto dto) =>
    UserProfile.fromJson(dto.json);
