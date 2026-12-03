// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'ArchoeraCX';

  @override
  String get appTagline => 'Cross-platform Minecraft: Java Edition launcher';

  @override
  String get appPreview => 'UI PREVIEW';

  @override
  String get navDashboard => 'Dashboard';

  @override
  String get navInstances => 'Instances';

  @override
  String get navDownload => 'Download';

  @override
  String get navAccounts => 'Accounts';

  @override
  String get navSettings => 'Settings';

  @override
  String get coreOffline => 'Core offline';

  @override
  String get coreOfflineHint => 'Native core is not connected yet.';

  @override
  String get accountOffline => 'Offline';

  @override
  String get accountLocal => 'Local account';

  @override
  String get launch => 'Launch';

  @override
  String launchWithInstance(String name) {
    return 'Launch “$name”';
  }

  @override
  String get selectInstance => 'Select an instance first';

  @override
  String get commonMockData => 'Mock data · UI shell';

  @override
  String get commonCoreNotConnected => 'The native core is not connected yet.';

  @override
  String get dashboardTitle => 'Dashboard';

  @override
  String get dashboardSubtitle =>
      'A calm place to launch, install, and manage your worlds.';

  @override
  String get dashboardWorkspace => 'Workspace';

  @override
  String get dashboardQuickActions => 'Quick actions';

  @override
  String get dashboardBrowseContent => 'Browse content';

  @override
  String get dashboardEnvironment => 'Environment';

  @override
  String get quickLaunch => 'Quick launch';

  @override
  String get quickLaunchSubtitle => 'Your most recent instance is ready.';

  @override
  String get recentInstances => 'Recent instances';

  @override
  String get viewAll => 'View all';

  @override
  String get statInstances => 'Instances';

  @override
  String get statJava => 'Java';

  @override
  String get statDownloads => 'Downloads';

  @override
  String get statAccounts => 'Accounts';

  @override
  String get instanceName1 => '1.21.4 · Fabric';

  @override
  String get instanceMeta1 => 'Fabric 0.16.10 · 12 mods';

  @override
  String get instanceName2 => '1.20.1 · Forge';

  @override
  String get instanceMeta2 => 'Forge 47.2.0 · 8 mods';

  @override
  String get lastPlayedToday => 'Played today';

  @override
  String get lastPlayedYesterday => 'Played yesterday';

  @override
  String get instancesTitle => 'Instances';

  @override
  String get instancesSubtitle =>
      'Isolated game directories with shared libraries and assets.';

  @override
  String get searchInstances => 'Search instances';

  @override
  String get filterAll => 'All';

  @override
  String get createInstance => 'Create instance';

  @override
  String get importPack => 'Import pack';

  @override
  String get packInstallDone => 'Modpack installed.';

  @override
  String get packInstallFailed => 'Modpack installation failed.';

  @override
  String get packBlockedTitle => 'Unsafe modpack blocked';

  @override
  String get packBlockedBody =>
      'This pack tried to write outside its folder, create a link, or expand to an unreasonable size (zip bomb). The launcher stopped before installing it. Do not install it unless you trust its source.';

  @override
  String get packInspectFailed => 'This file is not a supported modpack.';

  @override
  String packRepaired(String path) {
    return 'The pack used Windows path separators, so the launcher saved a backup to $path and repaired the archive.';
  }

  @override
  String get packLoaderUnsupported =>
      'This pack loader is not supported. Supported loaders: vanilla, Fabric, Quilt, Forge and NeoForge.';

  @override
  String get packLoaderMetadataFailed =>
      'Could not fetch the loader files this pack needs from its Maven host. Check your network and try again.';

  @override
  String get packJavaMissing =>
      'This pack needs a Java runtime for its loader processors. Install or select a matching Java in Settings first.';

  @override
  String get packTargetNewInstance => 'Creates a new instance';

  @override
  String get instanceCreateTitle => 'Create instance';

  @override
  String get instanceNameLabel => 'Name';

  @override
  String get instanceNameHint => 'e.g. 1.21.4 · Fabric';

  @override
  String instanceNameTooLong(int max) {
    return 'Name must be $max characters or fewer.';
  }

  @override
  String get instanceNameInvalidCharacters =>
      'Name cannot contain \\ / : * ? \" < > | or control characters.';

  @override
  String get instanceNameInvalidEdges => 'Name cannot start or end with a dot.';

  @override
  String get instanceNameReserved =>
      'Name is a reserved Windows device name. Choose another name.';

  @override
  String get instanceGameVersionLabel => 'Game version';

  @override
  String get instanceLocationLabel => 'Instance folder';

  @override
  String get instanceChooseLocation => 'Choose folder';

  @override
  String get instanceLocationHint =>
      'Leave blank to use the global instances folder';

  @override
  String get instanceRootLabel => 'Storage location';

  @override
  String get instanceCustomRoot => 'Custom folder';

  @override
  String get instanceMissing => 'Folder missing';

  @override
  String get instanceCustom => 'Custom';

  @override
  String get instanceSyncDone => 'Instance folders synced.';

  @override
  String instanceSyncAdopted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count instances indexed',
      one: '1 instance indexed',
    );
    return '$_temp0';
  }

  @override
  String instanceSyncMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count instance folders missing',
      one: '1 instance folder missing',
    );
    return '$_temp0';
  }

  @override
  String get instanceLoaderLabel => 'Loader';

  @override
  String instanceMods(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mods',
      one: '1 mod',
      zero: 'No mods',
    );
    return '$_temp0';
  }

  @override
  String get instanceLastPlayedNever => 'Never played';

  @override
  String get instanceEmptyTitle => 'No instances yet';

  @override
  String get instanceEmptyMessage =>
      'Create a vanilla or modded instance to get started.';

  @override
  String get instanceNoMatches => 'No instances match your search.';

  @override
  String get instanceDelete => 'Delete instance';

  @override
  String get instanceDuplicate => 'Duplicate instance';

  @override
  String get instanceDuplicateTitle => 'Duplicate instance';

  @override
  String get instanceDuplicateName => 'New name';

  @override
  String get instanceDuplicateNameHint => 'e.g. 1.21.4 · Fabric copy';

  @override
  String get instanceDuplicateSuffix => 'copy';

  @override
  String get instanceDuplicateHint =>
      'Copies the game folder, mods and configs (logs excluded) and keeps the instance settings.';

  @override
  String get instanceDuplicateAction => 'Duplicate';

  @override
  String instanceDuplicateDone(String name) {
    return 'Created “$name”.';
  }

  @override
  String get instanceDuplicateFailed => 'Could not duplicate the instance.';

  @override
  String get instanceDuplicateInvalidName => 'Enter an instance name.';

  @override
  String instanceDeleteConfirm(String name) {
    return 'Delete “$name”?';
  }

  @override
  String get instanceDeleteBody =>
      'The instance is removed from the launcher list.';

  @override
  String get instanceDeleteFiles => 'Also move local files to the trash';

  @override
  String get instanceDeleteFilesHint =>
      'Moves game files, mods, logs and configs in the instance folder into the system trash, where they can be restored.';

  @override
  String get instanceDeleteDone => 'Instance deleted.';

  @override
  String get instanceDeleteDoneFiles =>
      'Instance deleted and local files moved to the trash.';

  @override
  String get instanceDeleteFilesKeptMissing =>
      'Instance deleted; the local folder was already gone.';

  @override
  String get instanceDeleteFilesKeptShared =>
      'Instance not deleted: the folder is shared with another instance or instance root, so it was kept.';

  @override
  String get instanceDeleteFilesKeptUnsafe =>
      'Instance not deleted: the folder path is unsafe.';

  @override
  String get instanceDeleteFilesKeptFailed =>
      'Instance not deleted: moving the local files failed. Check permissions and retry.';

  @override
  String get instanceDeleteFilesKeptTrashFailed =>
      'Instance not deleted: the system trash is unavailable, so the local files were kept. Check the system trash configuration or disk permissions and retry.';

  @override
  String get instanceDeleteFilesKeptOutsideRoot =>
      'Instance not deleted: the folder is outside the managed instances directory.';

  @override
  String get instanceCheckQuick => 'Quick check';

  @override
  String get instanceCheckFull => 'Full check';

  @override
  String get instanceCheckTitle => 'Dependency check';

  @override
  String get instanceCheckOk => 'Dependencies are complete.';

  @override
  String instanceCheckMissing(int count) {
    return 'Missing: $count';
  }

  @override
  String instanceCheckMismatched(int count) {
    return 'Mismatched: $count';
  }

  @override
  String get instanceCheckFailed => 'Dependency check failed.';

  @override
  String instanceCheckLaunchFiles(String issue) {
    return 'Launch files: $issue';
  }

  @override
  String get instanceCheckRepair => 'Repair dependencies';

  @override
  String get instanceCheckRepairHint =>
      'Restores missing libraries/assets and reruns loader processors when needed.';

  @override
  String get instanceCheckRepairQueued =>
      'Repair started in the background. Track it in Tasks.';

  @override
  String get instanceCheckRepairDone => 'Dependencies repaired.';

  @override
  String get instanceCheckRepairFailed => 'Dependency repair failed.';

  @override
  String get instanceCheckRecheck => 'Check again';

  @override
  String get instanceCheckRechecking => 'Checking again…';

  @override
  String get instanceManifestMissing =>
      'Loader installer not found in this instance.';

  @override
  String get instanceLaunchNotReady => 'Launch flow is not wired yet.';

  @override
  String launchStarted(int pid) {
    return 'Game started (PID $pid).';
  }

  @override
  String get launchFailed => 'Launch failed.';

  @override
  String get launchStarting => 'Starting game…';

  @override
  String launchProgressTitle(String name) {
    return 'Starting $name';
  }

  @override
  String get launchProgressBackground => 'Run in background';

  @override
  String get launchStageInstance => 'Reading instance settings';

  @override
  String get launchStageAccount => 'Preparing account';

  @override
  String get launchStageVersion => 'Loading game version';

  @override
  String get launchStageJava => 'Selecting Java';

  @override
  String get launchStageFiles => 'Checking game files';

  @override
  String get launchStageRepair => 'Repairing missing files';

  @override
  String get launchStagePlan => 'Building launch arguments';

  @override
  String get launchStageProcess => 'Starting game process';

  @override
  String get launchStageSkipped => 'Not needed';

  @override
  String get launchFailureTitle => 'Launch failed';

  @override
  String get launchFailureStage => 'Failed stage';

  @override
  String get launchFailureCode => 'Error code';

  @override
  String get launchFailureJava => 'Java';

  @override
  String get launchFailureJavaRequired => 'Requires Java';

  @override
  String get launchFailureInstallJava => 'Install a matching Java';

  @override
  String get launchFailureLog => 'Log file';

  @override
  String get launchFailureRetryable =>
      'You can retry, or repair the missing files first.';

  @override
  String get launchFailureCopy => 'Copy diagnostics';

  @override
  String get launchFailureCopied => 'Diagnostics copied';

  @override
  String get launchNoAccount => 'Add an account before launching.';

  @override
  String get launchOfflineOnly =>
      'Basic launch supports offline accounts only.';

  @override
  String get launchAutoRepairFailed =>
      'Launch files are missing and automatic repair failed. Reinstall the loader from the instance menu.';

  @override
  String get launchAutoRepairBlocked =>
      'Launch files are missing, but downloads are disabled. Enable downloads to repair them.';

  @override
  String get launchJavaMissing => 'No suitable Java runtime found.';

  @override
  String get launchLoaderNotInstalled =>
      'This instance has no loader installed. Install Forge/NeoForge from the instance menu, then launch again.';

  @override
  String get launchMemoryWarningTitle => 'Low memory';

  @override
  String launchMemoryWarningLow(int max, int recommended) {
    return 'Only $max MB is allocated but $recommended MB is recommended. The game may stutter or crash.';
  }

  @override
  String launchMemoryWarningOver(int max, int available) {
    return 'A $max MB heap leaves little room for the system ($available MB available).';
  }

  @override
  String launchMemoryWarningSystem(int total, int max) {
    return 'This machine has $total MB of RAM, so the heap is capped at $max MB. Heavy modpacks may not fit.';
  }

  @override
  String get launchAnyway => 'Launch anyway';

  @override
  String launchLog(String path) {
    return 'Log: $path';
  }

  @override
  String get instanceCreated => 'Instance created.';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonCreate => 'Create';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonSave => 'Save';

  @override
  String get commonNext => 'Next';

  @override
  String get commonBack => 'Back';

  @override
  String get downloadTitle => 'Download';

  @override
  String get downloadSubtitle =>
      'Versions, mods, packs, resource packs, and shaders.';

  @override
  String get sourceLabel => 'Source';

  @override
  String get tabVersions => 'Game versions';

  @override
  String get versionListTitle => 'Minecraft versions';

  @override
  String get versionSearchHint => 'Search versions';

  @override
  String get versionIncludeSnapshots => 'Include snapshots';

  @override
  String get versionUse => 'Use this version';

  @override
  String get versionLoadFailed => 'Could not load versions.';

  @override
  String get versionLoading => 'Loading versions…';

  @override
  String get versionEmpty => 'No versions match.';

  @override
  String get tabMods => 'Mods';

  @override
  String get tabPacks => 'Modpacks';

  @override
  String get tabResourcePacks => 'Resource packs';

  @override
  String get tabShaders => 'Shaders';

  @override
  String get sourceModrinth => 'Modrinth';

  @override
  String get sourceCurseForge => 'CurseForge';

  @override
  String get sourceCurseForgePending =>
      'CurseForge is unavailable until API access is configured; use Modrinth for now.';

  @override
  String get providerNotWired =>
      'Provider wiring is next; this is the UI shell.';

  @override
  String get loaderInstallTitle => 'Install Forge / NeoForge';

  @override
  String get loaderKindLabel => 'Loader';

  @override
  String get loaderGameVersionLabel => 'Game version';

  @override
  String get loaderVersionLabel => 'Loader version';

  @override
  String get loaderInstallerLabel => 'Installer jar';

  @override
  String get loaderChooseInstaller => 'Choose installer';

  @override
  String get loaderInstallerAuto => 'Download automatically (official Maven)';

  @override
  String get loaderInstallerAutoHint =>
      'Leave empty to fetch the official installer; choose a file only for offline installs.';

  @override
  String get loaderInstallAction => 'Download and commit';

  @override
  String get loaderInstalling => 'Downloading and committing…';

  @override
  String get loaderInstallDone =>
      'Loader files downloaded, version JSON written, and processors completed.';

  @override
  String get loaderInstallFailed => 'Loader install failed.';

  @override
  String loaderJavaRequired(String loader) {
    return '$loader requires Java to install: some processors are not implemented natively yet. Install or select a Java runtime in Java settings first.';
  }

  @override
  String get loaderShareFiles => 'Share loader files';

  @override
  String get loaderShareFilesHint =>
      'Reuses one libraries copy in the game folder for every instance of this loader build; the merged launch profile always stays in this instance. Untick to keep the libraries inside this instance.';

  @override
  String get loaderPureJava => 'Use the official installer (pure Java)';

  @override
  String get loaderPureJavaHint =>
      'The Forge/NeoForge installer handles downloads and processors; works with 1.12.2 and newer installers.';

  @override
  String get loaderInstallMode => 'Install method';

  @override
  String get loaderStandardJava => 'Standard Java flow (launcher-native)';

  @override
  String get loaderStandardJavaHint =>
      'The launcher builds the plan and runs covered processors natively; steps that still need Java use the selected runtime. Choose this for 1.7.10 and older installers.';

  @override
  String get loaderJavaInstallUnsupported =>
      'This installer has no client CLI (Forge 1.7.10 and older), so pure Java mode cannot drive it. Choose \"Standard Java flow (launcher-native)\" instead.';

  @override
  String get searchDownload => 'Search resources';

  @override
  String get downloadSearchAction => 'Search';

  @override
  String get downloadSearchEmpty => 'No compatible projects found.';

  @override
  String get downloadSearchError => 'Search failed';

  @override
  String get downloadInstall => 'Install';

  @override
  String get downloadInstalled => 'Installed';

  @override
  String get downloadSelectVersion => 'Select version';

  @override
  String get downloadInstallTarget => 'Install to';

  @override
  String get downloadTargetExisting => 'An existing instance';

  @override
  String get downloadTargetNew => 'A new instance';

  @override
  String get downloadTargetDirectory => 'A custom folder';

  @override
  String get downloadTargetNewHint =>
      'A new instance matching the selected game version and loader is created when you install.';

  @override
  String get downloadTargetDirectoryHint =>
      'Choose a folder; the download is written to the matching content subfolder.';

  @override
  String get downloadDirectoryNotSelected => 'No folder chosen yet.';

  @override
  String get downloadVersionFacetsHint =>
      'Select a game version and loader first; compatible downloads are listed here.';

  @override
  String get downloadInstallSelected => 'Install selected version';

  @override
  String get downloadInstalling => 'Installing…';

  @override
  String downloadSelectedVersion(String version) {
    return 'Selected: $version';
  }

  @override
  String get downloadVersionPick => 'Pick a version below to install.';

  @override
  String get downloadVersionIncompatible =>
      'This version does not match the target instance. Switch instances or pick another build.';

  @override
  String get downloadNoVersions => 'No compatible versions.';

  @override
  String downloadResult(String status) {
    return 'Result: $status';
  }

  @override
  String downloadQueued(String name) {
    return '“$name” queued. Track it in Tasks or the queue strip below.';
  }

  @override
  String downloadFinished(String name) {
    return '“$name” finished downloading.';
  }

  @override
  String downloadFailed(String name) {
    return '“$name” failed to download.';
  }

  @override
  String downloadCancelled(String name) {
    return '“$name” download cancelled.';
  }

  @override
  String downloadQueueActive(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count downloads in progress',
      one: '1 download in progress',
    );
    return '$_temp0';
  }

  @override
  String downloadQueueProgress(String done, String total) {
    return '$done / $total';
  }

  @override
  String get downloadQueueOpen => 'View tasks';

  @override
  String get downloadRootLabel => 'Install folder';

  @override
  String get commonClose => 'Close';

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get versionStable => 'Stable';

  @override
  String get versionSnapshot => 'Snapshot';

  @override
  String get accountsTitle => 'Accounts';

  @override
  String get accountsSubtitle =>
      'Microsoft, offline, and third-party authlib accounts.';

  @override
  String get currentAccount => 'Current account';

  @override
  String get addAccount => 'Add account';

  @override
  String get accountMicrosoftDesc =>
      'Sign in with your Microsoft account in the browser.';

  @override
  String get accountOfflineDesc => 'Local profile for single-player and LAN.';

  @override
  String get accountThirdPartyDesc => 'Yggdrasil via authlib-injector.';

  @override
  String get refresh => 'Refresh';

  @override
  String get logout => 'Sign out';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsSubtitle =>
      'Adjust appearance, launch behavior, and local data.';

  @override
  String get settingsGeneral => 'General';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsSectionLaunch => 'Launch';

  @override
  String get settingsAdvanced => 'Advanced';

  @override
  String get settingsAdvancedNote =>
      'Defaults for instances without their own overrides; per-instance overrides still win.';

  @override
  String get settingsSectionJavaMemory => 'Java & memory defaults';

  @override
  String get settingsAdvancedJavaMemory => 'Advanced launch defaults';

  @override
  String get settingsAdvancedJavaMemoryHint =>
      'Memory, GC and JVM arguments live in the Advanced section.';

  @override
  String get settingsSectionWindow => 'Game window';

  @override
  String get settingsWindowNote =>
      'Window mode is written as vanilla launch arguments (--width / --height / --fullscreen) and applies to versions that accept them. Maximized is approximated with the primary display\'s usable size.';

  @override
  String get settingsSectionBehavior => 'Launcher behavior';

  @override
  String get settingsHideAfterLaunch => 'Hide launcher after start';

  @override
  String get settingsHideAfterLaunchDesc =>
      'Hides this window once the game has started; reopen it from the tray icon.';

  @override
  String get settingsQuitAfterGameExit => 'Quit after the game exits';

  @override
  String get settingsQuitAfterGameExitDesc =>
      'Closes the launcher when that game process ends; running downloads and tasks stop with it.';

  @override
  String get settingsBehaviorNote =>
      'Applies to this desktop only. Game logs stay available from the instance menu (View logs) while the game runs.';

  @override
  String get settingsFocusMode => 'Focus mode';

  @override
  String get settingsFocusModeDesc =>
      'Blocks automatic sleep and screen locking while the game runs, and restores them on exit. Some desktop environments may not support it.';

  @override
  String get settingsWindowMode => 'Window mode';

  @override
  String get settingsWindowModeDesc =>
      'Maximized opens a window sized to the usable screen area; some versions may not strictly maximize it.';

  @override
  String get settingsWindowModeWindowed => 'Windowed';

  @override
  String get settingsWindowModeFullscreen => 'Fullscreen';

  @override
  String get settingsWindowModeMaximized => 'Maximized';

  @override
  String get settingsWindowSize => 'Window size';

  @override
  String get settingsWindowSizeDesc => 'Initial size of the game window.';

  @override
  String get settingsWindowSizeFullscreen =>
      'Ignored while starting fullscreen.';

  @override
  String get settingsWindowSizeMaximized =>
      'Set from the primary display\'s usable size when you choose maximized.';

  @override
  String get settingsSectionPerformance => 'Performance (Linux)';

  @override
  String get settingsPerformanceNote =>
      'Applied through a wrapper or environment variables. A custom wrapper or environment value with the same effect takes precedence; these switches do not change the download or compliance settings.';

  @override
  String get settingsGameMode => 'Feral GameMode';

  @override
  String get settingsGameModeDesc =>
      'Runs the game through gamemoderun when GameMode is installed.';

  @override
  String get settingsMangoHud => 'MangoHud';

  @override
  String get settingsMangoHudDesc =>
      'Runs the game through the mangohud wrapper (install it first) and also sets MANGOHUD=1 for Vulkan layers.';

  @override
  String get settingsZink => 'Zink';

  @override
  String get settingsZinkDesc =>
      'Requests the Zink OpenGL-on-Vulkan driver through the environment.';

  @override
  String get settingsSectionAdvancedNative =>
      'Advanced native libraries (developer)';

  @override
  String get settingsNativeWarning =>
      'Only affects the local game launch and is unrelated to the download/compliance developer mode. Set these paths only when you know the ABI of the library; a mismatched GLFW, OpenAL or SDL build can crash the game before the main menu.';

  @override
  String get settingsDeveloperMode => 'Enable native library overrides';

  @override
  String get settingsDeveloperModeDesc =>
      'Runs only for the local game. Off keeps the stored paths but does not apply them.';

  @override
  String get settingsNativeGlfw => 'GLFW library';

  @override
  String get settingsNativeOpenAL => 'OpenAL library';

  @override
  String get settingsNativeSdl => 'SDL library';

  @override
  String get settingsNativePathHint => '/absolute/path/to/library.so';

  @override
  String get settingsNativePathInvalid => 'Enter an absolute file path.';

  @override
  String get settingsNativePickFile => 'Choose file';

  @override
  String get settingsNativePickerLabel => 'Native library';

  @override
  String get settingsShareLoaderFiles => 'Share loader files';

  @override
  String get settingsShareLoaderFilesDesc =>
      'Forge/NeoForge libraries and processor output are installed once in the game folder and reused by every instance of that loader build. Each instance keeps its merged launch profile in its own folder. Untick to keep the libraries inside each instance.';

  @override
  String get settingsShareGameAssets => 'Share game assets';

  @override
  String get settingsShareGameAssetsDesc =>
      'Minecraft assets and their index are installed once in the game folder and reused by every instance and modpack. Untick to keep a separate assets copy inside each instance. This is independent of sharing loader files.';

  @override
  String get settingsPreferPureJavaLoaderInstall =>
      'Prefer the official installer (pure Java)';

  @override
  String get settingsPreferPureJavaLoaderInstallDesc =>
      'The loader install dialog starts with \"Use the official installer (pure Java)\" selected; each install can still switch to the standard Java flow. Installers without a client CLI (Forge 1.7.10 and older) fall back automatically.';

  @override
  String get settingsBackupBeforeUpdate => 'Back up before updates';

  @override
  String get settingsBackupBeforeUpdateDesc =>
      'Copies the instance directory to .archoera/backups before installing or updating the game and loaders. A failed update is rolled back automatically, and the backup is deleted only after the rollback is verified. Turning this off means updates no longer create a rollback package.';

  @override
  String get settingsSectionGameArgs => 'Extra game arguments';

  @override
  String get settingsGameArgsNote =>
      'Appended after the vanilla arguments and split on spaces; leave empty for none.';

  @override
  String get settingsSectionCommands => 'Commands';

  @override
  String get settingsCommandsNote =>
      'Run once per launch unless an instance overrides them; empty fields run nothing.';

  @override
  String get settingsPreLoadCommand => 'Pre-load command';

  @override
  String get settingsPreLoadCommandDesc =>
      'Runs before the instance is prepared.';

  @override
  String get settingsPreLaunchCommand => 'Pre-launch command';

  @override
  String get settingsPreLaunchCommandDesc =>
      'Runs after preparation, immediately before Java starts. A failure aborts the launch.';

  @override
  String get settingsPostExitCommand => 'Post-exit command';

  @override
  String get settingsPostExitCommandDesc =>
      'Runs after the game exits. A failure is only logged.';

  @override
  String get settingsCommandEmptyHint => 'Leave empty to run nothing.';

  @override
  String get settingsCommandsHelp =>
      'Commands run as your user, without a shell, in the instance folder. \$INST_NAME, \$INST_ID, \$INST_DIR, \$INST_MC_DIR, \$INST_JAVA and \$INST_JAVA_ARGS (account secrets redacted) are available as environment variables. Do not put account tokens in commands.';

  @override
  String get settingsSectionProcess => 'Wrapper & environment';

  @override
  String get settingsProcessNote =>
      'Applied to the game process only. Wrapper commands run as your user; environment values are stored locally and never logged.';

  @override
  String get settingsWrapperCommand => 'Wrapper command';

  @override
  String get settingsWrapperCommandHint =>
      'e.g. gamemoderun, mangohud, prime-run';

  @override
  String get settingsWrapperCommandHelp =>
      'Prepended to the Java command; leave empty for none.';

  @override
  String get settingsEnvironment => 'Environment variables';

  @override
  String get settingsEnvironmentHint => 'KEY=VALUE';

  @override
  String get settingsEnvironmentHelp =>
      'One KEY=VALUE per line. Blank lines are ignored.';

  @override
  String get launchWrapperCommandTooLong =>
      'Wrapper commands may be at most 4096 characters.';

  @override
  String get launchCommandTooLong => 'Commands may be at most 4096 characters.';

  @override
  String get launchCommandInvalidCharacter =>
      'Commands cannot contain NUL or line breaks.';

  @override
  String launchCommandUnclosedQuote(String quote) {
    return 'Unclosed $quote quote.';
  }

  @override
  String launchEnvironmentMissingSeparator(int line) {
    return 'Line $line: enter KEY=VALUE.';
  }

  @override
  String launchEnvironmentInvalidKey(int line, String key) {
    return 'Line $line: \"$key\" is not a valid variable name.';
  }

  @override
  String launchEnvironmentDuplicateKey(int line, String key) {
    return 'Line $line: \"$key\" is already defined.';
  }

  @override
  String launchEnvironmentReservedKey(int line, String key) {
    return 'Line $line: \"$key\" cannot be set here.';
  }

  @override
  String launchEnvironmentTooMany(int count) {
    return 'At most $count environment variables are allowed.';
  }

  @override
  String launchEnvironmentInvalidValue(int line) {
    return 'Line $line: values must be at most 4096 characters and cannot contain NUL.';
  }

  @override
  String get settingsSectionTasks => 'Tasks & logs';

  @override
  String get settingsTasksNote =>
      'These preferences only affect the interface and are not written to settings.json.';

  @override
  String get settingsTaskHistory => 'Task history';

  @override
  String get settingsTaskHistoryDesc =>
      'How many finished tasks stay in the task center; running tasks are never pruned.';

  @override
  String get settingsLogLines => 'Default log lines';

  @override
  String get settingsLogLinesDesc =>
      'Tail size loaded when the log viewer opens.';

  @override
  String get settingsSectionNotifications => 'Notifications';

  @override
  String get settingsNotificationsNote =>
      'Desktop notifications use the system notification center, which can mute them separately.';

  @override
  String get settingsNotifyDesktop => 'Desktop notifications';

  @override
  String get settingsNotifyDesktopDesc =>
      'Notify on sign-in and similar events.';

  @override
  String get settingsNotifyDownloads => 'Download notifications';

  @override
  String get settingsNotifyDownloadsDesc =>
      'Notify when a background download finishes or fails.';

  @override
  String get settingsToastDuration => 'Toast duration';

  @override
  String get settingsToastDurationDesc =>
      'How long success/info toasts stay; errors stay longer.';

  @override
  String get settingsStorage => 'Storage';

  @override
  String get settingsDownload => 'Downloads';

  @override
  String get settingsDownloadSource => 'Source priority';

  @override
  String get settingsDownloadTuning => 'Concurrency and connections';

  @override
  String get settingsDownloadSourceDesc =>
      'Which host is tried first. The other side stays as a fallback.';

  @override
  String get settingsDownloadSourceAuto => 'Automatic';

  @override
  String get settingsDownloadSourceAutoDesc =>
      'Follows the detected region; mirrors are used when the official host is slow or blocked.';

  @override
  String get settingsDownloadSourceOfficial => 'Official first';

  @override
  String get settingsDownloadAutoResolvedMirror =>
      'Automatic · using mirrors now (mainland China)';

  @override
  String get settingsDownloadAutoResolvedOfficial =>
      'Automatic · using official hosts now';

  @override
  String get settingsDownloadAutoDetecting =>
      'Automatic · detecting the region…';

  @override
  String get settingsDownloadSourceMirror => 'Mirror first';

  @override
  String get settingsDownloadConcurrency => 'Parallel downloads';

  @override
  String get settingsDownloadConcurrencyDesc =>
      'Files (and large-file chunks) fetched at the same time, 1–64.';

  @override
  String get settingsDownloadPerHost => 'Connections per host';

  @override
  String get settingsDownloadPerHostDesc =>
      'Caps how many streams one host may use, 0 = unlimited.';

  @override
  String get settingsDownloadHighConcurrencyTitle =>
      'Enable very high concurrency?';

  @override
  String get settingsDownloadHighConcurrencyWarning =>
      'Unless you know what you are doing, do not do this: more than 32 streams sharply increases CPU, memory and network usage, and heavy chunking accelerates disk wear.';

  @override
  String get settingsDownloadHighConcurrencyContinue => 'Enable anyway';

  @override
  String settingsDownloadHighConcurrencyActive(int streams, int perHost) {
    return 'High concurrency enabled ($streams streams, $perHost per host): expect much higher resource usage and disk wear.';
  }

  @override
  String get settingsDownloadProxy => 'Download proxy';

  @override
  String get settingsDownloadRangeThreshold => 'Range threshold';

  @override
  String get settingsDownloadRangeThresholdDesc =>
      'Size above which a file is split into parallel chunks.';

  @override
  String get settingsRangeDisabled => 'Chunking off';

  @override
  String get settingsDownloadChunk => 'Chunk size';

  @override
  String get settingsDownloadChunkDesc => 'Size of one ranged request.';

  @override
  String get settingsLogRetentionFiles => 'Logs kept';

  @override
  String get settingsLogRetentionFilesDesc =>
      'Oldest logs are deleted first; the newest one is always kept.';

  @override
  String get settingsLogRetentionTotal => 'Log storage cap';

  @override
  String get settingsLogRetentionTotalDesc =>
      'Pruning also starts from the oldest log.';

  @override
  String get settingsDownloadProxySystem => 'Follow the system proxy';

  @override
  String get settingsDownloadProxyHint =>
      'http://host:port or socks5h://host:port. Leave empty to follow the system proxy.';

  @override
  String get settingsDownloadProxyInvalid =>
      'Enter an http(s) or socks5 proxy URL, e.g. http://127.0.0.1:7890.';

  @override
  String get settingsDownloadNote =>
      'Higher values finish faster on fast links but use more bandwidth and connections; lower them on metered or unstable networks.';

  @override
  String get settingsInstancesRoot => 'Instances folder';

  @override
  String get settingsInstanceRoots => 'Instance storage';

  @override
  String get settingsAddRoot => 'Add folder';

  @override
  String get settingsDefaultRoot => 'Default';

  @override
  String get settingsMakeDefault => 'Set as default';

  @override
  String get settingsRemoveRoot => 'Remove folder';

  @override
  String get settingsRootsUpdated => 'Instance folders updated.';

  @override
  String get settingsDataRoot => 'Application data';

  @override
  String get settingsOpenDataRoot => 'Open data folder';

  @override
  String get settingsOpenDataRootDesc =>
      'Show settings, logs and cached files.';

  @override
  String get settingsOpenInstanceRoot => 'Open default instances folder';

  @override
  String get settingsOpenInstanceRootDesc =>
      'Show the folder that holds your instances.';

  @override
  String get settingsOpenFailed => 'Could not open that folder.';

  @override
  String get settingsStartPage => 'Startup page';

  @override
  String get settingsStartPageDesc =>
      'Applied the next time the launcher starts.';

  @override
  String get startPageDashboard => 'Dashboard';

  @override
  String get startPageInstances => 'Instances';

  @override
  String get startPageDownload => 'Download';

  @override
  String get startPageAccounts => 'Accounts';

  @override
  String get startPageWiki => 'Wiki';

  @override
  String get startPageSettings => 'Settings';

  @override
  String get settingsChooseFolder => 'Choose folder';

  @override
  String get settingsSaved => 'Saved';

  @override
  String get settingsJava => 'Java';

  @override
  String get settingsJavaAuto => 'Auto select';

  @override
  String get settingsJavaAutoHint =>
      'Choose a Java runtime that matches the game version.';

  @override
  String get settingsJavaCurrent => 'Current Java';

  @override
  String get settingsJavaAutoValue => 'Automatic (per game version)';

  @override
  String get settingsJavaSelected => 'Java selection saved.';

  @override
  String get settingsMemory => 'Memory';

  @override
  String get settingsJvmArgs => 'JVM arguments';

  @override
  String get settingsRuntimeHint =>
      'Runtime options apply to the next launch and save automatically.';

  @override
  String get settingsMemoryMin => 'Minimum memory (MB)';

  @override
  String get settingsMemoryMax => 'Maximum memory (MB)';

  @override
  String get settingsJvmArgsHint => 'Optional, space-separated';

  @override
  String get settingsGc => 'Garbage collector';

  @override
  String get settingsGcAuto => 'Automatic';

  @override
  String get settingsGcG1 => 'G1GC';

  @override
  String get settingsGcZgc => 'ZGC (Java 21+)';

  @override
  String get settingsGcParallel => 'Parallel';

  @override
  String get settingsGcSerial => 'Serial';

  @override
  String get settingsGcShenandoah => 'Shenandoah';

  @override
  String get settingsGcEpsilon => 'Epsilon (testing)';

  @override
  String get settingsGameArgs => 'Additional game arguments';

  @override
  String get settingsGameArgsHint =>
      'Optional, appended after the version arguments';

  @override
  String get settingsMemoryInvalid =>
      'Memory must be 128–65536 MB and min ≤ max.';

  @override
  String get settingsAbout => 'About';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get settingsThemeSystem => 'Follow system';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsMotion => 'Reduce motion';

  @override
  String get settingsCloseToTray => 'Close to tray';

  @override
  String get settingsCloseToTrayDesc =>
      'Hide the main window in the system tray instead of quitting.';

  @override
  String get trayShow => 'Show window';

  @override
  String get trayQuit => 'Quit';

  @override
  String get settingsCleanPartials => 'Clean partial downloads';

  @override
  String get settingsCleanPartialsDesc =>
      'Removes `.part` files untouched for more than three days; active downloads are kept.';

  @override
  String get settingsCleanPartialsBody =>
      'Every partial download untouched for more than three days is deleted from the instance folders. This cannot be undone.';

  @override
  String settingsCleanPartialsDone(int count, String size) {
    return 'Deleted $count partial files, freed $size.';
  }

  @override
  String get settingsCleanPartialsNone => 'No stale partial downloads found.';

  @override
  String get settingsUnusedDependencies => 'Clean unused dependencies';

  @override
  String get settingsUnusedDependenciesDesc =>
      'Scans shared game roots for libraries and asset files that no instance references.';

  @override
  String get settingsUnusedDependenciesScanning => 'Scanning…';

  @override
  String get settingsUnusedDependenciesTitle => 'Unused dependencies';

  @override
  String get settingsUnusedDependenciesNote =>
      'Only files no version profile references are listed. Instance folders, version profiles and other launchers\' data are never touched. Deletion cannot be undone.';

  @override
  String get settingsUnusedLibraries => 'Shared libraries';

  @override
  String get settingsUnusedAssets => 'Asset files';

  @override
  String settingsUnusedInstances(int count) {
    return '$count instances';
  }

  @override
  String get settingsUnusedSkipMissing => 'Root missing; skipped.';

  @override
  String get settingsUnusedSkipNoInstances => 'No instances found; skipped.';

  @override
  String get settingsUnusedSkipProfile =>
      'A version profile is unreadable; skipped to stay safe.';

  @override
  String get settingsUnusedSkipLimit => 'Scan budget reached; skipped.';

  @override
  String get settingsUnusedAssetsSkipped =>
      'Assets skipped: a local asset index is unreadable.';

  @override
  String get settingsUnusedConfirmTitle => 'Confirm deletion';

  @override
  String settingsUnusedConfirmBody(int count, String size) {
    return 'Permanently delete $count files and free $size? This cannot be undone.';
  }

  @override
  String settingsUnusedConfirmHint(String word) {
    return 'Type \"$word\" to confirm';
  }

  @override
  String get settingsUnusedConfirmWord => 'DELETE';

  @override
  String get settingsUnusedNone => 'No unused dependencies found.';

  @override
  String get settingsUnusedScanLimit =>
      'The scan hit its entry budget; nothing was deleted.';

  @override
  String settingsUnusedDone(int count, String size) {
    return 'Deleted $count files, freed $size.';
  }

  @override
  String get settingsUnusedDeleteFailed =>
      'Deletion finished with errors; some files could not be removed.';

  @override
  String get settingsMotionDesc =>
      'Limit page transitions and background effects.';

  @override
  String get settingsDiagnostics => 'Diagnostics';

  @override
  String get settingsDiagnosticsDesc =>
      'Logs, module versions, and crash reports.';

  @override
  String get settingsVersion => 'Version';

  @override
  String get settingsLicense => 'License';

  @override
  String get settingsSource => 'Source code';

  @override
  String get javaStatusTitle => 'Java';

  @override
  String get javaStatusIdle => 'Idle';

  @override
  String get javaStatusScanning => 'Scanning';

  @override
  String get javaStatusReady => 'Ready';

  @override
  String get javaStatusUnavailable => 'Unavailable';

  @override
  String get javaStatusIdleHint =>
      'Scan your system for installed Java runtimes.';

  @override
  String get javaStatusScanningHint => 'Calling java.scan…';

  @override
  String javaStatusProgress(int done, int total) {
    return 'Progress: $done/$total';
  }

  @override
  String get javaStatusUnavailableHint =>
      'Java scanning is unavailable. The business module may not be built yet.';

  @override
  String get javaStatusScan => 'Scan Java';

  @override
  String get javaInstallAction => 'Install Java';

  @override
  String get javaInstallPageSubtitle =>
      'Choose a JDK distribution, version and install location.';

  @override
  String get javaInstallProviderLabel => 'Distribution';

  @override
  String get javaInstallMajorLabel => 'Java version';

  @override
  String get javaInstallVersionsLabel => 'Available builds';

  @override
  String get javaInstallSecurityHint =>
      'Only the latest patch of each major is recommended; historical builds may contain known CVEs.';

  @override
  String get javaInstallOutdated => 'Historical';

  @override
  String get javaInstallOutdatedSelected =>
      'This build is not the latest patch and may contain known CVEs.';

  @override
  String get javaInstallAllowOutdated => 'Allow historical builds';

  @override
  String get javaInstallAllowOutdatedHint =>
      'Only enable when you need this exact build.';

  @override
  String get javaInstallCveTitle => 'Security advisories';

  @override
  String get javaInstallCveChecking => 'Checking NVD/OSV for known CVEs…';

  @override
  String get javaInstallCveNone => 'No known CVEs affect this build.';

  @override
  String get javaInstallCveUnavailable =>
      'CVE data is unavailable; this build was not checked.';

  @override
  String javaInstallCveCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count known CVEs affect this build.',
      one: '1 known CVE affects this build.',
    );
    return '$_temp0';
  }

  @override
  String get javaInstallCveAcknowledge =>
      'I understand this build has known CVEs';

  @override
  String get javaInstallCveAcknowledgeHint =>
      'Install stays disabled until you acknowledge the advisories.';

  @override
  String javaInstallCveScore(String score) {
    return 'CVSS $score';
  }

  @override
  String get javaInstallCveOpen => 'Open advisory';

  @override
  String get javaInstallLatestOnly =>
      'This vendor publishes only the latest build of each major.';

  @override
  String javaInstallPlatform(String os, String arch, String archive) {
    return '$os · $arch · $archive';
  }

  @override
  String get javaInstallTargetPlatform => 'Target platform';

  @override
  String javaInstallCurrentDevice(String os, String arch) {
    return 'Current device: $os · $arch';
  }

  @override
  String get javaInstallPlatformBadge => 'Incompatible';

  @override
  String get javaInstallPlatformIncompatible =>
      'This JDK targets a different platform and cannot run on this device.';

  @override
  String get javaInstallPlatformIncompatibleHint =>
      'You can still download and keep it for another machine.';

  @override
  String get javaInstallRiskTitle => 'Confirm installation risk';

  @override
  String javaInstallRiskPlatform(
    String targetOs,
    String targetArch,
    String hostOs,
    String hostArch,
  ) {
    return 'Target platform $targetOs · $targetArch does not match this device ($hostOs · $hostArch). The installed JDK cannot run here.';
  }

  @override
  String javaInstallRiskCve(int count, String ids) {
    return '$count known CVE(s) affect this build:\n$ids';
  }

  @override
  String get javaInstallRiskAction => 'Install anyway';

  @override
  String javaInstallForeignResult(String os, String arch) {
    return 'Downloaded for $os · $arch; it cannot run on this device.';
  }

  @override
  String get javaInstallIncompatibleUse =>
      'This JDK targets another platform and cannot be selected on this device.';

  @override
  String get javaInstallRecommended => 'Recommended';

  @override
  String get javaInstallLts => 'LTS';

  @override
  String javaInstallArchiveMeta(String archive, String size) {
    return '$archive · $size';
  }

  @override
  String get javaInstallLoadFailed => 'Could not load the JDK catalogue.';

  @override
  String get javaInstallFailed => 'Installation failed.';

  @override
  String get javaInstallMajorsFailed => 'Could not load Java versions.';

  @override
  String get javaInstallVersionsFailed => 'Could not load builds.';

  @override
  String get javaInstallEmptyVersions => 'No builds are available for this OS.';

  @override
  String get javaInstallEmptyVersionsHint =>
      'Try another distribution or Java version.';

  @override
  String get javaInstallDirectory => 'Install directory';

  @override
  String get javaInstallDirectoryHint =>
      'The JDK is written directly into this folder. It must be empty or not exist yet.';

  @override
  String get javaInstallDefaultDirectory => 'Default location';

  @override
  String get javaInstallCustomDirectory => 'Custom location';

  @override
  String get javaInstallChooseDirectory => 'Choose folder';

  @override
  String get javaInstallUseDefault => 'Use default';

  @override
  String get javaInstallStart => 'Install JDK';

  @override
  String get javaInstallDownloadOnlyAction => 'Download archive';

  @override
  String get javaInstallInstalling => 'Installing…';

  @override
  String get javaInstallDownloading => 'Downloading the JDK archive…';

  @override
  String get javaInstallExtracting => 'Extracting the verified archive…';

  @override
  String get javaInstallCancelling => 'Cancelling…';

  @override
  String get javaInstallCancelled => 'Installation cancelled.';

  @override
  String javaInstallSuccess(String version) {
    return 'Java $version installed.';
  }

  @override
  String get javaInstallUseRuntime => 'Use this Java';

  @override
  String get javaInstallBackToJava => 'Back to Java';

  @override
  String get javaInstallSelected => 'Java runtime selected.';

  @override
  String get javaInstallDirectoryRequired =>
      'Choose an install directory first.';

  @override
  String get javaInstallVersionRequired => 'Choose a build first.';

  @override
  String get javaInstallProvidersEmpty => 'No JDK vendors are registered.';

  @override
  String get javaInstallExtractOptions => 'Archive handling';

  @override
  String get javaInstallAutoExtract => 'Extract automatically';

  @override
  String get javaInstallAutoExtractHint =>
      'Extract into the install directory; when off, only the archive is downloaded next to it.';

  @override
  String get javaInstallAutoDelete => 'Delete the archive after extraction';

  @override
  String get javaInstallAutoDeleteHint =>
      'When off, the tar.gz/zip is kept next to the install directory.';

  @override
  String get javaInstallArchiveOnly => 'Archive downloaded, not extracted.';

  @override
  String javaInstallArchiveKept(String path) {
    return 'Archive kept: $path';
  }

  @override
  String get javaStatusSelect => 'Use this Java';

  @override
  String javaStatusCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Java runtimes found',
      one: '1 Java runtime found',
      zero: 'No Java runtimes found',
    );
    return '$_temp0';
  }

  @override
  String javaStatusMeta(String version, String arch) {
    return '$version · $arch';
  }

  @override
  String javaStatusScanFailed(String message) {
    return 'Scan failed: $message';
  }

  @override
  String get javaStatusEmptyHint =>
      'Install a JDK or set JAVA_HOME, then scan again.';

  @override
  String get javaStatusNoResultsTitle => 'No Java found';

  @override
  String get javaStatusNoResultsHint =>
      'Java was not found in the default locations. Search a folder or select the java executable.';

  @override
  String get javaStatusSearchFolder => 'Search a folder';

  @override
  String get javaStatusSelectExecutable => 'Select java executable';

  @override
  String get javaStatusAddFolder => 'Add folder';

  @override
  String get javaStatusStillNotFound =>
      'Still not found — select the java executable.';

  @override
  String javaStatusNoValidExecutable(String path) {
    return 'No valid Java at this path: $path';
  }

  @override
  String get javaStatusNoValidExecutableHint =>
      'Choose the bin/java file inside a JDK (bin\\java.exe on Windows).';

  @override
  String get javaStatusCustomPaths => 'Custom paths';

  @override
  String javaStatusRemovePath(String path) {
    return 'Remove $path';
  }

  @override
  String get homeFootnote =>
      'ArchoeraCX is an independent launcher and is not an official Minecraft product. Minecraft is a trademark of Mojang Synergies AB.';

  @override
  String javaStatusViewAll(int count) {
    return 'View all $count';
  }

  @override
  String javaStatusAllTitle(int count) {
    return 'Java runtimes ($count)';
  }

  @override
  String get close => 'Close';

  @override
  String get javaStatusSelectJdkHome => 'Select JDK home';

  @override
  String get accountMicrosoftTitle => 'Microsoft sign-in';

  @override
  String get accountDeviceCodeTitle => 'Enter this code';

  @override
  String accountDeviceCodeHint(String uri) {
    return 'Open $uri in a browser and enter the code below.';
  }

  @override
  String get accountDeviceCodeWaiting => 'Waiting for Microsoft authorization…';

  @override
  String get accountDeviceCodeCopied => 'Code copied.';

  @override
  String accountDeviceCodeExpires(int minutes) {
    return 'The code expires in about $minutes minutes.';
  }

  @override
  String get accountBrowserSignInHint =>
      'Your browser has been opened. Sign in with your Microsoft account to continue.';

  @override
  String get accountBrowserWaitingCallback =>
      'Waiting for the browser callback…';

  @override
  String get accountOpenBrowser => 'Open browser';

  @override
  String get accountBrowserOpenFailed =>
      'Could not open the browser automatically. Open the link below manually.';

  @override
  String get accountAddOffline => 'Add offline account';

  @override
  String get accountOfflineNameLabel => 'Player name';

  @override
  String get accountOfflineNameHint => '3–16 characters';

  @override
  String get accountRemove => 'Remove account';

  @override
  String accountRemoveConfirm(String name) {
    return 'Remove “$name”? The game files are not deleted.';
  }

  @override
  String get accountRefresh => 'Refresh session';

  @override
  String get accountNoAccounts =>
      'No accounts yet. Add a Microsoft or other account to launch the game.';

  @override
  String accountLoginFailed(String message) {
    return 'Sign-in failed: $message';
  }

  @override
  String get accountWaitingAuthorization => 'Waiting for authorization';

  @override
  String get accountSignIn => 'Sign in';

  @override
  String get accountCancelSignIn => 'Cancel sign-in';

  @override
  String get accountSessionRefreshed => 'Session refreshed.';

  @override
  String get accountRemoved => 'Account removed.';

  @override
  String get accountRemovedVaultWarning =>
      'Account removed, but its stored credential could not be cleared. Signing in again will replace it.';

  @override
  String get accountRemoveFailed => 'Could not remove the account.';

  @override
  String get credentialVaultUnavailable =>
      'The credential vault is unavailable. Check the system keyring (Secret Service / libsecret), then sign in again.';

  @override
  String get accountSelected => 'Current account changed.';

  @override
  String get commonCopy => 'Copy';

  @override
  String get commonAdd => 'Add';

  @override
  String get instanceSelected => 'Selected';

  @override
  String get loaderVanilla => 'Vanilla';

  @override
  String get loaderFabric => 'Fabric';

  @override
  String get loaderQuilt => 'Quilt';

  @override
  String get loaderForge => 'Forge';

  @override
  String get loaderNeoForge => 'NeoForge';

  @override
  String loaderVersionValue(String loader, String version) {
    return '$loader $version';
  }

  @override
  String get accountMicrosoft => 'Microsoft';

  @override
  String get accountAuthlib => 'Third-party';

  @override
  String get settingsDiagnosticsOpen => 'Open';

  @override
  String get settingsLanguageSystem => 'Follow system';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsLanguageChinese => '简体中文';

  @override
  String get settingsLanguageChanged => 'Language changed.';

  @override
  String get resourceVersionRelease => 'Release';

  @override
  String get resourceVersionBeta => 'Beta';

  @override
  String get resourceVersionAlpha => 'Alpha';

  @override
  String get javaStatusUnknownVersion => 'Unknown';

  @override
  String instanceCreateSummary(String loader, String version) {
    return '$loader · Minecraft $version';
  }

  @override
  String resourceTargetGame(String version) {
    return 'Minecraft $version';
  }

  @override
  String resourceTargetGameLoader(String version, String loader) {
    return 'Minecraft $version · $loader';
  }

  @override
  String resourceTargetShader(String version) {
    return 'Minecraft $version · Iris';
  }

  @override
  String instancesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count instances',
      one: '1 instance',
      zero: 'No instances',
    );
    return '$_temp0';
  }

  @override
  String instancesLoadFailed(String message) {
    return 'Could not load instances: $message';
  }

  @override
  String accountsLoadFailed(String message) {
    return 'Could not load accounts: $message';
  }

  @override
  String get downloadGlobalTarget => 'All versions · all loaders';

  @override
  String get instanceManage => 'Manage';

  @override
  String get instanceManageLoader => 'Install / update loader';

  @override
  String get instanceManageMods => 'Manage mods';

  @override
  String get instanceOpenFolder => 'Open instance folder';

  @override
  String get instanceOverridesBadge => 'Overrides global settings';

  @override
  String get instanceModsTitle => 'Installed mods';

  @override
  String get instanceModsEmpty => 'No mods in this instance.';

  @override
  String instanceModsLoadFailed(String message) {
    return 'Could not load mods: $message';
  }

  @override
  String get instanceModDelete => 'Delete mod';

  @override
  String instanceModDeleteConfirm(String name) {
    return 'Delete “$name”? This removes the mod file.';
  }

  @override
  String get instanceModDisabled => 'Disabled';

  @override
  String get instanceModsToggleFailed => 'Could not update the mod.';

  @override
  String get instanceModsRemoveFailed => 'Could not remove the mod.';

  @override
  String get accountDefaultSkin => 'Default appearance';

  @override
  String get settingsMemorySystem => 'System memory';

  @override
  String get settingsMemoryTotal => 'Total';

  @override
  String get settingsMemoryAvailable => 'Available';

  @override
  String get settingsMemoryEstimated => 'After launch';

  @override
  String get settingsMemoryUnavailable => 'Unavailable';

  @override
  String get settingsMemoryOverAvailable =>
      'Estimated usage exceeds available memory.';

  @override
  String get settingsMemoryAuto => 'Automatic memory';

  @override
  String get settingsMemoryAutoDesc =>
      'Picks the heap from the game version, loader, enabled mods and installed RAM.';

  @override
  String get settingsMemoryAutoHint =>
      'Each instance gets the heap it needs; the manual numbers above are kept but no longer applied.';

  @override
  String get settingsGameOptimization => 'Game optimization';

  @override
  String get settingsGameOptimizationDesc =>
      'Adds tuned G1 flags and prefers the dedicated GPU when starting the game.';

  @override
  String downloadResults(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count results',
      one: '1 result',
      zero: 'No results',
    );
    return '$_temp0';
  }

  @override
  String get downloadSort => 'Sort';

  @override
  String get downloadSortRelevance => 'Relevance';

  @override
  String get downloadSortDownloads => 'Downloads';

  @override
  String get downloadSortFollows => 'Follows';

  @override
  String get downloadSortNewest => 'Newest';

  @override
  String get downloadSortUpdated => 'Recently updated';

  @override
  String get downloadScreenshots => 'Screenshots';

  @override
  String downloadDependencies(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dependencies',
      one: '1 dependency',
      zero: 'No dependencies',
    );
    return '$_temp0';
  }

  @override
  String get downloadLoadMore => 'Load more';

  @override
  String get downloadImagePreview => 'Image preview';

  @override
  String downloadByAuthor(Object author) {
    return 'by $author';
  }

  @override
  String get loaderVersionSelect => 'Select loader version';

  @override
  String get loaderVersionSearch => 'Search versions';

  @override
  String get loaderVersionLatest => 'Latest';

  @override
  String get loaderVersionRecommended => 'Recommended';

  @override
  String get loaderVersionBeta => 'Beta';

  @override
  String get loaderVersionLoadFailed => 'Could not load loader versions.';

  @override
  String get loaderVersionEmpty =>
      'No loader versions were found for this game version.';

  @override
  String get downloadDescription => 'Description';

  @override
  String get downloadProjectLoadFailed => 'Could not load project details.';

  @override
  String get instanceInstallGame => 'Download game files';

  @override
  String get instanceInstallGameTitle => 'Install game files';

  @override
  String get instanceInstallGameHint =>
      'Downloads the vanilla client, libraries and assets, then writes the version JSON used by launch.';

  @override
  String get instanceInstallGameRunning => 'Downloading game files…';

  @override
  String get instanceInstallGameDone => 'Game files are ready.';

  @override
  String get instanceInstallGameFailed => 'Game file installation failed.';

  @override
  String get commonRetry => 'Retry';

  @override
  String get taskCenterTitle => 'Tasks';

  @override
  String get taskCenterEmpty => 'No active tasks.';

  @override
  String taskCenterActive(Object count) {
    return '$count active';
  }

  @override
  String get taskCenterCompleted => 'Done';

  @override
  String get taskCenterFailed => 'Failed';

  @override
  String get taskCenterCancelled => 'Cancelled';

  @override
  String get taskCenterCancel => 'Cancel';

  @override
  String get taskCenterClear => 'Clear completed';

  @override
  String get taskCenterDownload => 'Download';

  @override
  String get taskCenterLoader => 'Loader';

  @override
  String get taskCenterModpack => 'Modpack';

  @override
  String get taskCenterInstanceDuplicate => 'Duplicate instance';

  @override
  String get taskCenterGameFiles => 'Game files';

  @override
  String get taskCenterPreparingGameFiles => 'Preparing game files';

  @override
  String get taskCenterReadingVersionInfo => 'Reading version information…';

  @override
  String get taskCenterJavaScan => 'Java scan';

  @override
  String get taskCenterTask => 'Task';

  @override
  String taskCenterSpeed(Object rate) {
    return '$rate/s';
  }

  @override
  String get taskCenterWorking => 'Working';

  @override
  String get resourceNeedsLoader =>
      'Select a Fabric/Forge/NeoForge/Quilt instance before installing mods.';

  @override
  String get instanceVersionIsolation => 'Version isolation';

  @override
  String get instanceVersionIsolationHint =>
      'The game data lives in versions/<name>; libraries and assets are shared with the parent game folder.';

  @override
  String get accountPremiumRequired =>
      'Sign in with a Microsoft account that owns Minecraft first.';

  @override
  String get accountPremiumRequiredHint =>
      'A verified Microsoft account is required before adding or selecting other accounts.';

  @override
  String get downloadUnavailableTitle =>
      'Downloads are disabled in this region';

  @override
  String get downloadUnavailableMessage =>
      'Downloads are disabled by the local region policy for the detected mainland-China network. Add the required fields to the configuration file, then re-check. Existing local instances and launch features remain available.';

  @override
  String downloadConfigPath(Object path) {
    return 'Configuration file: $path';
  }

  @override
  String get downloadConfigFields =>
      'Required fields: developerMode=true, acceptRisk=true, downloadLevel=L2, acknowledgement=ENABLE-DOWNLOADS 1';

  @override
  String get downloadConfigReload => 'Re-check configuration';

  @override
  String get accountMicrosoftOnly =>
      'Only a verified Microsoft account is allowed in this region.';

  @override
  String get accountMicrosoftOnlyHint =>
      'This region only allows Microsoft-verified accounts. Offline and third-party accounts are disabled.';

  @override
  String get accountsSubtitleMicrosoftOnly =>
      'Microsoft-verified accounts only in this region.';

  @override
  String get accountNoAccountsMicrosoftOnly =>
      'Add a Microsoft account to get started.';

  @override
  String get launchOnlineNotReady =>
      'Online launch is not enabled in this build yet.';

  @override
  String get launchOnlineSessionExpired =>
      'Your Minecraft session expired. Sign in again.';

  @override
  String get launchMicrosoftAccountRequired =>
      'Select a Microsoft account to launch online.';

  @override
  String get launchOnlineNotConfigured =>
      'Online launch is not configured in this build.';

  @override
  String get accountVerifiedRequiredNotice =>
      'This launcher requires a verified Microsoft account to start a game. You can still download content and manage instance files, but offline/local accounts stay locked until a verified Minecraft account is present.';

  @override
  String get accountLoginSuccessNotificationTitle => 'ArchoeraCX signed in';

  @override
  String accountLoginSuccessNotificationBody(String account) {
    return 'Signed in as $account.';
  }

  @override
  String get settingsAppearanceNote =>
      'Theme, accent color and interface effects apply immediately.';

  @override
  String get settingsAppearanceLanguage => 'Language & region';

  @override
  String get settingsDensity => 'Interface density';

  @override
  String get settingsDensityDesc => 'Adjust control spacing and list height.';

  @override
  String get settingsDensityCompact => 'Compact';

  @override
  String get settingsDensityStandard => 'Standard';

  @override
  String get settingsDensityComfortable => 'Comfortable';

  @override
  String get settingsWindowDecor => 'Window decoration';

  @override
  String get settingsWindowDecorDesc =>
      'Borderless is the default; switch back to the native title bar or a separate custom title strip here.';

  @override
  String get settingsWindowDecorSystem => 'Native';

  @override
  String get settingsWindowDecorCaption => 'In-app title bar';

  @override
  String get settingsWindowDecorBorderless => 'Borderless';

  @override
  String get windowMinimize => 'Minimize';

  @override
  String get windowMaximize => 'Maximize';

  @override
  String get windowRestore => 'Restore';

  @override
  String get windowClose => 'Close window';

  @override
  String get settingsThemeMode => 'Color mode';

  @override
  String get settingsThemeModeDesc =>
      'Use light, dark, or match the operating system.';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsThemeAccent => 'Accent color';

  @override
  String get settingsThemeAccentDesc =>
      'Use the system accent, or pick a color for the launcher.';

  @override
  String get settingsThemeAccentSystem => 'System';

  @override
  String get settingsThemeAccentCustom => 'Custom';

  @override
  String get settingsThemeAccentCustomHint =>
      'Enter a hex color such as #4F7CFF.';

  @override
  String get settingsThemeAccentInvalid => 'Enter a valid hex color.';

  @override
  String get settingsGlobalTint => 'Global tint';

  @override
  String get settingsGlobalTintDesc =>
      'Shift panels and backgrounds slightly toward the accent color.';

  @override
  String get settingsSectionBackground => 'Background';

  @override
  String get settingsAppearanceStyle => 'Background style';

  @override
  String get settingsAppearanceStyleDesc =>
      'Use the flat theme canvas or a picture behind the launcher.';

  @override
  String get settingsAppearanceStyleSolid => 'Solid';

  @override
  String get settingsAppearanceStyleImage => 'Image';

  @override
  String get settingsBackgroundImage => 'Background image';

  @override
  String get settingsBackgroundImageDesc =>
      'PNG, JPEG, WebP or BMP. The file stays on this computer.';

  @override
  String get settingsBackgroundImageSelect => 'Choose image';

  @override
  String get settingsBackgroundImageReplace => 'Replace';

  @override
  String get settingsBackgroundImageClear => 'Remove background image';

  @override
  String get settingsBackgroundImageNoPath =>
      'Choose an image to activate the background. The solid theme stays active until then.';

  @override
  String get settingsBackgroundImageNote =>
      'Image backgrounds use dark text contrast, force dark mode and enable global tint so light text stays readable over the dimmed photo.';

  @override
  String get settingsBackgroundImagePicked => 'Background image updated.';

  @override
  String get settingsBackgroundImageCleared => 'Background image removed.';

  @override
  String get settingsBackgroundImageUnsupported =>
      'Choose a PNG, JPEG, WebP or BMP image.';

  @override
  String get settingsBackgroundImagePickFailed =>
      'Could not open the image picker.';

  @override
  String get settingsBackgroundBlur => 'Blur';

  @override
  String get settingsBackgroundBlurDesc =>
      'Soften the image so page content stays in focus.';

  @override
  String get settingsBackgroundDim => 'Dim';

  @override
  String get settingsBackgroundDimDesc =>
      'Darken the image; a stronger scrim keeps text readable.';

  @override
  String get settingsBackgroundDimAuto =>
      'The lower bound follows this image\'s brightness.';

  @override
  String get settingsBackgroundScale => 'Zoom';

  @override
  String get settingsBackgroundScaleDesc =>
      'Crop tighter around the centre of the image.';

  @override
  String get settingsThemeModeImageForced =>
      'Image backgrounds use dark colors so text stays readable.';

  @override
  String get settingsGlobalTintImageForced =>
      'Global tint is always on over a background image.';

  @override
  String get settingsResetAppearance => 'Reset appearance';

  @override
  String get settingsAppearanceResetDone => 'Appearance reset.';

  @override
  String get settingsAboutDesc =>
      'Version, runtime, licenses and community links.';

  @override
  String get settingsAboutTagline =>
      'Cross-platform Minecraft: Java Edition launcher';

  @override
  String get settingsAboutEnvironment => 'Environment';

  @override
  String get settingsAboutBuildInfo => 'Build';

  @override
  String get settingsAboutPlatform => 'Platform';

  @override
  String get settingsAboutRuntime => 'Runtime';

  @override
  String get settingsAboutCore => 'Native core';

  @override
  String get settingsAboutCoreUnknown => 'Not connected';

  @override
  String get settingsAboutCopyEnvironment => 'Copy environment';

  @override
  String get settingsAboutCopied => 'Environment copied to the clipboard.';

  @override
  String get settingsAboutCommunity => 'Community & support';

  @override
  String get settingsAboutRepository => 'Source code';

  @override
  String get settingsAboutIssues => 'Report an issue';

  @override
  String get settingsAboutThanks => 'Thanks';

  @override
  String get settingsCheckUpdate => 'Check for updates';

  @override
  String get settingsCheckUpdateDesc =>
      'Compares against the newest GitHub release (check only, no auto-install).';

  @override
  String get updateChecking => 'Checking for updates…';

  @override
  String updateUpToDate(String version) {
    return 'You are up to date ($version).';
  }

  @override
  String get updateAvailableTitle => 'Update available';

  @override
  String updateAvailableBody(String current, String latest) {
    return 'Current $current, latest $latest.';
  }

  @override
  String get updateOpenRelease => 'Open release page';

  @override
  String get updateCheckFailed => 'Could not check for updates.';

  @override
  String get updateCurrentVersion => 'Current version';

  @override
  String get settingsAboutThanksDesc =>
      'Open-source projects and services this build relies on.';

  @override
  String get settingsAboutLegal => 'Legal';

  @override
  String get settingsAboutPrivacy => 'Privacy policy';

  @override
  String get settingsAboutSecurity => 'Security policy';

  @override
  String get settingsAboutThirdParty => 'Third-party licenses';

  @override
  String get settingsAboutThirdPartyDesc =>
      'Open-source packages bundled with this build.';

  @override
  String get settingsAboutDisclaimer =>
      'INDEPENDENT LAUNCHER. NOT AN OFFICIAL MINECRAFT PRODUCT. MINECRAFT IS A TRADEMARK OF MOJANG SYNERGIES AB.';

  @override
  String get settingsAboutOpenFailed => 'Could not open the link.';

  @override
  String get instanceViewLogs => 'View logs';

  @override
  String get gameLogTitle => 'Game log';

  @override
  String get gameLogEmpty =>
      'No log yet. Launch this instance once and its output will appear here.';

  @override
  String get gameLogNoOutput => 'This log is empty.';

  @override
  String get gameLogLoadFailed => 'Could not read the game log.';

  @override
  String get gameLogRunning => 'Running';

  @override
  String get gameLogStopped => 'Stopped';

  @override
  String get gameLogFollow => 'Follow';

  @override
  String get gameLogFollowHint => 'Stream new lines while the game is running.';

  @override
  String get gameLogCopy => 'Copy all';

  @override
  String get gameLogCopied => 'Log copied to the clipboard.';

  @override
  String get gameLogFileLabel => 'Log file';

  @override
  String gameLogTruncated(int count) {
    return 'Showing the last $count lines.';
  }

  @override
  String get gameLogOpenFolder => 'Open log folder';

  @override
  String get gameLogOpenFolderFailed => 'Could not open the log folder.';

  @override
  String get gameLogClear => 'Clear old logs';

  @override
  String get gameLogClearTitle => 'Clear old launch logs?';

  @override
  String get gameLogClearBody =>
      'Every archived launch log of this instance is deleted; a running log is kept. This cannot be undone.';

  @override
  String gameLogClearDone(int count, String size) {
    return 'Deleted $count logs, freed $size.';
  }

  @override
  String get gameLogForceStop => 'Force stop';

  @override
  String get gameLogForceStopTitle => 'Force stop the game?';

  @override
  String gameLogForceStopBody(String name) {
    return '\"$name\" is running. Force stopping it ends the game immediately and any unsaved world progress is lost.';
  }

  @override
  String get gameLogForceStopContinue => 'Continue';

  @override
  String get gameLogForceStopAgainTitle => 'Terminate anyway?';

  @override
  String get gameLogForceStopAgainBody =>
      'This cannot be undone. The game process will be killed immediately.';

  @override
  String gameLogForceStopAgainBodyPid(int pid) {
    return 'This cannot be undone. Process $pid will be killed immediately.';
  }

  @override
  String get gameLogForceStopConfirm => 'Force stop';

  @override
  String get gameLogForceStopped => 'Game process terminated.';

  @override
  String get gameLogAlreadyStopped => 'The game had already stopped.';

  @override
  String get settingsClearLogs => 'Clear launch logs';

  @override
  String get settingsClearLogsDesc =>
      'Deletes archived launch logs of every instance; running logs are kept.';

  @override
  String get settingsClearLogsBody =>
      'Every archived launch log is deleted (running logs are kept). This cannot be undone.';

  @override
  String gameLogRetentionInfo(String size, int max) {
    return '$size of logs on disk; only the latest $max launches are kept.';
  }

  @override
  String get taskCenterLaunch => 'Launch';

  @override
  String taskCenterTaskWithTarget(String category, String target) {
    return '$category · $target';
  }

  @override
  String get navWiki => 'Wiki';

  @override
  String get navStats => 'Statistics';

  @override
  String get wikiSubtitle => 'Minecraft community news and machine load.';

  @override
  String get wikiSystemTitle => 'System load';

  @override
  String get wikiFeedTitle => 'Community';

  @override
  String get wikiFeedSubtitle => 'Official news, Java versions and wiki edits.';

  @override
  String get wikiRefresh => 'Refresh';

  @override
  String wikiUpdatedAt(String time) {
    return 'Updated $time';
  }

  @override
  String get wikiSourceNews => 'Official news';

  @override
  String get wikiSourceJava => 'Java versions';

  @override
  String get wikiSourceWiki => 'Wiki edits';

  @override
  String get wikiKindNews => 'News';

  @override
  String get wikiKindRelease => 'Release';

  @override
  String get wikiKindSnapshot => 'Snapshot';

  @override
  String get wikiKindEdit => 'Edit';

  @override
  String get wikiKindNew => 'New page';

  @override
  String get wikiFeedEmpty => 'Nothing to show right now.';

  @override
  String get wikiFeedFailed => 'Could not load the community feed';

  @override
  String get wikiStatusFailed => 'Could not read system load';

  @override
  String get wikiUnavailable => 'Unavailable';

  @override
  String get wikiCpuLabel => 'CPU';

  @override
  String get wikiMemoryLabel => 'Memory';

  @override
  String get wikiDiskLabel => 'Disk';

  @override
  String get wikiLauncherLabel => 'Launcher';

  @override
  String wikiCoresCount(int count) {
    return '$count threads';
  }

  @override
  String wikiLoadAverage(String value) {
    return 'load $value';
  }

  @override
  String wikiMemoryUsage(String used, String total) {
    return '$used / $total GB';
  }

  @override
  String wikiDiskFree(String free) {
    return '$free free';
  }

  @override
  String wikiUptime(String duration) {
    return 'up $duration';
  }

  @override
  String wikiSystemUptime(String duration) {
    return 'System up $duration';
  }

  @override
  String get wikiTimeJustNow => 'just now';

  @override
  String wikiTimeMinutesAgo(int count) {
    return '$count min ago';
  }

  @override
  String wikiTimeHoursAgo(int count) {
    return '$count h ago';
  }

  @override
  String wikiTimeDaysAgo(int count) {
    return '$count d ago';
  }

  @override
  String get wikiOpenLinkFailed => 'Could not open the link';

  @override
  String wikiSourceError(String error) {
    return 'Fetch failed: $error';
  }

  @override
  String get wikiRetry => 'Retry';

  @override
  String get wikiNoSourceData => 'No items from this source';

  @override
  String get wikiOpenInBrowser => 'Open in browser';

  @override
  String get javaSearchHint =>
      'Filter by version, vendor, architecture or path';

  @override
  String get javaSelectedBadge => 'In use';

  @override
  String get javaFilteredEmpty => 'No Java matches this filter.';

  @override
  String get back => 'Back';

  @override
  String get javaPageSubtitle =>
      'Every Java runtime found on this machine; pick the one used to launch games.';

  @override
  String get javaPageManage => 'Java runtimes';

  @override
  String get javaPageManageHint =>
      'Browse every scan result, add a folder or pick a java executable.';

  @override
  String get settingsSectionTheme => 'Theme';

  @override
  String get settingsSectionAccent => 'Accent';

  @override
  String get settingsSectionInterface => 'Interface';

  @override
  String get settingsThemeAccentSystemDesc => 'Use the desktop accent color.';

  @override
  String get settingsThemeAccentCustomDesc =>
      'Pick a single accent color for the launcher.';

  @override
  String get wikiSystemLive => 'Updates every 5 s';

  @override
  String get loaderPickerVanillaHint =>
      'No mod loader; the instance installs the vanilla game.';

  @override
  String loaderVersionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count builds',
      one: '1 build',
      zero: 'No builds',
    );
    return '$_temp0';
  }

  @override
  String get loaderVersionNoMatch => 'No builds match this search.';

  @override
  String get instanceSettingsTitle => 'Instance settings';

  @override
  String get instanceSettingsDesc => 'Blank fields follow the global settings.';

  @override
  String get instanceSettingsName => 'Instance name';

  @override
  String get instanceSettingsNameHint =>
      'Shown in the launcher; the game folder is not moved.';

  @override
  String get instanceSettingsNameRequired => 'Enter an instance name.';

  @override
  String get instanceSettingsNameTooLong =>
      'Instance names may be at most 80 characters.';

  @override
  String get instanceSettingsNameInvalid =>
      'Instance names cannot contain control characters.';

  @override
  String get instanceSettingsMemoryMin => 'Minimum memory (MB)';

  @override
  String get instanceSettingsMemoryMax => 'Maximum memory (MB)';

  @override
  String get instanceSettingsGc => 'Garbage collector';

  @override
  String get instanceSettingsJvmArgs => 'JVM arguments';

  @override
  String get instanceSettingsGameArgs => 'Game arguments';

  @override
  String get instanceSettingsWrapperOverride => 'Override wrapper command';

  @override
  String get instanceSettingsWrapperCommand => 'Wrapper command';

  @override
  String get instanceSettingsWrapperCommandHint =>
      'Leave empty to run the game without a wrapper.';

  @override
  String get instanceSettingsEnvironmentOverride =>
      'Override environment variables';

  @override
  String get instanceSettingsEnvironment => 'Environment variables';

  @override
  String get instanceSettingsEnvironmentHint => 'KEY=VALUE';

  @override
  String get instanceSettingsEnvironmentHelp =>
      'An empty list clears the global variables for this instance.';

  @override
  String get instanceSettingsPreLoadOverride => 'Override pre-load command';

  @override
  String get instanceSettingsPreLaunchOverride => 'Override pre-launch command';

  @override
  String get instanceSettingsPostExitOverride => 'Override post-exit command';

  @override
  String get instanceSettingsPreLoadCommand => 'Pre-load command';

  @override
  String get instanceSettingsPreLaunchCommand => 'Pre-launch command';

  @override
  String get instanceSettingsPostExitCommand => 'Post-exit command';

  @override
  String get instanceSettingsCommandEmptyHint => 'Empty disables the command.';

  @override
  String get instanceSettingsCommandsHelp =>
      'Runs as your user without a shell in the instance folder; \$INST_* variables are available. A failed pre-launch command aborts the launch; a failed post-exit command is only logged. Do not put account tokens in commands.';

  @override
  String get instanceSettingsAutoJoin => 'Auto-join';

  @override
  String get instanceSettingsAutoJoinDesc =>
      'Join a server or load a singleplayer world after the game starts.';

  @override
  String get instanceSettingsJoinServer => 'Server address';

  @override
  String get instanceSettingsJoinServerHint =>
      'host, host:port, [IPv6], or [IPv6]:port';

  @override
  String get instanceSettingsJoinWorld => 'Singleplayer world';

  @override
  String get instanceSettingsJoinWorldHint => 'World folder name';

  @override
  String get instanceSettingsAutoJoinNeedsTarget =>
      'Enter a server address or a singleplayer world.';

  @override
  String get instanceSettingsAutoJoinConflict =>
      'Choose either a server address or a singleplayer world, not both.';

  @override
  String get instanceSettingsInvalidWrapper =>
      'Wrapper commands may be at most 4096 characters.';

  @override
  String get instanceSettingsInvalidServerAddress =>
      'Enter host, host:port, [IPv6], or [IPv6]:port.';

  @override
  String get instanceSettingsInvalidWorldName =>
      'World names must be 1–128 characters without /, \\ or ...';

  @override
  String get instanceSettingsJava => 'Java executable';

  @override
  String get instanceSettingsJavaHint =>
      'Absolute path to the java binary; leave blank to follow the global selection.';

  @override
  String get instanceSettingsJavaPick => 'Choose a scanned Java runtime';

  @override
  String get instanceSettingsJavaFollowGlobal =>
      'Use the global Java selection';

  @override
  String get instanceSettingsJavaScanning => 'Scanning for Java runtimes…';

  @override
  String get instanceSettingsJavaScanFailed => 'Java scan failed; retry';

  @override
  String get instanceSettingsJavaNone => 'No Java runtime scanned yet';

  @override
  String get instanceSettingsJavaRescan => 'Rescan Java runtimes';

  @override
  String get instanceSettingsWindow => 'Game window';

  @override
  String get instanceSettingsWindowInherit => 'Follow global';

  @override
  String get instanceSettingsWindowFullscreen => 'Fullscreen';

  @override
  String get instanceSettingsWindowWindowed => 'Windowed';

  @override
  String get instanceSettingsWindowMaximized => 'Maximized';

  @override
  String get instanceSettingsPerformance => 'Performance';

  @override
  String get instanceSettingsPerformanceHint =>
      'Follow global, force on, or force off for this instance. Inherit keeps the global switch.';

  @override
  String get instanceSettingsGameMode => 'Feral GameMode';

  @override
  String get instanceSettingsMangoHud => 'MangoHud';

  @override
  String get instanceSettingsZink => 'Zink';

  @override
  String get instanceSettingsOverrideInherit => 'Follow global';

  @override
  String get instanceSettingsOverrideOn => 'On';

  @override
  String get instanceSettingsOverrideOff => 'Off';

  @override
  String get instanceSettingsWindowWidth => 'Window width';

  @override
  String get instanceSettingsWindowHeight => 'Window height';

  @override
  String get instanceSettingsFollowGlobal => 'Follow global';

  @override
  String get instanceSettingsSave => 'Save';

  @override
  String get instanceSettingsSaved => 'Instance settings saved.';

  @override
  String instanceSettingsFollowGlobalWith(String value) {
    return 'Follow global ($value)';
  }

  @override
  String instanceSettingsMemoryAuto(int mb) {
    return 'Automatic · $mb MB recommended';
  }

  @override
  String instanceSettingsMemoryLow(int recommended) {
    return 'Below the recommended $recommended MB; the game may stutter or crash.';
  }

  @override
  String get instanceSettingsReset => 'Reset to global';

  @override
  String get instanceSettingsResetBody =>
      'Clears every override so this instance follows the global settings again.';

  @override
  String get instanceSettingsResetDone => 'Reset to the global settings.';

  @override
  String get instanceOverridesMemory => 'memory';

  @override
  String get instanceOverridesGc => 'GC';

  @override
  String get instanceOverridesJvm => 'JVM args';

  @override
  String get instanceOverridesGameArgs => 'game args';

  @override
  String get instanceOverridesWrapper => 'wrapper';

  @override
  String get instanceOverridesEnvironment => 'environment';

  @override
  String get instanceOverridesAutoJoin => 'auto-join';

  @override
  String get instanceOverridesJava => 'Java';

  @override
  String get instanceOverridesWindow => 'window';

  @override
  String get instanceSettingsInvalidNumbers =>
      'Memory and window sizes must be whole numbers.';

  @override
  String get instanceSettingsInvalidRange =>
      'Memory must be 128–65536 MB with min ≤ max; the window must be 640–7680 × 480–4320.';

  @override
  String get instanceSettingsInvalidPath =>
      'Enter an absolute path to the Java executable.';

  @override
  String get instanceSettingsInvalidGc => 'Unsupported garbage collector.';

  @override
  String instanceSettingsSaveFailed(String message) {
    return 'Could not save instance settings: $message';
  }

  @override
  String get crashDialogTitle => 'The game exited unexpectedly';

  @override
  String crashDialogExitCode(int code) {
    return 'Exit code: $code';
  }

  @override
  String get crashDialogNoDetails =>
      'No specific cause matched. Open the launch log for the last error lines.';

  @override
  String get crashDialogShareHint =>
      'If you need help, send the error report file to the other party — not a photo or screenshot of this window.';

  @override
  String get crashDialogForceStopHint =>
      'If you terminated the game yourself, you can ignore this message.';

  @override
  String get crashDialogEvidence => 'Evidence';

  @override
  String get crashDialogCopy => 'Copy diagnosis';

  @override
  String get crashDialogCopied => 'Diagnosis copied.';

  @override
  String get crashDialogClose => 'Close';

  @override
  String get crashRuleJavaTooOldTitle => 'Java version is too old';

  @override
  String crashRuleJavaTooOldDetail(String needed, String current) {
    return 'The game needs Java $needed, but this launch used Java $current.';
  }

  @override
  String crashRuleJavaTooOldFix(String needed) {
    return 'Select Java $needed or newer for this instance in Settings → Java.';
  }

  @override
  String get crashRuleJavaTooNewTitle => 'Java version is too new';

  @override
  String get crashRuleJavaTooNewDetail =>
      'This old loader does not support the selected Java runtime.';

  @override
  String get crashRuleJavaTooNewFix =>
      'Use Java 8 for 1.12.2/1.16.5, Java 17 for 1.18–1.20.4, and Java 21 for newer versions.';

  @override
  String get crashRuleHeapTitle => 'Java memory is insufficient';

  @override
  String get crashRuleHeapDetail =>
      'The JVM could not reserve the configured heap or ran out of heap space.';

  @override
  String get crashRuleHeapFix =>
      'Close other programs, adjust the allocated memory, and make sure the selected Java is 64-bit.';

  @override
  String get crashRuleMixinTitle => 'Mixin injection failed';

  @override
  String crashRuleMixinDetail(String config) {
    return 'Mixin $config failed to apply. This usually means the mod does not match this Minecraft or loader version.';
  }

  @override
  String get crashRuleMixinFix =>
      'Update or remove the mod that owns this mixin; disable recently added mods to narrow it down.';

  @override
  String get crashRuleDependencyTitle => 'Missing mod dependency';

  @override
  String get crashRuleDependencyDetail =>
      'A mod requires another mod that is not installed or has an incompatible version.';

  @override
  String get crashRuleDependencyFix =>
      'Install the missing dependency version that matches this Minecraft and loader version.';

  @override
  String get crashRuleMainClassTitle =>
      'Game or loader installation is incomplete';

  @override
  String crashRuleMainClassDetail(String cls) {
    return 'The main class $cls could not be loaded.';
  }

  @override
  String get crashRuleMainClassFix =>
      'Reinstall the loader or run loader repair, then try again.';

  @override
  String get crashRuleGraphicsTitle => 'Graphics initialization failed';

  @override
  String get crashRuleGraphicsDetail =>
      'The game could not create a graphics window (OpenGL or Vulkan).';

  @override
  String get crashRuleGraphicsFix =>
      'Update the graphics driver, run on the dedicated GPU, and make sure the driver supports the game\'s rendering backend (OpenGL or Vulkan); avoid remote desktop or virtual machines.';

  @override
  String get crashRuleModTitle => 'A mod failed to start';

  @override
  String crashRuleModDetail(String mod, String stage) {
    return 'Mod $mod threw an error during the $stage stage.';
  }

  @override
  String get crashRuleModFix =>
      'Update or remove this mod; attach the crash report when reporting it to the author.';

  @override
  String get crashRuleFileLockedTitle =>
      'A game file is locked or not writable';

  @override
  String get crashRuleFileLockedDetail =>
      'A file was in use by another process or permission was denied.';

  @override
  String get crashRuleFileLockedFix =>
      'Close other launchers or instances, move the game out of OneDrive, and check folder permissions.';

  @override
  String get crashRuleDriverTitle => 'Graphics driver crashed';

  @override
  String crashRuleDriverDetail(String lib) {
    return 'The JVM crashed inside $lib.';
  }

  @override
  String get crashRuleDriverFix =>
      'Clean-install the graphics driver and disable overlays such as RTSS, Discord or Steam.';

  @override
  String get crashRuleNativeTitle => 'Native JVM crash';

  @override
  String crashRuleNativeDetail(String frame) {
    return 'The JVM crashed in native code: $frame.';
  }

  @override
  String get crashRuleNativeFix =>
      'Check the hs_err log, remove native mods or agents, and verify the Java runtime.';

  @override
  String get crashRuleReportTitle => 'The game reported a crash';

  @override
  String crashRuleReportDetail(String description) {
    return 'Crash report description: $description';
  }

  @override
  String get crashRuleReportFix =>
      'Check the crash report and mod list; disable recently added mods.';

  @override
  String get crashRuleUnknownTitle => 'The game exited unexpectedly';

  @override
  String crashRuleUnknownDetail(String code) {
    return 'No known signature matched the exit code $code.';
  }

  @override
  String get crashRuleUnknownFix =>
      'Open the launch log and crash report for the last error lines.';

  @override
  String get accountAddAuthlib => 'Third-party sign-in';

  @override
  String get accountAuthlibDesc =>
      'Sign in through a Yggdrasil server such as LittleSkin.';

  @override
  String get accountAuthTitle => 'Third-party sign-in';

  @override
  String get accountAuthServerPreset => 'Server';

  @override
  String get accountAuthCustomServer => 'Custom server';

  @override
  String get accountAuthServerUrl => 'Yggdrasil API URL';

  @override
  String get accountAuthTermsUrl => 'Terms URL';

  @override
  String get accountAuthTermsTitle => 'Third-party terms';

  @override
  String accountAuthTermsBody(String server) {
    return 'You are about to sign in to $server. Read and accept that server\'s terms and privacy policy before the launcher downloads authlib-injector or sends credentials.';
  }

  @override
  String get accountAuthOpenTerms => 'Open terms';

  @override
  String get accountAuthOpenTermsFirst => 'Open the terms before accepting.';

  @override
  String get accountAuthAcceptTerms =>
      'I have read and accept the server\'s terms and privacy policy';

  @override
  String get accountAuthUsername => 'Email or username';

  @override
  String get accountAuthPassword => 'Password';

  @override
  String get accountAuthLogin => 'Sign in';

  @override
  String get accountAuthImportLink => 'Import from authlib link';

  @override
  String get accountAuthImportFailed =>
      'The clipboard does not contain an authlib server link.';

  @override
  String get platformSearchHint => 'Search packs';

  @override
  String get platformLoadFailed => 'Could not load packs.';

  @override
  String get platformEmpty => 'No packs found.';

  @override
  String get platformEmptyHint =>
      'Try another keyword, or switch the platform.';

  @override
  String get platformVersionsEmpty => 'No installable versions.';

  @override
  String get platformInstall => 'Install';

  @override
  String get platformInstallUnsupported =>
      'This platform pack format is not supported by the installer.';

  @override
  String get platformInstallMetadataFailed =>
      'The platform returned incomplete pack metadata. Try again later or pick another version.';

  @override
  String get platformInstallNetworkFailed =>
      'Could not reach the platform or its download host. Try again, or use another pack/source.';

  @override
  String get platformDirectArchiveTitle => 'Install without a published hash?';

  @override
  String get platformDirectArchiveWarning =>
      'This platform publishes only a direct zip and no MD5/SHA digest. The installer will use HTTPS, validate every ZIP entry\'s CRC, and record the downloaded SHA-256. Continue?';

  @override
  String get platformDirectArchiveConfirm => 'Continue install';

  @override
  String get platformDirectArchiveBadge => 'direct zip · no official hash';

  @override
  String get accountAuthTermsRequired => 'Accept the third-party terms first.';

  @override
  String get accountAuthServerInvalid => 'Enter a valid https server URL.';

  @override
  String get accountAuthInvalidCredentials =>
      'The server rejected the username or password.';

  @override
  String get accountAuthNoProfile =>
      'This account has no Minecraft profile on the server.';

  @override
  String get accountAuthNetwork => 'Cannot reach the auth server.';

  @override
  String get accountAuthDownloadFailed =>
      'Could not download authlib-injector. Try again.';

  @override
  String get accountAuthTermsOpenFailed => 'Could not open the terms page.';

  @override
  String get elevationTitle => 'I know what you\'re trying to do';

  @override
  String get elevationTitleJustKnew => 'I knew it!';

  @override
  String get elevationTitleBegging => 'I\'m begging you';

  @override
  String get elevationTitleAgain => 'Again?';

  @override
  String get elevationTitleYourCall => 'Fine, your call';

  @override
  String get elevationTitleThinkTwice => 'I\'d think twice';

  @override
  String elevationBody(String kind) {
    return 'ArchoeraCX detected that this process is running as $kind. Starting as a superuser hands ownership of every instance, mod and game file to that account, and gives downloaded content far more damage potential.\n\nNeither the ArchoeraCX nor Minecraft needs administrator rights. Relaunch with a normal user.';
  }

  @override
  String get elevationContinue => 'I know what I\'m doing';

  @override
  String get elevationContinueBegging => 'I\'m begging you too';

  @override
  String get elevationContinueInsist => 'I still want to continue';

  @override
  String get elevationContinueStopNagging => 'I get it, stop nagging';

  @override
  String get elevationContinueMyProblem => 'My machine, my problem';

  @override
  String get elevationContinueJustOnce => 'Just this once';

  @override
  String get elevationExit => 'Exit';

  @override
  String get elevationKindRoot => 'root';

  @override
  String get elevationKindAdministrator => 'administrator';

  @override
  String get welcomeBackTitle => 'Hi';

  @override
  String get welcomeBackBody =>
      'It\'s been a while since you last played Minecraft.\n\nMinecraft has been waiting for you all along.';

  @override
  String welcomeBackGreeting(String name) {
    return 'Welcome back, $name';
  }

  @override
  String get welcomeBackGreetingAnonymous => 'Welcome back';

  @override
  String get welcomeBackContinue => 'Continue';

  @override
  String get statsTitle => 'Statistics';

  @override
  String get statsSubtitle =>
      'Playtime, activity and the instances you return to.';

  @override
  String get statsRefresh => 'Refresh statistics';

  @override
  String get statsLoadFailed => 'Statistics are unavailable.';

  @override
  String get statsLoadFailedHint =>
      'The native core could not return the play history.';

  @override
  String get statsRetry => 'Try again';

  @override
  String get statsEmptyTitle => 'No play sessions yet';

  @override
  String get statsEmptyMessage =>
      'Launch an instance; its playtime and activity will show up here.';

  @override
  String get statsTotalPlaytime => 'Total playtime';

  @override
  String get statsThisWeek => 'This week';

  @override
  String get statsSessions => 'Game sessions';

  @override
  String get statsStreak => 'Day streak';

  @override
  String get statsInstances => 'Instances';

  @override
  String get statsHoursShort => 'h';

  @override
  String get statsMinutesShort => 'm';

  @override
  String get statsDaysShort => 'd';

  @override
  String statsLastWeek(String duration) {
    return 'Last week $duration';
  }

  @override
  String statsTodayPlayed(String duration) {
    return 'Today $duration';
  }

  @override
  String statsWeekSessionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sessions this week',
      one: '1 session this week',
      zero: 'No sessions this week',
    );
    return '$_temp0';
  }

  @override
  String statsActiveDaysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count active days',
      one: '1 active day',
      zero: 'No active days yet',
    );
    return '$_temp0';
  }

  @override
  String statsModTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mods',
      one: '1 mod',
      zero: 'No mods',
    );
    return '$_temp0';
  }

  @override
  String get statsActivityTitle => 'Play activity';

  @override
  String get statsLast90Days => 'Last 90 days';

  @override
  String get statsLess => 'Less';

  @override
  String get statsMore => 'More';

  @override
  String statsDayTooltip(String date, String duration, String sessions) {
    return '$date · $duration · $sessions';
  }

  @override
  String get statsHoursTitle => 'When you play';

  @override
  String statsPeakHour(String hour) {
    return 'Peak $hour:00';
  }

  @override
  String get statsBySessions => 'By launch count';

  @override
  String get statsNoSessions => 'No sessions yet';

  @override
  String get statsLoadersTitle => 'Instance mix';

  @override
  String statsLoaderKinds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count loaders',
      one: '1 loader',
      zero: 'No loaders yet',
    );
    return '$_temp0';
  }

  @override
  String get statsNoInstances => 'No instances yet';

  @override
  String statsInstanceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count instances',
      one: '1 instance',
    );
    return '$_temp0';
  }

  @override
  String statsSessionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sessions',
      one: '1 session',
    );
    return '$_temp0';
  }

  @override
  String get statsTopInstances => 'Most played';

  @override
  String statsTopCount(String count) {
    return 'TOP $count';
  }

  @override
  String get statsRecentSessions => 'Recent sessions';

  @override
  String get statsRecentEmpty => 'Your launch history will appear here.';

  @override
  String get statsRunning => 'Running';

  @override
  String get statsNoPlaytime => 'No playtime recorded';

  @override
  String get statsFootnote =>
      'Recorded locally from launch history. Nothing is uploaded.';

  @override
  String get accountSwitchHint => 'Long-press or scroll to switch account';

  @override
  String get accountSwitchEmpty => 'No accounts yet';

  @override
  String get accountManage => 'Manage accounts';

  @override
  String accountSwitched(String name) {
    return 'Switched to $name';
  }

  @override
  String get accountSwitchFailed => 'Could not switch account.';

  @override
  String get onboardingTitle => 'Before you start';

  @override
  String get onboardingIntro =>
      'ArchoeraCX is an open-source launcher for Minecraft: Java Edition. It is not affiliated with Mojang or Microsoft.';

  @override
  String get onboardingEulaTitle => 'Minecraft EULA';

  @override
  String get onboardingEulaBody =>
      'Starting the game requires accepting the Minecraft End User License Agreement. Read the official text before you continue.';

  @override
  String get onboardingEulaOpen => 'Open the EULA';

  @override
  String get onboardingEulaAccept =>
      'I have read and accept the Minecraft EULA';

  @override
  String get onboardingStorageTitle => 'Instance location';

  @override
  String get onboardingStorageBody =>
      'Instances, mods and downloaded files are stored in this folder. You can change it later under Settings → Storage.';

  @override
  String get onboardingContinue => 'Accept and continue';

  @override
  String get onboardingQuit => 'Quit';

  @override
  String get onboardingSaveFailed =>
      'Could not save the instance location. Check the folder and try again.';
}
