import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:gamico/commons/generics/foxito/foxito_motion.dart';

import 'package:meta/meta.dart';
import 'package:gamico/commons/enums/character_position.dart';

export 'package:gamico/commons/generics/foxito/foxito_motion.dart'
    show FeelingType;

part 'character_state.dart';

class CharacterCubit extends Cubit<CharacterState> {
  Timer? _timer;
  final List<List<GamicoCharacterPosition>> _positionsListList = [];

  bool _blocking = false;

  // Foxito est dessiné en code (GamicoFoxito) : plus rien à charger, seule
  // l'humeur passe par l'état.
  CharacterCubit() : super(const CharacterState()) {
    _timer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (!_blocking) {
        setPosition();
      }
    });
  }

  void setFeeling(FeelingType feeling) {
    emit(state.copyWith(position: state.position, feeling: feeling));
  }

  void setPosition() async {
    if (_positionsListList.isNotEmpty) {
      final positions = List<GamicoCharacterPosition>.from(
        _positionsListList.last,
      );
      positions.shuffle();

      if (positions.isNotEmpty) {
        emit(state.copyWith(position: positions.first));
      } else {
        emit(state.copyWith(position: null));
      }
    } else {
      emit(state.copyWith(position: null));
    }
  }

  void nullifyPosition() async {
    _blocking = true;

    emit(state.copyWith(position: null));

    await Future.delayed(const Duration(seconds: 3));

    _blocking = false;
  }

  void upsertPositionsList(List<GamicoCharacterPosition> positions) async {
    final i = _positionsListList.indexOf(positions);

    if (i < 0) {
      _positionsListList.add(positions);
    } else {
      _positionsListList[i] = positions;
    }

    // await GlobalService.waitWhile(() => !setting);

    if (!positions.contains(state.position)) {
      // setPosition();
      nullifyPosition();
    }
  }

  void deletePositionsList(List<GamicoCharacterPosition> positions) async {
    _positionsListList.remove(positions);

    // await GlobalService.waitWhile(() => !setting);

    if (_positionsListList.isNotEmpty) {
      if (!_positionsListList.last.contains(state.position)) {
        // setPosition();
        nullifyPosition();
      }
    }
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
