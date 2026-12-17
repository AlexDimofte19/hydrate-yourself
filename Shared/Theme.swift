import SwiftUI

/// Cozy plant-mom palette (warm cream, beige, botanical sage green)
/// paired with playful cartoon aqua water tones.
enum MayaTheme {
    // Cozy warm cream & beige backgrounds
    static let creamBackground = Color(red: 0.980, green: 0.961, blue: 0.922) // #FAF5EB
    static let beigeCard = Color(red: 0.945, green: 0.914, blue: 0.855)       // #F1E9DA
    static let warmBorder = Color(red: 0.863, green: 0.820, blue: 0.745)      // #DCD1BE

    // Botanical plant-mom sage & forest greens
    static let sageLight = Color(red: 0.851, green: 0.902, blue: 0.835)       // #D9E6D5
    static let sagePrimary = Color(red: 0.486, green: 0.616, blue: 0.467)     // #7C9D77
    static let forestText = Color(red: 0.184, green: 0.267, blue: 0.200)      // #2F4433
    static let mutedLeafText = Color(red: 0.392, green: 0.471, blue: 0.400)   // #647866

    // Warm terracotta / blush accents for cute touches
    static let terracotta = Color(red: 0.788, green: 0.541, blue: 0.420)      // #C98A6B
    static let blush = Color(red: 0.965, green: 0.816, blue: 0.808)           // #F6D0CE

    // Playful cartoon aqua colors (Alex's favorite!)
    static let aquaFoam = Color(red: 0.847, green: 0.984, blue: 0.996)        // #D8FBFE
    static let aquaLight = Color(red: 0.451, green: 0.898, blue: 0.945)       // #73E5F1
    static let aquaPrimary = Color(red: 0.204, green: 0.776, blue: 0.847)     // #34C6D8
    static let aquaDeep = Color(red: 0.098, green: 0.596, blue: 0.682)        // #1998AE

    // Dark-friendly watch surfaces
    static let watchBackground = Color(red: 0.102, green: 0.137, blue: 0.110) // Deep cozy sage-charcoal
    static let watchCard = Color(red: 0.157, green: 0.204, blue: 0.165)

    static var waterGradient: LinearGradient {
        LinearGradient(
            colors: [aquaLight, aquaPrimary, aquaDeep],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    static var cozyBackgroundGradient: LinearGradient {
        LinearGradient(
            colors: [creamBackground, Color(red: 0.953, green: 0.937, blue: 0.890)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}
