# SarzMate — Software Requirements Specification (SRS)

## 1. Purpose & Scope
SarzMate is a cross-platform Flutter chess application backed by Supabase (Authentication, PostgreSQL, RPCs). It supports offline play (vs AI bot, local practice, standalone chess clock, tactical puzzles) and online rated multiplayer with server-authoritative clocks and FIDE-style Elo ratings.

---

## 2. Functional Requirements

| ID | Area | Requirement | Acceptance Criteria |
| --- | --- | --- | --- |
| FR-01 | Board & Rules | Enforce legal chess moves using `package:chess`. | Illegal moves are rejected; checkmate, stalemate, threefold repetition, 50-move rule, and insufficient material are detected accurately. |
| FR-02 | Pawn Promotion | Allow human players to choose promotion piece. | Reaching the 8th (White) or 1st (Black) rank opens a picker for Queen, Rook, Bishop, or Knight. |
| FR-03 | Clock & Resume | Persist and restore active local/bot games accurately. | Resuming restores exact `whiteMs`, `blackMs`, `startFen`, SAN move list, and threefold repetition history. |
| FR-04 | FIDE Timeout | Handle flag-falls according to FIDE rules. | Running out of time is a **draw** if the opponent has insufficient mating material (K, K+B, K+N, or same-colored bishops only). |
| FR-05 | Result Dialog | Present game outcomes clearly. | Win, Loss, Draw, and Aborted states appear in a centered modal dialog with outcome icon, reason, optional rating delta, Close, and Rematch actions. |
| FR-06 | Puzzles | Provide a large, verified tactical puzzle library. | At least 100 unique puzzles. Every solution and alternative line is validated by `chess`. Ambiguous mate-in-1s and discovered attacks accept all valid lines. |
| FR-07 | Themes | Support polished light and dark modes. | Semantic feedback banners (ready, correct, wrong, hint, solved) maintain AA+ contrast in both themes. |
| FR-08 | Auth & Offline | Preserve existing sessions when offline. | Profile load failures use cached profile data and never route existing users back to "Choose username". |
| FR-09 | Password Reset | DB-checked in-app OTP password reset. | `check_email_registered` RPC verifies email before sending any code; user enters OTP and sets new password directly inside `ForgotPasswordScreen`. |
| FR-10 | Friend Profiles & Requests | Full player profile + friend request notifications. | Tapping any player opens `FriendProfileScreen` (all ratings, W/L/D, Challenge, Add/Request). Incoming `friend_requests` sync into `NotificationsStore`. |
| FR-11 | About Developer | Credit developer in Profile. | Profile → About Developer displays Zain Tariq, COMSATS University Sahiwal. |
| FR-10 | Google OAuth | Clear feedback when OAuth provider is disabled. | "Unsupported provider" errors surface an actionable message explaining how to enable Google in Supabase Auth. |
| FR-11 | Sign-Out Isolation | Clear account-scoped local state on sign-out. | Signing out clears active saved game, match history, friends list, puzzle history, notifications, and cached profile. |
| FR-12 | Friends Search | Search registered players by username or player ID. | Querying `@username`, `username`, or `player_code` (e.g. `SM-482917`) matches against Supabase `profiles`. |
| FR-13 | Online Multiplayer | Real server-backed player-vs-player games. | Matchmaking pairs two authenticated users in `online_games`; moves sync via RPC + polling with server-timestamped clocks. |
| FR-14 | Server-Side Ratings | FIDE-style Elo ratings protected from client tampering. | Direct client updates to rating columns are blocked by a DB trigger; `finish_online_game` RPC computes and commits deltas atomically. |
| FR-15 | Release Signing | Secure Android release signing setup. | `android/app/build.gradle.kts` reads `android/key.properties` when present; secrets and keystores are gitignored. |

---

## 3. Non-Functional Requirements
- **Security**: Row-Level Security (RLS) on `online_games`; `BEFORE UPDATE` trigger prevents clients from editing rating or win/loss columns in `profiles`. No service-role keys exist in client code.
- **Reliability**: Online multiplayer uses server-persisted rows and server-timestamped clocks (`turn_started_at`), making reconnects after network drops trivial and deterministic.
- **Usability**: Responsive layouts adapt across phone portrait and wide/landscape viewports.
- **Testability**: Core chess rules, timeout logic, puzzles, ratings, friend query normalization, and store isolation have automated unit tests under `test/`.

---

## 4. User Flows Overview

```mermaid
flowchart LR
    Splash[SplashScreen] -->|No session| Login[LoginScreen]
    Splash -->|Session + usernameSet or offline| Shell[AppShell]
    Splash -->|New user, username not set| Username[ChooseUsernameScreen]
    Login -->|Email / OTP / Google| Splash
    Login -->|Recovery deep link| ResetPw[ResetPasswordScreen]
    ResetPw --> Shell
    Shell --> Home[Home]
    Shell --> Puzzles[Puzzles 106+]
    Shell --> Clock[Chess Clock]
    Shell --> History[Match History]
    Shell --> Profile[Profile]
    Home --> AI[Vs AI Bot]
    Home --> Online[Online Matchmaking]
    Online --> OnlineGame[OnlineGameScreen]
    AI --> LocalGame[GameScreen]
```

---

## 5. Release Readiness Checklist
- [ ] Apply `supabase/migrations/001_online_multiplayer_and_ratings.sql` to Supabase project.
- [ ] Enable Google provider in Supabase Dashboard (**Authentication → Providers → Google**) and add Android SHA-1/SHA-256 fingerprints.
- [ ] Add `com.sarzmate.sarzmate://login-callback/` to Supabase **Redirect URLs**.
- [ ] Create `android/key.properties` from `android/key.properties.example` and generate your upload keystore.
- [ ] Run `flutter test` and verify all tests pass.
- [ ] Build release bundle: `flutter build appbundle --dart-define-from-file=env.json`.
