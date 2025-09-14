# NoRA ( Narration over Reference Alignment )

<img width="960" height="540" alt="HackMIT 2025" src="https://github.com/user-attachments/assets/e153ec0c-399c-418d-a5ba-9bc3f6173da7" />

NoRA is a real-time speaking assistant that helps presenters, students, and public speakers stay on track with their reference text.  
It works like a **ghost tap on your back** when you drift off script — invisible to the audience, but always there for you.  

---

## ✨ Features
- 🔊 **Real-time speech tracking** using streaming ASR (AssemblyAI/Whisper/other engines).  
- 📝 **Reference alignment** with:
  - n-gram Jaccard similarity
  - Cross-encoder semantic similarity
  - Adaptive Sliding Window algorithm (handles skips and reverts)  
- ⏱️ **Pace guidance**: Detects if you’re speaking too fast or too slow.  
- 📊 **Post-speech analytics**: See where you skipped, rephrased, or mispronounced.  
- 🤫 **Haptic feedback**: Subtle, private, and non-intrusive (no distracting audio or visuals).  

---

## 🚀 How It Works
1. You provide a **reference transcript** (e.g., a speech, script, or reading passage).  
2. As you speak, NoRA streams your audio to an ASR engine for **real-time transcription**.  
3. The transcript is continuously compared against your reference text with similarity checks.  
4. If you go off track, skip sentences, or slow down too much:
   - NoRA sends **haptic cues** to guide you back.  
5. After your session, NoRA shows a **report of mistakes, pacing, and accuracy**.  

---

## 🛠️ Tech Stack
- **Frontend**: Flutter (mobile interface for recording & feedback)  
- **Backend**: FastAPI (real-time alignment service)  
- **Speech Recognition**: AssemblyAI / Whisper (streaming ASR)  
- **Alignment**: Python NLP pipeline with `nltk`, `sentence-transformers`, and custom Adaptive Sliding Window  
- **Haptics**: Mobile device vibration API (expandable to wearables)  

---

## 📦 Installation
> ⚡ This is a hackathon prototype. Expect some rough edges!  

1. Clone the repo:  
   ```bash
   git clone https://github.com/yourusername/nora.git
   cd nora
