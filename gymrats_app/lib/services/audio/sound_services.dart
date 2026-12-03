import 'dart:io';

import 'package:flutter/foundation.dart';

import 'background_music.dart';
import 'just_audio_music_player.dart';
import 'sound_effects.dart';
import 'sound_settings.dart';

/// The app's sound, in one place: the sound switch, the background music
/// and the battle's sound effects. Every screen shares
/// one set, so the music fades from one screen's cue into the next instead
/// of starting over.
///
/// The sound widget and the settings toggle read [SoundServices.shared]
/// unless they are given a set. Under `flutter test` the shared set is
/// [SoundServices.silent], so a screen's widget test that does not think
/// about sound never reaches the audio plugin or leaves timers.
class SoundServices {
  SoundServices({
    required this.settings,
    required this.music,
    required this.effects,
  });

  /// The real set: `just_audio`. Silent until 환경설정's saved switch
  /// arrives (`SettingsViewModel.load` passes it on), so a user who
  /// turned sound off never hears the first moment of a track.
  factory SoundServices.device() {
    final settings = SoundSettings(
      store: MemorySoundSettingsStore(),
      enabled: false,
    );
    return SoundServices(
      settings: settings,
      music: BackgroundMusicService(
        newPlayer: JustAudioMusicPlayer.new,
        settings: settings,
      ),
      effects: SoundEffectsService(
        newPlayer: JustAudioMusicPlayer.new,
        settings: settings,
      ),
    );
  }

  /// A set that plays nothing.
  factory SoundServices.silent() => SoundServices(
    settings: SoundSettings(store: MemorySoundSettingsStore()),
    music: const SilentBackgroundMusic(),
    effects: const SilentSoundEffects(),
  );

  final SoundSettings settings;
  final BackgroundMusic music;
  final SoundEffects effects;

  /// Whether this runs under `flutter test`, where the shared set is silent.
  @visibleForTesting
  static bool underTest = Platform.environment.containsKey('FLUTTER_TEST');

  static SoundServices? _shared;

  /// The app-wide set, made on first use.
  static SoundServices get shared =>
      _shared ??= underTest ? SoundServices.silent() : SoundServices.device();

  /// Uses [services] as the app-wide set (or forgets it with null), for tests.
  static set shared(SoundServices? services) => _shared = services;
}

/// [SoundEffects] that play nothing.
class SilentSoundEffects implements SoundEffects {
  const SilentSoundEffects();

  @override
  void prepare() {}

  @override
  void play(SoundEffect effect) {}

  @override
  void setDanger(bool on) {}

  @override
  void release() {}

  @override
  void dispose() {}
}

/// [BackgroundMusic] that plays nothing.
class SilentBackgroundMusic implements BackgroundMusic {
  const SilentBackgroundMusic();

  @override
  void play(MusicCue cue) {}

  @override
  void stop() {}

  @override
  void dispose() {}
}
