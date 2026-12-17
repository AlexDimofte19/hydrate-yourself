# Hydrate Maya 🪴💧

A native **iPhone + Apple Watch** SwiftUI hydration reminder app made for Maya — 100% local, zero servers, zero hosting, and packed with cozy plant-mom aesthetics, playful cartoon aqua animations, and affectionate roasts for soup/tea excuses.

## Features
- **Personalized Loading Screen**: Opens with a cozy temporary **"Hydrate Maya"** splash screen (*"made for the cutest slightly dehydrated plant mom that really needs to hydrate more"*) and animated aqua loading bar before gliding into her bottle.
- **Big 2.0 L Battery-Shaped Water Bottle**: Animated cartoon aqua waves, rising bubbles, measurement ticks (`0.5L`–`2.0L`), botanical sage leaves, and an expressive face that reacts as the bottle fills up.
- **Offline Hourly Reminders (10:00 AM – 10:00 PM)**: Scheduled locally with `UNUserNotificationCenter` — works completely offline in the background and mirrors automatically to her **Apple Watch** with interactive Watch buttons (*"Little sip (25 ml) 💧"*, *"Drank a glass (200 ml) 🥛"*, *"Make an excuse 😠"* — shuffles through all excuses!, *"In 15 mins 🙈"*).
- **Cute Logging Menu**:
  - **Water 💧**: Little Sip 💧 (25 ml), Half a Glass 🫧 (100 ml), Glass of Water 🥛 (200 ml), Full Bottle 🧴 (500 ml).
  - **Fruits 🥭**: Apple (156 ml), Banana (89 ml), Dragonfruit (168 ml), Mango (172 ml), Kiwi (63 ml).
  - **Teas 🍵**: Peppermint Tea, Matcha, Chamomile, Berry / Fruit Tea, and Green / Black Tea with **`-` / `+`** cup steppers (200 ml each).
  - **Excuses 😠**: Playful comebacks for *"But I had soup"*, *"I had tea this morning"*, *"Water tastes weird"*, and *"I'm not even thirsty"*.
- **Encouraging Cute Messages**: Pops up bouncy praise like *"the snacc has been watered 😌"*, *"proud of u"*, *"getting wet in here 😏"*, *"well done beby"*, *"thank u for watering the Maya"*, *"👀 cant wait to see your SUPER HYDRATED face"*, and more.
- **Phone-Only Weekly Analytics & Mac Export**: Swipe left on the iPhone screen (or tap **📊 Week**) to inspect Maya's last 7 days of hydration habits (7-day bar chart, total liters, daily average, 2L days, source breakdown, favorite tea/fruit), **Export CSV / JSON** straight to your Mac via AirDrop/Share Sheet, and **Refresh Analytics** for a fresh week.
- **Native Apple Watch Companion App**: Vertical-scroll Watch layout with the animated aqua battery bottle + main **Little Sip 💧 (+25 ml)** bar right under it, followed by clean labeled lists for **Water 💧** (all 4 options), **Fruits 🌿**, **Tea Cups 🍵** (`+/-`), and a shuffled *"Make an excuse 😠"* button synced live with her iPhone via `WatchConnectivity`.

---

## How to Install on Maya's iPhone & Apple Watch (100% Free with Your Mac)

### One-Time Setup (~5 minutes)
1. **Install Xcode (free)** from the Mac App Store on your Mac.
2. **Clone this repository** onto your Mac:
   ```bash
   git clone https://github.com/AlexDimofte19/hydrate-yourself.git
   cd hydrate-yourself
   open HydrateMaya.xcodeproj
   ```
3. **Sign in with your free Apple ID in Xcode**:
   - In Xcode menu bar: **Xcode → Settings → Accounts → `+` → Apple ID**.
   - Click **HydrateMaya** (blue project icon at the top of the left sidebar).
   - For **both** targets (`HydrateMaya` and `HydrateMayaWatch`):
     - Open **Signing & Capabilities**.
     - Check **Automatically manage signing**.
     - Under **Team**, pick your personal Apple ID (e.g. `Alex (Personal Team)`).
     - Change **Bundle Identifier** slightly so it's unique to your Apple ID (e.g. `com.alexdimofte.hydratemaya` for iOS, and `com.alexdimofte.hydratemaya.watchkitapp` for Watch — keep the Watch ID matching the iOS ID + `.watchkitapp`, and update `WKCompanionAppBundleIdentifier` in `HydrateMayaWatch/Info.plist` to match the iOS ID!).
4. **Enable Developer Mode on Maya's iPhone**:
   - Plug Maya's iPhone into your Mac with a USB cable and tap **Trust**.
   - On Maya's iPhone: **Settings → Privacy & Security → Developer Mode → On** (restarts iPhone once).
5. **Install & Run**:
   - At the top of Xcode, pick **HydrateMaya** as the scheme and **Maya's iPhone** as the destination, then press **Play (▶ / `⌘R`)**.
   - On Maya's iPhone, trust your developer certificate once: **Settings → General → VPN & Device Management → [Your Apple ID] → Trust**.
   - To also install the Watch companion app, switch the scheme to **HydrateMayaWatch** and select Maya's Apple Watch (paired to her iPhone), then press **Play (▶)**.
6. **Turn on Apple Watch Notifications**:
   - On Maya's iPhone, open the **Watch** app → **Notifications** → scroll down to **Hydrate Maya** → switch **ON**.
   - Test it immediately! Inside Hydrate Maya, tap the settings icon (`≡`) → **Send Test Alert in 5s**, then lock her iPhone — her Apple Watch will buzz in 5 seconds!

### Weekly 7-Day Refresh (Free Apple ID — ~10 seconds over Wi-Fi)
Because Apple expires free-signed apps after 7 days:
1. After the first USB setup, open **Xcode → Window → Devices and Simulators**, select Maya's iPhone, and check **Connect via network**.
2. Once every 7 days when Maya's iPhone is on the same Wi-Fi as your Mac (or plugged in), open `HydrateMaya.xcodeproj` and hit **Play (▶)**. It refreshes silently without deleting the app or any of her hydration data!
