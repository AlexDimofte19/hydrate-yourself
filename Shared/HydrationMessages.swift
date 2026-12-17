import Foundation

enum HydrationMessages {
    /// Hourly reminder notifications (10:00 AM – 10:00 PM) that also mirror to Maya's Apple Watch.
    static let hourlyReminders: [String] = [
        // User's exact favorites
        "hydration time",
        "looking awfully cute, how about you drink some water",
        "it is time to water the snacc (that's you, drink some water)",
        "drink pls",
        "your plants would want you to have some water",

        // Extra playful, cozy, Maya-personalized reminders
        "reminder: soup does NOT count as your daily water intake 🍲👀",
        "one cup of tea this morning is not a personality trait, drink water pls 🍵💧",
        "breaking news: local cutie dangerously close to turning into a cactus 🌵",
        "you are basically a houseplant with complicated emotions. water yourself 🪴💧",
        "yes water has no taste, yes you still have to drink it 😌💧",
        "sip check!! grab a glass before your monstera judges you 🌿",
        "battery is getting low, please pour some aqua into the Maya 🔋💦",
        "tiny sip? big sip? fruit? literally anything wet pls 🥭💧",
        "glowy skin alert ✨ a glass of water is calling your name",
        "your apple watch is buzzing because you're cute and probably dehydrated ⌚️💧",
        "hydrate or I'm telling your plants you've been neglecting yourself 🪴",
        "psst Maya... take 3 big sips right now, I'm watching 👀💧",
        "official girlfriend maintenance notice: refill tank immediately 🫧",
        "imagine how unstoppable a fully hydrated Maya would be 🌊✨",
        "don't make me send the hydration police 🚓💧 drink some water beby",
        "afternoon check-in: have you watered the snacc recently? 😌💧",
        "water tastes like being pretty and having zero headaches, take a sip 💧",
        "URGENT ALERT: scientists confirm Maya is currently 60% peppermint tea and 40% vibes. add water pls 🔬💧",
        "breaking: boyfriend files missing persons report for Maya's water bottle 🚨🧴",
        "weather forecast for Maya: 0% chance of rain, 100% chance you need a glass of water rn 🌦️💧",
        "breaking news: local houseplant threatens to move out unless Maya drinks water 🪴🧳",
        "PSA: your brain is literally a tiny wet sponge and right now it's looking crispy 🧠🧽💧",
        "scientists baffled as gorgeous woman attempts to survive on 1 cup of tea and sheer audacity 🍵🔍",
        "breaking: soup officially ruled NOT a beverage by the International Hydration Court ⚖️🍲",
        "hello this is your kidneys calling ☎️ we'd like to schedule a brief water meeting 💧",
        "emergency broadcast: the snacc is drying out!! deploy 200 ml immediately 🚨😌💦",
        "fun fact: humans are 70% water, Maya is currently polling at 12% and a mango 🥭📉",
        "breaking news: local cutie claims water 'tastes weird', refuses to elaborate, still needs a sip 😤💧",
        "matcha is definitely not just grass, but you still need actual water beby 🍵🌿💧",
        "your plants just formed a union and their #1 demand is that you take 3 sips right now 🪴✊💧",
        "patch notes for Maya v2.0: fixed headache bug by actually drinking a glass of water 🛠️💧",
        "hot girl check-in: have we had transparent liquid today or just vibes and chamomile? 🌼👀"
    ]

    /// Encouraging cute messages shown after drinking water or logging fruit/tea.
    static let encouragingPraise: [String] = [
        // User's exact favorites
        "the snacc has been watered 😌",
        "proud of u",
        "getting wet in here 😏",
        "well done beby",
        "thank u for watering the Maya",
        "👀 cant wait to see your SUPER HYDRATED face",

        // Extra cute & funny praise
        "look at you thriving like a freshly misted fern 🌿✨",
        "10/10 hydration queen behavior 👑💧",
        "your plants are literally cheering right now 🪴👏",
        "moisture levels: immaculate 🫧😌",
        "who is this hydrated goddess?? oh wait it's Maya 💕",
        "sipping like a champion, no soup excuses needed 💧✨",
        "battery charging... cuteness overloading 🔋💖",
        "look at that aqua level going UP 📈🫧",
        "your cells are throwing a tiny pool party rn 🏊‍♀️💧",
        "certified good girl hydration moment 😌💦",
        "even without flavor, you crushed it 🌟💧",
        "the glow is literally loading... ✨💧"
    ]

    static let fruitPraise: [String] = [
        "the snacc ate a snacc 😌🍓",
        "thank u for watering the Maya (the fruity way 🥭✨)",
        "juicy choice beby, proud of u 💚",
        "nature's sneaky water bottle 🌿💧",
        "getting wet in here 😏 (from fruit juice obviously)",
        "👀 cant wait to see your SUPER HYDRATED face"
    ]

    static let teaPraise: [String] = [
        "tea counts 😌 pls still drink water",
        "cozy leaf-water logged 🍵 proud of u",
        "the snacc has been warm-watered 😌🫖",
        "well done beby, very cozy plant-mom energy 🌿🍵",
        "thank u for watering the Maya (fancy edition 🫖✨)"
    ]

    static let goalReachedMessages: [String] = [
        "2 LITERS!! FULL BATTERY!! THE SNACC IS OFFICIALLY SUPER HYDRATED 🔋🌊👑",
        "100% CHARGED!! 👀 cant wait to see your SUPER HYDRATED face today!!",
        "YOU DID IT MAYA!! 2.0 L COMPLETE!! your plants bow down to you 🪴👑💧"
    ]

    static func randomPraise(for category: HydrationCategory, reachedGoal: Bool) -> String {
        if reachedGoal {
            return goalReachedMessages.randomElement() ?? "2 LITERS!! well done beby 🔋💧"
        }
        switch category {
        case .water:
            return encouragingPraise.randomElement() ?? "the snacc has been watered 😌"
        case .fruit:
            // Mix general praise + fruit praise so all signature quotes appear often
            let pool = encouragingPraise + fruitPraise
            return pool.randomElement() ?? "proud of u"
        case .tea:
            let pool = teaPraise + Array(encouragingPraise.prefix(6))
            return pool.randomElement() ?? "well done beby"
        case .excuse:
            return "nice try Maya 😌"
        }
    }

    static func bottleMoodText(for progress: Double) -> (face: String, caption: String) {
        switch progress {
        case ..<0.01:
            return ("🥺", "basically a cute cactus rn 🌵")
        case 0.01..<0.25:
            return ("🥱", "low battery — water the snacc!")
        case 0.25..<0.55:
            return ("🙂", "warming up, keep sipping 🌿")
        case 0.55..<0.85:
            return ("😌", "nicely watered houseplant ✨")
        case 0.85..<1.0:
            return ("🥰", "so close to 2L beby!!")
        default:
            return ("🤩", "SUPER HYDRATED QUEEN 👑💧")
        }
    }
}
