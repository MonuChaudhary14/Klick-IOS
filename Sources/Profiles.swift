import Foundation

public struct Profiles {
    public static let all: [SwitchProfile] = [
        // Signature (12)
        SwitchProfile(id: "silent", name: "Silent", kind: .signature, feel: "silent", color: "#3A3F4B", blurb: "No switch sound. Only custom per-key sounds play."),
        SwitchProfile(id: "creme", name: "Ivory Cream", kind: .signature, feel: "linear", color: "#F4E3C3", blurb: "POM-cream linears on a brass plate."),
        SwitchProfile(id: "holythock", name: "Sacred Thock", kind: .signature, feel: "tactile", color: "#E8663D", blurb: "Panda-style tactile, the hype legend."),
        SwitchProfile(id: "onyx", name: "Smoked Ink", kind: .signature, feel: "linear", color: "#4E4668", blurb: "Smoked ink-style linears, polycarbonate."),
        SwitchProfile(id: "tealwave", name: "Tidal Teal", kind: .signature, feel: "linear", color: "#1FA6A0", blurb: "Heavy teal linears, buttery and tight."),
        SwitchProfile(id: "cashmere", name: "Merino", kind: .signature, feel: "linear", color: "#D9BFA9", blurb: "Soft wool-smooth linears, gasket mount."),
        SwitchProfile(id: "marbleclack", name: "Alabaster", kind: .signature, feel: "linear", color: "#E9EEF5", blurb: "Long-pole switches, bright modern clack."),
        SwitchProfile(id: "boxthunder", name: "Storm Bar", kind: .signature, feel: "clicky", color: "#24406E", blurb: "Thick click bars. The loudest in the room."),
        SwitchProfile(id: "model87", name: "Classic '87", kind: .signature, feel: "clicky", color: "#CFC6B0", blurb: "Buckling springs on curved steel."),
        SwitchProfile(id: "dome45", name: "Cloud Dome", kind: .signature, feel: "tactile", color: "#B7C6DA", blurb: "Electro-capacitive domes. Pure thup."),
        SwitchProfile(id: "blueleaf", name: "Azure Leaf", kind: .signature, feel: "clicky", color: "#3C7FC4", blurb: "Vintage leaf-spring click, sweet and dry."),
        SwitchProfile(id: "officeblue", name: "Cobalt Click", kind: .signature, feel: "clicky", color: "#4C8DF6", blurb: "Classic clicky blue switches, crisp and bright."),
        SwitchProfile(id: "brownbump", name: "Cocoa Bump", kind: .signature, feel: "tactile", color: "#8A5A3C", blurb: "Gentle tactile bump, reliable and warm."),
        SwitchProfile(id: "lofi", name: "Lo-Fi Tape", kind: .signature, feel: "linear", color: "#A98467", blurb: "Warm, slightly saturated vintage keystrokes with analog tape bloom."),

        // Linear (13)
        SwitchProfile(id: "pudding", name: "Mochi", kind: .linear, feel: "linear", color: "#F6C2D9", blurb: "Soft bouncy linears with a rounded bottom out."),
        SwitchProfile(id: "marble", name: "Slate", kind: .linear, feel: "linear", color: "#DDE3EA", blurb: "Dense stone-like clack on an aluminum tray."),
        SwitchProfile(id: "raindrop", name: "Dewdrop", kind: .linear, feel: "linear", color: "#8FD3F4", blurb: "Clean wet tap, like raindrops on glass."),
        SwitchProfile(id: "graphite", name: "Carbon", kind: .linear, feel: "linear", color: "#6E7480", blurb: "Dark dry linears, dampened and muted."),
        SwitchProfile(id: "velvet", name: "Satin", kind: .linear, feel: "linear", color: "#B79CED", blurb: "Lush cushioned bottom-out, whisper smooth."),
        SwitchProfile(id: "porcelain", name: "Ceramic", kind: .linear, feel: "linear", color: "#F4F0E6", blurb: "High-pitched glossy snap on ceramic keycaps."),
        SwitchProfile(id: "nougat", name: "Caramel", kind: .linear, feel: "linear", color: "#F3DFC1", blurb: "Chewy, thick bottom-out with dampened housing."),
        SwitchProfile(id: "obsidian", name: "Basalt", kind: .linear, feel: "linear", color: "#6A638C", blurb: "Ultra-heavy linears, pure obsidian silence."),
        SwitchProfile(id: "jade", name: "Emerald", kind: .linear, feel: "linear", color: "#5FC9A0", blurb: "Polished gem-like strike, clean and pristine."),
        SwitchProfile(id: "silk", name: "Loom", kind: .linear, feel: "linear", color: "#E8A0BF", blurb: "Factory lubed perfection, glides effortlessly."),
        SwitchProfile(id: "glacier", name: "Frost", kind: .linear, feel: "linear", color: "#B9DDF0", blurb: "Icy cold crystalline impact, crisp high pitch."),
        SwitchProfile(id: "moss", name: "Fern", kind: .linear, feel: "linear", color: "#7C9A63", blurb: "Soft damp forest floor, cushioned and muted."),
        SwitchProfile(id: "sonata", name: "Chopin", kind: .linear, feel: "linear", color: "#FBF7EF", blurb: "Acoustic piano key sensation, harmonic depth."),
        SwitchProfile(id: "matcha", name: "Matcha", kind: .linear, feel: "linear", color: "#7FB069", blurb: "Creamy matcha-lubed POM linears with a warm, milky bottom-out."),

        // Tactile (9)
        SwitchProfile(id: "walnut", name: "Mahogany", kind: .tactile, feel: "tactile", color: "#A9744F", blurb: "Deep wooden acoustic resonance, organic feel."),
        SwitchProfile(id: "bubble", name: "Soda Pop", kind: .tactile, feel: "tactile", color: "#7FE3C4", blurb: "Poppy rounded bump, airy and playful."),
        SwitchProfile(id: "biscuit", name: "Shortbread", kind: .tactile, feel: "tactile", color: "#D9A566", blurb: "Crisp buttery snap, satisfying tactile release."),
        SwitchProfile(id: "boulder", name: "Granite", kind: .tactile, feel: "tactile", color: "#8C9A5B", blurb: "Heavy tactile weight, rock-solid impact."),
        SwitchProfile(id: "panther", name: "Lynx", kind: .tactile, feel: "tactile", color: "#9A78C9", blurb: "Stealthy prowl with a sudden sharp pounce."),
        SwitchProfile(id: "truffle", name: "Espresso", kind: .tactile, feel: "tactile", color: "#A67C64", blurb: "Rich and earthy bottom out, thick silicone dampener."),
        SwitchProfile(id: "kumo", name: "Nimbus", kind: .tactile, feel: "tactile", color: "#C9D4E8", blurb: "Floating on clouds, feathered light tactile."),
        SwitchProfile(id: "ember", name: "Cinder", kind: .tactile, feel: "tactile", color: "#E2703A", blurb: "Warm crackling snap, energetic tactile feedback."),
        SwitchProfile(id: "amber", name: "Amber", kind: .tactile, feel: "tactile", color: "#E09F3E", blurb: "Crisp resin-housing tactile with a snappy mid-stroke bump."),

        // Clicky (10)
        SwitchProfile(id: "firefly", name: "Spark", kind: .clicky, feel: "clicky", color: "#5B8DEF", blurb: "Quick high click, energetic and responsive."),
        SwitchProfile(id: "switchblade", name: "Stiletto", kind: .clicky, feel: "clicky", color: "#233A77", blurb: "Metallic sharp click, instant tactile feedback."),
        SwitchProfile(id: "telegraph", name: "Morse", kind: .clicky, feel: "clicky", color: "#C9C3B1", blurb: "Vintage mechanical chatter, tactile and rhythmic."),
        SwitchProfile(id: "typist", name: "Underwood", kind: .clicky, feel: "clicky", color: "#E4572E", blurb: "Author’s typewriter snap with ringing mechanical echo."),
        SwitchProfile(id: "ratchet", name: "Clockwork", kind: .clicky, feel: "clicky", color: "#9AA3B2", blurb: "Precision gear click, engineered perfection."),
        SwitchProfile(id: "beamline", name: "Beamspring", kind: .clicky, feel: "clicky", color: "#D8CFB4", blurb: "Beam spring recreation, legendary vintage feel."),
        SwitchProfile(id: "canary", name: "Songbird", kind: .clicky, feel: "clicky", color: "#3F8FD2", blurb: "Singing click leaf, light touch and musical chirp."),
        SwitchProfile(id: "dynamo", name: "Solenoid", kind: .clicky, feel: "clicky", color: "#7A5C3E", blurb: "Industrial solenoid impact, heavy-duty punch."),
        SwitchProfile(id: "jadeclick", name: "Jade Click", kind: .clicky, feel: "clicky", color: "#2EC4B6", blurb: "Thick click-bar jade switches with a glassy double-click snap."),
        SwitchProfile(id: "mech99", name: "Cyber '99", kind: .clicky, feel: "clicky", color: "#7209B7", blurb: "Retro 90s terminal springs with a sharp metallic ping."),

        // Playful (6)
        SwitchProfile(id: "arcade", name: "Cabinet", kind: .playful, feel: "playful", color: "#FF4D6D", blurb: "Chunky arcade microswitches, pure nostalgic fun."),
        SwitchProfile(id: "pond", name: "Ripple", kind: .playful, feel: "playful", color: "#6BBF59", blurb: "Gentle water ripples on every keystroke."),
        SwitchProfile(id: "pixel", name: "Chiptune", kind: .playful, feel: "playful", color: "#FFD23F", blurb: "8-bit retro gaming blips, crunchy synth tones."),
        SwitchProfile(id: "marimba", name: "Xylophone", kind: .playful, feel: "playful", color: "#C8553D", blurb: "Wooden percussive resonance, musical typing."),
        SwitchProfile(id: "bubblewrap", name: "Airpop", kind: .playful, feel: "playful", color: "#A8E6E1", blurb: "Unstoppable bubble-popping satisfaction."),
        SwitchProfile(id: "raygun", name: "Blaster", kind: .playful, feel: "playful", color: "#8A5BFF", blurb: "Pew pew retro laser blasters on every letter."),
        SwitchProfile(id: "kalimba", name: "Mbira", kind: .playful, feel: "playful", color: "#E9B44C", blurb: "Thumb piano tines, tuned melodic keyboard."),
        SwitchProfile(id: "bamboo", name: "Bamboo", kind: .playful, feel: "playful", color: "#A7C957", blurb: "Hollow bamboo woodblock taps with organic pitch variation.")
    ]

    /// Built-in or custom switch with this id; falls back to the first built-in switch.
    @MainActor
    public static func find(_ id: String) -> SwitchProfile {
        all.first { $0.id == id } ?? CustomSoundStore.shared.find(id) ?? all[0]
    }
}
