# Filmcase agent instructions

This file is the main rule set for this repository. It adapts the High Film Flutter client architecture rules to Filmcase.

## Project overview

Filmcase is a Flutter client for a Persian movie and series service. The Laravel backend lives in a separate folder outside this repository (`../`). This repository is Flutter-only — never add PHP/Composer/Artisan code here.

**Platforms**: Android mobile and Android TV only. Do not add iOS, macOS, Windows, web or desktop targets.

**Design and UI must not change** because of architecture work: keep the colors, spacing, icons and Persian text exactly as they are (DESIGN.md, PRODUCT.md, `lib/core/theme/app_theme.dart`). Mobile and TV navigation stay separate. Respect all existing parental, privacy and content-access safeguards.

## Essential commands

```bash
flutter pub get                          # install deps
flutter analyze                          # static analysis
flutter test                             # run all tests
flutter test test/core/di/injection_container_test.dart  # run one test file
dart run flutter/tool/arch_check.dart            # architecture violation counts
dart run build_runner build --delete-conflicting-outputs  # regenerate injectable DI config
```

**Verification runs only through GitHub Actions.** There is no local Flutter/Dart SDK on the development machine. Push the commit and check the `Flutter build` workflow (`.github/workflows/flutter-build.yml`): it runs `build_runner`, `flutter/tool/arch_check.dart`, `flutter analyze`, `flutter test` and the debug APK build. Report the real workflow result.

## Task completion workflow

- For every coding task, add at least one focused regression test for the changed behavior.
- After every completed task, create a focused git commit and push it to `main`.
- Do not include unrelated pre-existing changes in the task commit (for example `tools/` or local env files).
- The repository `post-commit` hook runs `graphify update .` after each commit when `graphify` is installed (`tool/install_hooks.sh` installs the hook).
- If commit or push cannot be completed, report the exact reason.
- Append a daily task log to `doc/YYYY-MM-DD.md`: what was done, why, and verification results.
- No production release without user approval. A release runs only through `.github/workflows/android-release.yml` when the version in `flutter/pubspec.yaml` changes and no release for that version exists yet.

## Architecture

### Feature structure (Clean Architecture — mandatory)

Every feature under `lib/features/<feature>/` has:

- `data/` — DTO models, remote/local datasources, repository implementations (`*_repository_impl.dart`)
- `domain/` — entities, repository **interfaces**, one class per `usecases/<action>_usecase.dart` file (class name `<Action>UseCase`, a single `call(...)` that returns a domain result, not a raw Dio/JSON response)
- `presentation/` — pages organized per the **Page architecture** section below

Layering rules:

1. **Bloc/Cubit never call datasources or services directly.** The only thing a controller awaits is a UseCase from `domain/usecases/`.
2. **Repository interface lives in `domain/repository/`** and is implemented in `data/repositories/`. UseCases depend on the interface, never on a datasource type.
3. **Datasources return DTOs; repositories map them to entities.** Domain layer has zero Flutter/Dio imports.
4. **Pages must never call datasources directly** — only through bloc/cubit.
5. Existing features that are not yet migrated stay as they are until a migration phase touches them. New code must never add a new violation.

### DI (injectable — mandatory)

GetIt + `injectable` code generation. `sl` (`lib/core/di/injection_container.dart`) is the `GetIt` instance; startup calls `await configureDependencies()`, which calls the generated `init()` from `injection_container.config.dart`. Registration is by annotation:

- `@injectable` — page-level blocs/cubits (factories)
- `@lazySingleton` — use cases, repository impls, datasources/services with no per-screen state
- `@LazySingleton(as: Interface)` / `@Singleton(as: Interface)` — bind an implementation to a domain interface
- `@module` + `@lazySingleton`/`@preResolve` — only for third-party types (SharedPreferences, FlutterSecureStorage)

Syntax: use the bare `@name` form for `injectable`, `singleton`, `lazySingleton`, `preResolve`, `module` (they are const instances, not classes). Use the class form only with arguments (`@Singleton(as: …)`, `@Module()`).

Rules: no manual `sl.register…()` lines outside `core/di` modules; after adding or renaming an injectable class, regenerate `injection_container.config.dart` (CI does it; commit the regenerated file). Never edit the generated config by hand.

### Page architecture

Every migrated page lives under `lib/features/<feature>/presentation/pages/<page_name>/`:

```
<page_name>_page.dart        // shell: Stateless, provider + layout binding, no UI logic
<page_name>_mobile.dart      // mobile layout (StatelessWidget, composes widgets/ only)
<page_name>_tv.dart          // optional TV variant
controller/
  bloc/<name>_bloc.dart      // + _event.dart / _state.dart
  cubit/<name>_cubit.dart    // + _state.dart
widgets/                     // one file per widget class
```

Rules:

1. **No `setState`, no `StatefulWidget` for page/business state.** State moves to the page's `controller/` as a Cubit or Bloc. `StatefulWidget` is allowed only inside `widgets/` for pure UI mechanics (`AnimationController`, `FocusNode`, `TextEditingController`, focus highlight).
2. **Widget-tree decomposition.** Each distinct visual block is its own `StatelessWidget` in a separate file under `widgets/`.
3. **Localization**: keep the existing Persian text unchanged. Do not migrate strings to ARB or rename visible text in architecture work.
4. **Icons**: keep the existing Material icons. Phosphor is not used in Filmcase.
5. **Imports**: use package imports (`package:filmcase/...`) outside the current page folder; relative imports only for siblings inside the same page folder.
6. **Class header doc**: every class file starts with a short Persian doc comment (`/// <خلاصه کاربرد کلاس>`).
7. **Constants**: repeated sizes/keys go into `core/utils/app_constants.dart` or a feature constants file. Do not change design values.

### State management

BLoC/Cubit everywhere (`flutter_bloc` + `hydrated_bloc` for persisted state). `setState` is banned for page/business state. Local `StatefulWidget` state is fine only for pure ephemeral UI mechanics and never on page shells.

### Routing

GoRouter (`lib/core/router/app_router.dart`). Keep mobile and TV routes separate.

### Networking

All HTTP goes through `ApiClient` (`lib/core/api/api_client.dart`). No datasource should import Dio directly.

## Allowed packages

Technical packages only, added for this refactor:

- `injectable`, `injectable_generator`, `build_runner` — DI code generation
- `hydrated_bloc` — persisted cubit/bloc state
- `mocktail` — test mocks

Do not add design/UI packages (`phosphor_flutter`, etc.) and do not add ARB localization tooling in this refactor.

## Testing

Tests live in `test/core/` and `test/features/<feature>/`. Use `mocktail` for mocking. Run a single test file with `flutter test test/path/to/file_test.dart`.

## Graphify

If `graphify` is installed, query the knowledge graph in `graphify-out/` before grepping for architecture questions and run `graphify update .` after code changes (the post-commit hook does this).

## Daily task log

Append to `doc/YYYY-MM-DD.md` for every task: what was done, why, and verification results.

## Architecture metrics

`dart run flutter/tool/arch_check.dart` prints one row per area (`core` plus every `lib/features/<feature>`) with the columns `files, lines, setState, stateful, relImp, ctrl, unAnnot, fsNum, presData, domImpure, svcCall, mpvApi`. New code keeps `relImp`, `unAnnot`, `domImpure`, `svcCall` at zero in changed areas.

## Style

- 4-space indent for Dart, 2-space for YAML (see `.editorconfig`)
- LF line endings, UTF-8, trim trailing whitespace (except markdown)
- No comments unless asked; prefer self-documenting code
- Never commit secrets, keys, or `.env` files
