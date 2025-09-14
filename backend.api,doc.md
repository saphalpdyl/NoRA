# Nora FastAPI Backend - API Documentation

**Version:** 1.0  
**Base URL:** `http://localhost:8000`  
**WebSocket URL:** `ws://localhost:8000`

## Overview

The Nora FastAPI backend provides real-time audio transcription with speaker alignment capabilities. It receives audio streams from Flutter clients, processes them through Deepgram for transcription, and performs semantic alignment against reference transcripts using CrossEncoder models.

## Authentication

Currently using session-based authentication for MVP. No API keys required for demo endpoints.

---

# REST API Endpoints

## Session Management

### Create Session
**POST** `/api/v1/sessions`

Creates a new transcription session with unique UUID.

**Request Body:**
```json
{
  "speaker_id": "john_doe",
  "reference_transcript_id": "default",
  "metadata": {
    "presentation_title": "Green Spaces Talk",
    "duration_estimate": 180
  }
}
```

**Response:**
```json
{
  "session_id": "550e8400-e29b-41d4-a716-446655440000",
  "ws_url": "wss://localhost:8000/api/v1/sessions/550e8400-e29b-41d4-a716-446655440000/ws"
}
```

**Status Codes:**
- `200` - Session created successfully
- `500` - Internal server error

---

### Get Session Status
**GET** `/api/v1/sessions/{session_id}`

Retrieves current session state and progress.

**Path Parameters:**
- `session_id` (string, required) - UUID of the session

**Response:**
```json
{
  "session_id": "550e8400-e29b-41d4-a716-446655440000",
  "speaker_id": "john_doe",
  "pointer_index": 5,
  "coverage": [true, true, false, true, true, false, false, false, false, false, false],
  "progress_pct": 45.5,
  "started_at": 1694621400.123,
  "last_event_at": 1694621450.789,
  "is_active": true
}
```

**Status Codes:**
- `200` - Success
- `404` - Session not found

---

### End Session
**POST** `/api/v1/sessions/{session_id}/end`

Terminates a session and triggers final report generation.

**Path Parameters:**
- `session_id` (string, required) - UUID of the session

**Response:**
```json
{
  "message": "Session ended successfully",
  "session_id": "550e8400-e29b-41d4-a716-446655440000",
  "final_coverage": "5/11",
  "progress_pct": 45.5
}
```

**Status Codes:**
- `200` - Session ended successfully
- `404` - Session not found

---

### Get Session Report
**GET** `/api/v1/sessions/{session_id}/report`

Retrieves detailed post-session analytics and performance metrics.

**Path Parameters:**
- `session_id` (string, required) - UUID of the session

**Response:**
```json
{
  "session_id": "550e8400-e29b-41d4-a716-446655440000",
  "speaker_id": "john_doe",
  "duration_seconds": 125.5,
  "coverage_summary": {
    "total_sentences": 11,
    "covered_sentences": 5,
    "skipped_sentences": 6,
    "coverage_percentage": 45.5
  },
  "sentence_details": {
    "covered_indices": [0, 1, 3, 4],
    "skipped_indices": [2, 5, 6, 7, 8, 9, 10],
    "covered_sentences": ["Good morning, everyone...", "I want to talk about..."],
    "skipped_sentences": ["But we are now at...", "We must invest in..."]
  },
  "transcription_data": {
    "total_chunks": 45,
    "final_sentences": 8,
    "recent_transcriptions": [...]
  },
  "performance_metrics": {
    "average_confidence": 0.87,
    "final_pointer_position": 5
  }
}
```

**Status Codes:**
- `200` - Success
- `404` - Session not found

---

### Get Reference Transcript
**GET** `/api/v1/reference/{ref_id}`

Retrieves a reference transcript by ID.

**Path Parameters:**
- `ref_id` (string, required) - Reference transcript ID (use "default" for demo)

**Response:**
```json
{
  "id": "default",
  "title": "Green Spaces in Cities",
  "sentences": [
    "Good morning, everyone, and thank you for being here today.",
    "I want to talk about the critical role of green spaces in our cities.",
    "..."
  ],
  "total_sentences": 11
}
```

**Status Codes:**
- `200` - Success
- `404` - Reference not found

---

## Legacy Endpoints

### Get Active Sessions (Legacy)
**GET** `/sessions`

Returns all currently active sessions.

**Response:**
```json
{
  "active_sessions": {
    "550e8400-e29b-41d4-a716-446655440000": {
      "session_id": "550e8400-e29b-41d4-a716-446655440000",
      "is_active": true,
      "pointer_index": 3,
      "recent_text": [...]
    }
  }
}
```

---

# WebSocket API

## Audio Streaming Endpoint

**WebSocket** `/api/v1/sessions/{session_id}/ws`

Real-time audio streaming and transcription endpoint.

### Connection Flow

1. Create session via REST API
2. Connect to WebSocket using session_id from step 1
3. Send audio data as binary frames
4. Receive real-time transcription and alignment updates

### Audio Requirements

- **Format:** PCM 16-bit Linear
- **Sample Rate:** 16000 Hz
- **Channels:** 1 (Mono)
- **Encoding:** Little-endian

### Incoming Messages (Client → Server)

#### Audio Data
Send raw PCM audio bytes as binary WebSocket frames.

```javascript
// JavaScript example
websocket.send(audioBuffer); // ArrayBuffer of PCM data
```

### Outgoing Messages (Server → Client)

#### Session Started
```json
{
  "type": "session_started",
  "session_id": "550e8400-e29b-41d4-a716-446655440000",
  "reference_length": 11,
  "current_ptr": 0,
  "progress_pct": 0.0
}
```

#### Transcription (Interim)
```json
{
  "type": "transcription",
  "text": "Good morning everyone",
  "is_final": false,
  "confidence": 0.85,
  "session_id": "550e8400-e29b-41d4-a716-446655440000",
  "timestamp": 1694621450.789
}
```

#### ASR Sentence (Final)
```json
{
  "type": "ASR_SENTENCE",
  "text": "Good morning, everyone, and thank you for being here today.",
  "is_final": true,
  "confidence": 0.92,
  "session_id": "550e8400-e29b-41d4-a716-446655440000",
  "timestamp": 1694621450.789,
  "speaker_alignment": {
    "on_track": true,
    "best_score": 2.3,
    "best_match_index": 0,
    "pointer_index": 0,
    "threshold": 1.0
  },
  "alignment_update": {
    "type": "ALIGNMENT_UPDATE",
    "current_ptr": 1,
    "coverage": [true, false, false, ...],
    "similarity_score": 2.3,
    "progress_pct": 9.1
  },
  "haptic_triggers": [
    {
      "type": "HAPTIC_TRIGGER",
      "pattern": "progress_25",
      "severity": "med",
      "timestamp": 1694621450.789
    }
  ]
}
```

#### Error Messages
```json
{
  "type": "error",
  "message": "Session not found. Please create a session first via POST /api/v1/sessions"
}
```

### Haptic Trigger Patterns

| Pattern | Description | When Triggered |
|---------|-------------|----------------|
| `off_track` | Speaker is off-script | 2+ consecutive misaligned sentences |
| `back_on_track` | Speaker returned to script | After being off-track |
| `progress_25` | 25% completion milestone | When coverage reaches 25% |
| `progress_50` | 50% completion milestone | When coverage reaches 50% |
| `progress_75` | 75% completion milestone | When coverage reaches 75% |
| `progress_100` | 100% completion milestone | When coverage reaches 100% |

### Severity Levels

- `low` - Gentle feedback
- `med` - Standard feedback  
- `high` - Strong feedback (persistent off-track)

---

# Integration Examples

## Flutter Integration

### 1. Create Session
```dart
final response = await http.post(
  Uri.parse('http://localhost:8000/api/v1/sessions'),
  headers: {'Content-Type': 'application/json'},
  body: json.encode({
    'speaker_id': 'user123',
    'reference_transcript_id': 'default'
  }),
);

final sessionData = json.decode(response.body);
final sessionId = sessionData['session_id'];
final wsUrl = sessionData['ws_url'];
```

### 2. Connect WebSocket
```dart
final channel = WebSocketChannel.connect(Uri.parse(wsUrl));

// Listen for messages
channel.stream.listen((data) {
  final message = json.decode(data);
  
  switch (message['type']) {
    case 'transcription':
      updateUI(message['text'], message['is_final']);
      break;
    case 'ASR_SENTENCE':
      handleFinalTranscription(message);
      break;
    case 'error':
      showError(message['message']);
      break;
  }
});
```

### 3. Send Audio Data
```dart
// Send PCM audio bytes
channel.sink.add(audioBytes);
```

### 4. Handle Haptic Feedback
```dart
void handleFinalTranscription(Map<String, dynamic> message) {
  if (message['haptic_triggers'] != null) {
    for (var trigger in message['haptic_triggers']) {
      switch (trigger['pattern']) {
        case 'off_track':
          HapticFeedback.heavyImpact();
          break;
        case 'progress_25':
        case 'progress_50':
        case 'progress_75':
        case 'progress_100':
          HapticFeedback.lightImpact();
          break;
        case 'back_on_track':
          HapticFeedback.selectionClick();
          break;
      }
    }
  }
}
```

## JavaScript/Web Integration

### WebSocket Connection
```javascript
const ws = new WebSocket('ws://localhost:8000/api/v1/sessions/SESSION_ID/ws');

ws.onmessage = (event) => {
  const message = JSON.parse(event.data);
  
  if (message.type === 'transcription') {
    updateTranscription(message.text, message.is_final);
  } else if (message.type === 'ASR_SENTENCE') {
    handleAlignment(message.speaker_alignment);
    triggerHaptics(message.haptic_triggers);
  }
};

// Send audio data
ws.send(audioBuffer);
```

---

# Error Handling

## Common Error Responses

### 404 - Session Not Found
```json
{
  "detail": "Session not found"
}
```

### 500 - Internal Server Error
```json
{
  "detail": "Internal server error"
}
```

### WebSocket Errors
```json
{
  "type": "error",
  "message": "Deepgram client not initialized. Please set DEEPGRAM_API_KEY environment variable."
}
```

## Best Practices

1. **Always create session before WebSocket connection**
2. **Handle WebSocket disconnections gracefully**
3. **Implement exponential backoff for reconnections**
4. **Validate audio format before sending**
5. **Monitor session status via REST API**
6. **Clean up sessions when done**

---

# Environment Setup

## Required Environment Variables

```bash
DEEPGRAM_API_KEY=your_deepgram_api_key_here
```

## Development Server

```bash
# Start the server
python main.py

# Server will be available at:
# HTTP: http://localhost:8000
# WebSocket: ws://localhost:8000
```

---

# Rate Limits & Constraints

- **Max concurrent sessions:** 10 (configurable)
- **Session timeout:** 30 minutes of inactivity
- **Audio buffer size:** 1000 chunks per session
- **WebSocket message size:** 64KB max
- **Transcription latency:** < 300ms target

---

# Troubleshooting

## Common Issues

### "Session not found" error
- Ensure session is created via POST `/api/v1/sessions` first
- Check session_id matches exactly
- Verify session hasn't expired

### Poor transcription quality
- Check audio format (16kHz, mono, PCM16)
- Ensure stable network connection
- Verify Deepgram API key is valid

### Alignment always fails
- Check reference transcript content
- Verify speaker is following script
- Consider adjusting threshold values

### WebSocket connection fails
- Confirm server is running
- Check firewall settings
- Verify WebSocket URL format

## Debug Endpoints

### Health Check
**GET** `/health` (if implemented)

### Metrics
**GET** `/metrics` (if implemented)

---

*Last Updated: 2025-09-13*  
*API Version: 1.0*
