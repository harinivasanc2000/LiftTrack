# 🏋️‍♂️ LiftTrack: Logic-Driven Strength Intelligence

[![iOS 17.0+](https://img.shields.io/badge/iOS-17.0%2B-orange.svg)]()
[![SwiftUI](https://img.shields.io/badge/UI-SwiftUI-blue.svg)]()
[![Work In Progress](https://img.shields.io/badge/Status-Work%20In%20Progress-yellow.svg)]()

> **"If you can't measure it, you can't improve it."**
> LiftTrack is a high-performance workout tracker optimized for older hardware (iPhone 11) that treats strength training like a data science problem. 

---

## 🚀 The Core Philosophy
Unlike bloated fitness apps, **LiftTrack** is built for the "Power-User." As a Python and Data Science student, I developed this app to prioritize **frictionless data entry** and **algorithmic progression** over flashy animations.

### 🧠 Smart Features (In-Development)
* **ML Rest Time Suggester:** Uses a volume-based fatigue algorithm to suggest recovery periods. It calculates real-time adjustments: if your intensity (RPE) was high, it scales rest dynamically rather than using static timers.
* **Progressive Overload Engine:** Automatically calculates your next working weight using 2.5kg plate-snapping logic based on previous rep performance.
* **Plate Calculator:** A custom greedy algorithm that visualizes your barbell load based on the specific plate inventory available in your gym.
* **The "Big 4" Analytics:** Real-time 1RM (One Rep Max) estimation using the Epley formula for Squat, Bench, Deadlift, and OHP.

---

## 📱 Interface Preview

| Home Dashboard | Active Workout | Plate Calculator |
| :--- | :--- | :--- |
| **Carousel View:** Quick-swipe access to the Big 4 compound lifts and current streaks. | **Zero-Friction:** Tap-to-log sets with ML-prefilled weights. No unnecessary typing. | **Inventory Aware:** Toggle specific plates (25kg, 20kg, etc.) to match your gym. |

---

## 🛠 Tech Stack & Architecture
* **Language:** Swift (Structured with a Python-logic mindset)
* **Framework:** SwiftUI (Optimized with `LazyVStack` for A13 Bionic chips)
* **Database:** Remote JSON + Local Cache (Fetches live science tips and athlete quotes via `URLSession`)
* **State Management:** `@EnvironmentObject` (Similar to a global session state in Streamlit)

---

## 🚧 Road Map (Work in Progress)

LiftTrack is currently in active development. Current focus areas include:

- [ ] **Cloud-Sync Syncing:** Implementing a lightweight backend to keep routines in sync across devices.
- [ ] **Advanced Data Export:** Exporting training sessions as `.csv` for external analysis in Python/Pandas.
- [ ] **Routine Folders:** Categorizing workouts into specialized blocks (Powerbuilding vs. Hypertrophy).
- [ ] **Live Activity Integration:** Real-time rest timers on the iPhone Lock Screen.

---

## 🧑‍💻 Contributing
I am currently building this app as part of my journey into iOS development. While the logic is solid (Python/Data background), the Swift syntax is a continuous learning process. 

**Feedback on Swift optimization and memory management is always welcome!**

---

## 📜 License
MIT License - feel free to use the logic for your own fitness projects.
