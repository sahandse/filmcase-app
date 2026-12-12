# Filmcase API integration — remaining server contracts

The Flutter app consumes the existing /api/v1/home, /titles, /titles/{slug}, /genres and /app-config API. OMDb credentials stay on the backend. No demo data or guessed write endpoint is enabled.

Implemented locally: catalogue update timestamps, device-local viewing library, episode release calendar, TV focusable profile navigation, bounded diagnostic response retention.

Server requirements before enabling features:
- explicit content change events (episode, dub, subtitle, quality, link) with timestamp and title ID; never infer change type from current metadata.
- paginated weekly schedule with air dates and actual availability.
- title request and link report authenticated endpoints with validation, rate limits and moderation.
- account-scoped collections/follows and authorized notification preferences.
- server-provided trailer media with playback rights; age policy enforced.
- admin app configuration: explicit feature flags and versioned schema. Existing maintenance and force-update remain authoritative.
- verified TV pairing, payment and entitlement endpoints; no local substitute.

PiP, native audio tracks, HLS adaptive controls, thumbnails and skip-intro require device/plugin support and genuine metadata. No release sign-off until physical device testing.
