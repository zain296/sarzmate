# SarzMate — System Architecture Document

## 1. High-Level System Context

```mermaid
flowchart TB
    subgraph Client["Flutter App (Android / iOS / Web)"]
        UI["Feature Screens\n(Game, Puzzles, Auth, Play, Profile)"]
        Core["Core Engine\n(ChessGame, GameClock, ChessBot, FideRating)"]
        Repos["Repositories\n(AuthRepository, OnlineGameRepository)"]
        Local["LocalStore (SharedPreferences)\nSaved Game, History, Friends, Cache"]
    end

    subgraph Supabase["Supabase Backend"]
        Auth["Supabase Auth\n(Password, Email OTP, Google OAuth, Recovery)"]
        PG["PostgreSQL\n(profiles, online_games)"]
        RPC["SECURITY DEFINER RPCs\n(find_or_create, submit_move, finish_game)"]
        Trigger["DB Trigger\n(prevent_client_rating_edit)"]
    end

    UI --> Core
    UI --> Repos
    UI --> Local
    Repos --> Auth
    Repos --> RPC
    Repos --> PG
    RPC --> PG
    Trigger --> PG
```

---

## 2. Layered Flutter Structure

| Layer | Path | Responsibility |
| --- | --- | --- |
| App Shell & Theme | `lib/app/` | `AppColors`, `AppTheme` (light/dark AA+ contrast), responsive helpers, shared widgets, bottom navigation shell. |
| Core | `lib/core/` | `ChessGame` (rules, promotion, repetition, FIDE timeout), `GameClock` (drift-free monotonic ticking + resume), `ChessBot`, `FideRating`, `LocalStore`, `AppSound`, `NotificationsStore`. |
| Data Models | `lib/data/models/` | `AppUser` (with offline cache), `OnlineGame`, `Puzzle` (with `alternatives`), `MatchRecord` & `SavedGame`, `Friend`, `PuzzleHistory`. |
| Repositories | `lib/data/repositories/` | `AuthRepository` / `SupabaseAuthRepository`, `OnlineGameRepository`. |
| Features | `lib/features/` | Auth (including `ResetPasswordScreen`), Game, Puzzles, Friends, History, Clock, Profile, Play (`OnlineSearchScreen`, `OnlineGameScreen`, `AiSetupScreen`, `LanScreen`). |

---

## 3. Database Schema (ER Diagram)

```mermaid
erDiagram
    PROFILES ||--o{ ONLINE_GAMES : "white_id"
    PROFILES ||--o{ ONLINE_GAMES : "black_id"

    PROFILES {
        uuid id PK
        text username UK
        boolean username_set
        text full_name
        text player_code UK
        int bullet_rating
        int blitz_rating
        int rapid_rating
        int puzzle_rating
        int best_rapid_rating
        int games_played
        int wins
        int losses
        int draws
    }

    ONLINE_GAMES {
        uuid id PK
        uuid white_id FK
        uuid black_id FK
        text status "waiting|active|finished|aborted"
        text fen
        jsonb moves "SAN move array"
        text turn "w|b"
        int minutes
        int increment_seconds
        int white_time_ms
        int black_time_ms
        timestamptz turn_started_at
        text winner "w|b|draw"
        text result_reason
        int white_rating_delta
        int black_rating_delta
    }
```

---

## 4. Online Multiplayer & Server-Side Rating Sequence

Instead of fragile persistent WebSocket state, SarzMate uses **authoritative Postgres rows + server-timestamped RPCs + 1.5s polling**:
- When a player drops off Wi-Fi or closes the app, the game row persists safely.
- Remaining clock time is always derived from `turn_started_at` on the server, preventing client clock spoofing and desync.
- Rating updates are executed exclusively inside `finish_online_game` after setting transaction-local `app.allow_rating_update = 'true'`.

```mermaid
sequenceDiagram
    actor P1 as Player 1 (White)
    actor P2 as Player 2 (Black)
    participant DB as Supabase RPC + Postgres

    P1->>DB: find_or_create_online_game(10, 0)
    DB-->>P1: game {status: 'waiting', white_id: P1}
    P2->>DB: find_or_create_online_game(10, 0)
    DB-->>P2: game {status: 'active', black_id: P2, turn_started_at: now()}
    P1->>DB: poll fetchGame(id)
    DB-->>P1: game {status: 'active'}

    P1->>DB: submit_online_move(id, fen, 'e4', 'b')
    DB-->>P1: updated game + server white_time_ms
    P2->>DB: poll fetchGame(id)
    DB-->>P2: synced moves ['e4'] + clock times

    Note over P1,DB: Checkmate / Timeout / Resign
    P1->>DB: finish_online_game(id, 'w', 'Checkmate. White wins.')
    DB->>DB: calculate_fide_elo_delta() for both players
    DB->>DB: set_config('app.allow_rating_update', 'true', true)
    DB->>DB: Update profiles (ratings, W/L/D) atomically
    DB-->>P1: finished game + white/black rating deltas
    P2->>DB: poll fetchGame(id)
    DB-->>P2: finished game + rating delta
```

---

## 5. Offline, Recovery & Sign-Out Isolation
- **Startup offline**: `SupabaseAuthRepository.restoreSession()` loads cached profile from `LocalStore` (`cached_profile_v1`). If no cache exists and fetch fails, `AppUser.profileLoadFailed = true` routes the user to `AppShell` instead of trapping them on `ChooseUsernameScreen`.
- **Password recovery**: `resetPasswordForEmail` specifies `redirectTo: com.sarzmate.sarzmate://login-callback/`. `main.dart` listens to `passwordRecoveryEvents` and pushes `ResetPasswordScreen` onto `appNavigatorKey`.
- **Sign-out isolation**: `SupabaseAuthRepository.signOut()` clears:
  - `ActiveGameStore`
  - `MatchHistoryStore`
  - `FriendsStore`
  - `PuzzleHistory`
  - `NotificationsStore`
  - `CurrentUser` cache & notifier

---

## 6. Security Model
1. **Trigger-protected ratings**: `trg_prevent_client_rating_edit` silently reverts any direct client `UPDATE` targeting rating/stats columns in `public.profiles`.
2. **Participant & turn enforcement**: `submit_online_move` verifies `auth.uid()` matches the side to move; `finish_online_game` verifies caller is White or Black and is idempotent once `status = 'finished'`.
3. **PostgREST query safety**: `FriendsStore.normalizeSearchQuery()` strips `@` and filter delimiters (`,`, `(`, `)`, `%`) before building `.or(...)` searches.
4. **Release signing**: `android/key.properties` and `*.jks` / `*.keystore` are excluded via `.gitignore`.
