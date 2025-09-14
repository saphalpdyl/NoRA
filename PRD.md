# Nora Flutter App PRD

## Overview

The Flutter mobile app for **Nora** is the user-facing interface that enables speakers to practice their speeches with real-time feedback via haptics. The app streams microphone input to the FastAPI backend, displays progress feedback, and provides a post-speech analysis of transcript alignment.

## Goals

* Provide a simple and intuitive UI for recording a practice speech.
* Stream audio data from mobile device → FastAPI backend → Deepgram for transcription.
* Receive real-time backend feedback on progress and off-track detection.
* Deliver haptic buzzes to alert the speaker.
* Show post-speech analytics (accuracy, skipped sentences, pacing).

## Non-Goals

* On-device speech recognition (handled by Deepgram via backend).
* Full offline support (MVP requires backend connectivity).
* Complex editing of transcripts (only playback and summary).

## User Stories

1. As a **speaker**, I want to start a speech session so I can receive live haptic feedback.
2. As a **speaker**, I want to know when I drift off-script so I can correct myself in real time.
3. As a **speaker**, I want haptic buzzes at progress milestones so I know how far I’ve advanced.
4. As a **speaker**, I want a post-session analysis so I can improve my delivery for next time.

## Architecture

* **Frontend (Flutter):**

  * UI for starting/ending speech practice.
  * Real-time waveform visualization (optional, stretch goal).
  * Streams microphone audio in chunks to FastAPI backend.
  * Receives feedback events (off-track, milestones).
  * Local notifications + vibration API for haptics.

* **Backend (FastAPI, see backend PRD):**

  * Accepts audio streams.
  * Routes audio to Deepgram for transcription.
  * Matches transcribed sentences to reference transcript.
  * Publishes feedback events to Flutter client.

## Key Features

* **Audio Streaming**

  * Microphone → chunked audio packets → WebSocket → FastAPI.
* **Real-time Feedback**

  * WebSocket channel for receiving backend signals (buzz, progress).
* **Haptic Notifications**

  * Use device vibration API for buzzes.
  * Different vibration patterns for "off-track" vs "progress milestone".
* **Post-Session Summary**

  * Final report: % accuracy, words skipped, pacing, improvement suggestions.

## APIs & Data Contracts

* **Audio Upload (WebSocket):**

  * Outgoing: `audio_chunk: bytes`
  * Incoming feedback: `{ event: "off_track" | "progress", data: { percent?: number } }`

* **Session Summary (HTTP GET):**

  * Endpoint: `/session/{id}/summary`
  * Response: `{ accuracy: float, skipped: int, pacing: float, feedback: string }`

## UX Wireframes (high-level)

1. **Home Screen**: "Start Speech" button.
2. **Speech Session Screen**: mic visualization + progress %.
3. **Feedback Delivery**: silent buzzes while screen may stay minimal.
4. **Results Screen**: stats + suggestions.

## Open Questions

* Should we allow uploading a custom reference transcript from the app, or always pre-load on backend?
* Do we need offline caching of transcripts and summaries?
* Should haptics be configurable (patterns, intensity)?

## Milestones

1. **MVP:** Audio streaming + basic haptic feedback for off-track detection.
2. **Milestone Tracking:** Add 25/50/75/100% progress buzz.
3. **Analytics:** Post-session summary view.
4. **Polish:** UI/UX improvements, transcript upload, waveform, customization.
