import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gamico/commons/cubits/user/user_cubit.dart';
import 'package:gamico/features/game/widgets/game_exit_button.dart';
import 'package:gamico/features/game/widgets/game_remote_end_game_actions.dart';
import 'package:gamico/features/game/widgets/game_replay_button.dart';
import 'package:gamico/commons/generics/icon_text_button.dart';
import 'package:gamico/commons/generics/loader.dart';
import 'package:gamico/commons/generics/simple_page_view.dart';
import 'package:gamico/commons/global/gamico.dart';
import 'package:gamico/commons/models/gamico_user_model.dart';
import 'package:gamico/features/game/modes/game_mode_settings.dart';
import 'package:gamico/commons/services/color.dart';
import 'package:gamico/commons/services/navigation.dart';
import 'package:gamico/features/game/cubits/game_cubit.dart';
import 'package:gamico/features/game/cubits/remote/remote_game_cubit.dart';
import 'package:gamico/features/remote/cubits/remote_cubit.dart';
import 'package:gamico/languages/languages.dart';

class RemoteModeSettings implements GameModeSettings {
  @override
  void manageReplay(BuildContext context, [int? level]) {
    final remoteGameCubit = context.read<GamicoRemoteGameCubit>();

    if (Gamico.instance.playSettings?.singlePlayerWhenFake == true &&
        remoteGameCubit.state.fakeOpponent) {
      NavigationService.pop(context);
      NavigationService.pop(context);
      NavigationService.pop(context, "SAME_LEVEL");
    } else {
      remoteGameCubit.replay(level);
    }
  }

  @override
  String? localPlayerDescription(BuildContext context) {
    return null;
  }

  @override
  GamicoUserModel localPlayerProfile(BuildContext context) {
    // Straight from the cubit: it is the account, and `GamicoAccountGate` has
    // already waited for it. Reading a persisted copy here is what used to hand
    // the game a profile from the last session.
    return context.read<GamicoUserCubit>().state.user ??
        const GamicoUserModel();
  }

  @override
  String? otherPlayerDescription(BuildContext context) {
    return null;
  }

  @override
  GamicoUserModel otherPlayerProfile(BuildContext context) {
    return context.select(
          (GamicoRemoteGameCubit gameCubit) => gameCubit.state.opponent,
        ) ??
        const GamicoUserModel();
  }

  @override
  String? gamePopupDescription(BuildContext context) {
    final l = GamicoLanguages.of(context);

    final gameEndStatus = context.select(
      (GamicoRemoteGameCubit remoteGameCubit) =>
          remoteGameCubit.state.gameEndStatus,
    );
    final opponent = context.select(
      (GamicoRemoteGameCubit remoteGameCubit) => remoteGameCubit.state.opponent,
    );
    final victory = context.select(
      (GamicoGameCubit gameCubit) => gameCubit.state.victory,
    );

    final possibleToPlayAgain = isPossibleToPlayAgain(context);

    switch (gameEndStatus) {
      case "INTERNAL_INVITATION":
        return l.internalInvitationDescription;
      case "EXTERNAL_INVITATION":
        return possibleToPlayAgain
            ? l.externalInvitationReplayPossibleDescription
            : l.externalInvitationReplayImpossibleDescription;
      case "INVITATION_ACCEPTATION":
        return l.invitationAcceptationDescription;
      case "INVITATION_REJECTION":
        return l.invitationRejectionDescription;
      case "INVITATION_WITHDRAWAL":
        return l.invitationWithdrawalDescription;
      case "REPLAY_IMPOSSIBLE":
        return l.replayImpossibleDescription;
      case "INTERNAL_NEEDINESS":
        return l.internalNeedinessDescription;
      case "EXTERNAL_NEEDINESS":
        return l.externalNeedinessDescription;
    }

    if (!possibleToPlayAgain) {
      return l.remotePossibleToPlayAgainDescription;
    }

    final adventureUtility = context.select(
      (GamicoRemoteGameCubit remoteGameCubit) =>
          remoteGameCubit.state.adventureUtility,
    );

    final level = context.select(
      (GamicoRemoteGameCubit remoteGameCubit) =>
          remoteGameCubit.state.level ?? 0,
    );

    final endMessage = context.select(
      (GamicoGameCubit gameCubit) => gameCubit.state.endMessage,
    );

    final opponentAvailable = isOpponentAvailable(context);

    if (Gamico.instance.playSettings?.singlePlayerWhenFake != true ||
        opponentAvailable) {
      if (!opponentAvailable) {
        if (opponent != null && opponent!.broke == true) {
          return l.externalNeedinessDescription;
        }

        return l.remoteOpponentUnavailableDescription;
      }
    } else {
      // final possibleToPlayNextLevel = isPossibleToPlayNextLevel(context);

      if ((adventureUtility?.maxLevel != null &&
              level == adventureUtility!.maxLevel) ||
          endMessage != null) {
        return l.adventureVictoryGameFinishedDescription;
      }

      // return l.remoteVictoryDescription;

      // if (possibleToPlayNextLevel) {
      //   return l.adventureVictoryPossibleToPlayNextLevelDescription;
      // }

      // return "Désolé ! Vous devez passer ce niveau";
    }

    if (victory == null) {
      return l.remoteDrawDescription;
    } else if (victory) {
      return l.remoteVictoryDescription;
    } else {
      return l.remoteDefeatDescription;
    }
  }

  @override
  String? gamePopupTitle(BuildContext context) {
    final l = GamicoLanguages.of(context);

    final gameEndStatus = context.select(
      (GamicoRemoteGameCubit remoteGameCubit) =>
          remoteGameCubit.state.gameEndStatus,
    );

    switch (gameEndStatus) {
      case "INTERNAL_INVITATION":
        return l.internalInvitationTitle;

      case "EXTERNAL_INVITATION":
        return l.externalInvitationTitle;

      case "INVITATION_ACCEPTATION":
        return l.invitationAcceptationTitle;

      case "INVITATION_REJECTION":
        return l.invitationRejectionTitle;

      case "INVITATION_WITHDRAWAL":
        return l.invitationWithdrawalTitle;

      case "REPLAY_IMPOSSIBLE":
        return l.replayImpossibleTitle;

      case "INTERNAL_NEEDINESS":
        return l.internalNeedinessTitle;

      case "EXTERNAL_NEEDINESS":
        return l.externalNeedinessTitle;
    }

    return null;
  }

  @override
  bool isOpponentAvailable(BuildContext context) {
    final opponentExited = context.select(
      (GamicoRemoteGameCubit remoteGameCubit) =>
          remoteGameCubit.state.opponentExited,
    );

    final opponent = context.select(
      (GamicoRemoteGameCubit remoteGameCubit) => remoteGameCubit.state.opponent,
    );

    final fakeOpponent = context.select(
      (GamicoRemoteGameCubit remoteGameCubit) =>
          remoteGameCubit.state.fakeOpponent,
    );

    return !(opponentExited ||
        opponent == null ||
        fakeOpponent ||
        opponent!.online == false ||
        opponent!.broke == true);
  }

  @override
  bool isPossibleToPlayAgain(BuildContext context) {
    if (Gamico.instance.playSettings?.singlePlayerWhenFake == true) {
      return true;
    }

    final coins = context.select(
      (GamicoUserCubit userCubit) => userCubit.state.user?.coins ?? 0,
    );

    return coins >= Gamico.instance.gameSettings.playMinimumCoins ||
        Gamico.instance.gameSettings.ignoreMinimumCoinsToPlay;
  }

  @override
  bool isPossibleToPlayNextLevel(BuildContext context) {
    final adventureUtility = context.select(
      (GamicoRemoteGameCubit remoteGameCubit) =>
          remoteGameCubit.state.adventureUtility,
    );

    final coins = context.select(
      (GamicoUserCubit cubit) => cubit.state.user?.coins ?? 0,
    );

    final userLevel = context.select(
      (GamicoUserCubit userCubit) =>
          adventureUtility?.getUserLevel(userCubit.state.user) ?? 1,
    );

    final level = context.select(
      (GamicoRemoteGameCubit remoteGameCubit) =>
          remoteGameCubit.state.level ?? 0,
    );

    final endMessage = context.select(
      (GamicoGameCubit gameCubit) => gameCubit.state.endMessage,
    );

    return (userLevel == level + 1
            ? (coins >= Gamico.instance.gameSettings.playMinimumCoins ||
                  Gamico.instance.gameSettings.ignoreMinimumCoinsToPlay)
            : userLevel > level) &&
        level != adventureUtility?.maxLevel &&
        endMessage == null;
  }

  @override
  List<Widget> gamePopupButtons(
    BuildContext context,
    GamicoGameExitButton exitButton,
    GamicoGameReplayButton replayButton,
  ) {
    final l = GamicoLanguages.of(context);

    final gameEndStatus = context.select(
      (GamicoRemoteGameCubit remoteGameCubit) =>
          remoteGameCubit.state.gameEndStatus,
    );

    final possibleToPlayAgain = isPossibleToPlayAgain(context);

    switch (gameEndStatus) {
      case "INTERNAL_INVITATION":
        final invitationCancellingButton = GamicoIconTextButton(
          onPressed: () {
            context.read<GamicoRemoteGameCubit>().withdraw();
          },
          text: l.globalCancel,
          iconData: Icons.close,
        );
        return [invitationCancellingButton];

      case "EXTERNAL_INVITATION":
        final rejectionButton = GamicoIconTextButton(
          onPressed: () {
            context.read<GamicoRemoteGameCubit>().rejectInvitation();
          },
          iconData: Icons.close,
          text: l.globalReject,
        );
        final acceptationButton = GamicoIconTextButton(
          color: ColorService.accentColor,
          onPressed: !possibleToPlayAgain
              ? null
              : () {
                  context.read<GamicoRemoteGameCubit>().acceptInvitation();
                },
          iconData: Icons.check,
          text: l.globalAccept,
        );
        return [rejectionButton, acceptationButton];

      case "INVITATION_ACCEPTATION":
        return const [Center(child: GamicoLoader())];

      case "REPLAY_IMPOSSIBLE":
        final impossibleReplayButton = GamicoIconTextButton(
          onPressed: () {
            context.read<GamicoRemoteGameCubit>().resetGameEndStatus();
          },
          text: l.globalOK,
          iconData: Icons.check,
        );
        return [impossibleReplayButton];

      case "INTERNAL_NEEDINESS":
        final internalNeedinessButton = GamicoIconTextButton(
          onPressed: () {
            context.read<GamicoRemoteGameCubit>().resetGameEndStatus();
          },
          text: l.globalOK,
          iconData: Icons.check,
        );
        return [internalNeedinessButton];

      case "EXTERNAL_NEEDINESS":
        final externalNeedinessButton = GamicoIconTextButton(
          onPressed: () {
            context.read<GamicoRemoteGameCubit>().resetGameEndStatus();
          },
          text: l.globalOK,
          iconData: Icons.check,
        );
        return [externalNeedinessButton];

      default:
        final l = GamicoLanguages.of(context);

        // Vote-based rematch: the three actions are the framework's own
        // ([GamicoRemoteEndGameActions]), so a game that draws its own result
        // screen closes a match exactly the way this popup does.
        if (context.read<GamicoRemoteGameCubit>().replayVoteEnabled) {
          return GamicoRemoteEndGameActions.buttons(context);
        }

        final newGameButton = GamicoIconTextButton(
          text: l.gamePopupNewGame,
          iconData: Icons.sports_esports,
          onPressed: !possibleToPlayAgain ? null : () => playNewGame(context),
        );

        final adventureUtility = context.select(
          (GamicoRemoteGameCubit remoteGameCubit) =>
              remoteGameCubit.state.adventureUtility,
        );

        // adventureUtility.getUserLevel

        final userLevel = context.select(
          (GamicoUserCubit userCubit) =>
              adventureUtility?.getUserLevel(userCubit.state.user) ?? 1,
        );
        // final level = adventureUtility.getUserLevel();
        final level = context.select(
          (GamicoRemoteGameCubit remoteGameCubit) =>
              remoteGameCubit.state.level ?? 0,
        );

        final endMessage = context.select(
          (GamicoGameCubit gameCubit) => gameCubit.state.endMessage,
        );

        // context.select(
        //   (GamicoAdventureGameCubit userCubit) => userCubit.state.level,
        // );

        // final victory = context.select(
        //   (GamicoGameCubit userCubit) => userCubit.state.victory,
        // );

        final nextLevelButton = GamicoIconTextButton(
          color: ColorService.accentColor,
          onPressed: isPossibleToPlayNextLevel(context)
              ? () async {
                  NavigationService.pop(context);
                  NavigationService.pop(context);
                  NavigationService.pop(context, "NEXT_LEVEL");
                }
              : null,
          text: l.gamePopupNextLevel,
          iconData: Icons.keyboard_double_arrow_right,
        );

        final nextLevelVisible =
            (
            //victory == true ||
            userLevel > level) &&
            level != adventureUtility?.maxLevel &&
            endMessage == null;

        final isFriendGame = context.select(
          (GamicoRemoteGameCubit remoteGameCubit) =>
              remoteGameCubit.state.friend,
        );

        return [
          exitButton,
          if (adventureUtility == null && !isFriendGame) newGameButton,
          if (adventureUtility != null && nextLevelVisible && !isFriendGame)
            nextLevelButton,
          replayButton,
        ];
    }
  }

  void playNewGame(BuildContext context, [int? level]) {
    final remoteGameCubit = context.read<GamicoRemoteGameCubit>();

    NavigationService.pop(context);

    remoteGameCubit.setNewRemoteGameActive(true, level);
  }

  @override
  bool hasTripleAdAfterVictory(BuildContext context) {
    final adventureUtility = context.select(
      (GamicoRemoteGameCubit remoteGameCubit) =>
          remoteGameCubit.state.adventureUtility,
    );

    if (adventureUtility != null) {
      final userInitialLevel = context.select(
        (GamicoRemoteGameCubit remoteGameCubit) =>
            remoteGameCubit.state.userInitialLevel,
      );
      final userLevel = context.select(
        (GamicoUserCubit userCubit) =>
            adventureUtility.getUserLevel(userCubit.state.user),
      );

      return userLevel == (userInitialLevel ?? 1) + 1;
    } else {
      return true;
    }
  }

  @override
  Key? gamePopupContentKey(BuildContext context) {
    return Key(
      context.select(
        (GamicoRemoteGameCubit gameCubit) => gameCubit.state.gameEndStatus,
      ),
    );
  }

  @override
  bool displayStarsAfterVictory(BuildContext context) {
    return context
        .select(
          (GamicoRemoteGameCubit gameCubit) => gameCubit.state.gameEndStatus,
        )
        .isEmpty;
  }

  @override
  String gamePageClosingPopupDescription(BuildContext context) {
    final l = GamicoLanguages.of(context);

    // No coins to lose: only the match itself is given up.
    if (context.read<GamicoGameCubit>().settings?.stakeFree ?? false) {
      return l.remoteSimpleCloseDescription;
    }

    return l.remoteComplexCloseDescription(
      Gamico.instance.gameSettings.playMinimumCoins,
    );
  }

  @override
  void gamePageManageCoinsAndStars(BuildContext context) {
    final remoteGameState = context.read<GamicoRemoteGameCubit>().state;

    final adventureUtility = remoteGameState.adventureUtility;

    if (adventureUtility == null) {
      final gameCubit = context.read<GamicoGameCubit>();
      final userCubit = context.read<GamicoUserCubit>();

      final gameState = gameCubit.state;

      final mode = remoteGameState.remoteUtility.matchmakingSettings.mode;
      final onModedRemoteResult =
          Gamico.instance.playSettings?.onModedRemoteResult;

      if (mode != null && onModedRemoteResult != null) {
        // The host app owns result handling for this matchmaking mode (e.g. an
        // embedded game recording stats into its own progression namespace).
        onModedRemoteResult(
          userCubit,
          mode,
          gameState.victory == true,
          gameState.stars,
        );
      } else if (gameState.victory == true) {
        if (!(gameCubit.settings?.stakeFree ?? false)) {
          userCubit.incrementCoins(
            Gamico.instance.gameSettings.playMinimumCoins * gameState.stars,
          );
        }

        userCubit.incrementVictories();
      } else {
        if (!(gameCubit.settings?.stakeFree ?? false)) {
          userCubit.decrementCoins(
            Gamico.instance.gameSettings.playMinimumCoins,
          );
        }
        userCubit.incrementDefeats();
      }
    } else {
      gamePageManageCoinsAndStarsInAdventureGame(
        context,
        remoteGameState.level!,
        adventureUtility,
      );
    }
  }

  @override
  bool shouldShowAds(BuildContext context) {
    final gameCubit = context.read<GamicoGameCubit>();
    final remoteGameCubit = context.read<GamicoRemoteGameCubit>();

    final gameState = gameCubit.state;
    final remoteGameState = remoteGameCubit.state;

    final adventureUtility = remoteGameState.adventureUtility;

    if (adventureUtility == null) {
      return true;
    } else {
      return shouldShowAdsInAdventureGame(
        gameState.victory,
        remoteGameState.level,
        adventureUtility.maxLevel,
        gameState.endMessage,
        gameState.descriptionMessage,
      );
    }
  }

  @override
  void onExitingGame(BuildContext context) {
    try {
      final remoteCubit = context.read<RemoteCubit>();
      final remoteGameCubit = context.read<GamicoRemoteGameCubit>();

      if (remoteGameCubit.state.newRemoteGameActive) {
        remoteCubit.reset();
      } else if (remoteGameCubit.state.remoteGameInternetError) {
        remoteCubit.setInternetError(true);
      }
    } catch (e) {
      //
    }
  }

  @override
  bool shouldForceExit(BuildContext context) {
    return (context
        .read<GamicoRemoteGameCubit>()
        .state
        .remoteGameInternetError);
  }

  @override
  void gamePageManageGamePopup(BuildContext context) {
    if (!context.mounted) return;
    try {
      context.read<GamicoGameCubit>().setDisplayGamePopup(true);
    } catch (e) {
      debugPrint('gamePageManageGamePopup error: $e');
    }
  }

  @override
  Widget? levelsBuilder(BuildContext context) {
    final remoteUtility = context.select(
      (GamicoRemoteGameCubit gamicoRemoteGameCubit) =>
          gamicoRemoteGameCubit.state.remoteUtility,
    );
    final adventureUtility = context.select(
      (GamicoRemoteGameCubit gamicoRemoteGameCubit) =>
          gamicoRemoteGameCubit.state.adventureUtility,
    );

    final levelsBuilder = remoteUtility.levelsBuilder;

    if (levelsBuilder == null || adventureUtility == null) return null;

    final initialLevel =
        context.select(
          (GamicoRemoteGameCubit gamicoRemoteGameCubit) =>
              gamicoRemoteGameCubit.state.level,
        ) ??
        1;
    final user = context.select(
      (GamicoUserCubit gamicoUserCubit) => gamicoUserCubit.state.user,
    );
    final userStars = user?.stars ?? [];

    final userCurrentLevel = adventureUtility.getUserLevel(user);

    final possibleToPlayAgain = isPossibleToPlayAgain(context);

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: GamicoSimplePageView(
        initialPage:
            (initialLevel != userCurrentLevel
                ? userCurrentLevel
                : initialLevel) -
            1,
        viewportFraction: 0.9,
        children: List.generate(adventureUtility.maxLevel, (index) {
          final currentLevel = index + 1;

          final bool playable;

          if (userCurrentLevel > currentLevel) {
            playable = true;
          } else if (userCurrentLevel == currentLevel) {
            playable = possibleToPlayAgain;
          } else {
            playable = false;
          }

          return levelsBuilder(
            context,
            index,
            userStars.elementAtOrNull(currentLevel) ?? 0,
            currentLevel > userCurrentLevel,
            playable && isOpponentAvailable(context)
                ? () => manageReplay(context, currentLevel)
                : null,
            playable ? () => playNewGame(context, currentLevel) : null,
          );
        }).toList(),
      ),
    );
  }
}
