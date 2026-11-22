part of 'character_cubit.dart';

@immutable
class CharacterState {
  final GamicoCharacterPosition? position;
  final FeelingType feeling;

  const CharacterState({this.position, this.feeling = FeelingType.normal});

  CharacterState copyWith({
    required GamicoCharacterPosition? position,
    FeelingType? feeling,
  }) {
    return CharacterState(position: position, feeling: feeling ?? this.feeling);
  }
}
