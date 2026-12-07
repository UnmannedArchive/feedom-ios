import Foundation

/// Topic list for Discover, copied from the extension's content/topics.js.
/// A topic counts as "usual" when its keywords show up in the user's own topic chips
/// or in two or more feed titles; Discover only shows topics that aren't usual.
struct Topic: Codable {
    let name: String
    let group: String
    let query: String
    let keys: [String]
}

enum Topics {
    static let all: [Topic] = [
        Topic(name: "Woodworking", group: "Making", query: "woodworking for beginners", keys: ["woodworking", "carpentry", "lathe", "woodwork"]),
        Topic(name: "Pottery", group: "Making", query: "pottery wheel throwing", keys: ["pottery", "ceramic", "clay"]),
        Topic(name: "Knitting", group: "Making", query: "knitting tutorial", keys: ["knit", "crochet", "yarn"]),
        Topic(name: "Gardening", group: "Making", query: "small space gardening", keys: ["garden", "plant", "seed", "compost"]),
        Topic(name: "Bike repair", group: "Making", query: "bike repair basics", keys: ["bike repair", "bicycle", "cycling"]),
        Topic(name: "Origami", group: "Making", query: "origami step by step", keys: ["origami", "paper folding"]),
        Topic(name: "Astronomy", group: "Science", query: "astronomy explained", keys: ["astronomy", "telescope", "galaxy", "planet", "nasa", "space"]),
        Topic(name: "Marine life", group: "Science", query: "deep sea creatures documentary", keys: ["ocean", "marine", "shark", "whale", "reef"]),
        Topic(name: "Geology", group: "Science", query: "geology rocks and minerals", keys: ["geology", "volcano", "mineral", "earthquake"]),
        Topic(name: "Birdwatching", group: "Science", query: "birdwatching for beginners", keys: ["bird", "birding"]),
        Topic(name: "Mycology", group: "Science", query: "mushrooms and fungi", keys: ["mushroom", "fungi", "mycology"]),
        Topic(name: "Math puzzles", group: "Science", query: "math puzzles explained", keys: ["math", "puzzle", "theorem", "numberphile"]),
        Topic(name: "Ancient history", group: "Culture", query: "ancient civilizations history", keys: ["ancient", "rome", "egypt", "history"]),
        Topic(name: "Architecture", group: "Culture", query: "architecture design explained", keys: ["architecture", "building design", "architect"]),
        Topic(name: "Jazz", group: "Culture", query: "jazz history and listening guide", keys: ["jazz", "saxophone", "swing"]),
        Topic(name: "Classical music", group: "Culture", query: "classical music for beginners", keys: ["classical", "orchestra", "symphony", "piano concerto"]),
        Topic(name: "Poetry", group: "Culture", query: "poetry readings", keys: ["poem", "poetry", "spoken word"]),
        Topic(name: "Folk dance", group: "Culture", query: "folk dance around the world", keys: ["folk dance", "dance"]),
        Topic(name: "Languages", group: "Culture", query: "learn a new language basics", keys: ["language", "learn spanish", "learn japanese", "linguistics"]),
        Topic(name: "Bread baking", group: "Food", query: "sourdough bread baking", keys: ["bread", "sourdough", "baking"]),
        Topic(name: "Street food", group: "Food", query: "street food around the world", keys: ["street food", "food tour"]),
        Topic(name: "Fermentation", group: "Food", query: "fermentation at home", keys: ["ferment", "kimchi", "kombucha", "pickle"]),
        Topic(name: "Tea culture", group: "Food", query: "tea ceremony and tea culture", keys: ["tea", "matcha"]),
        Topic(name: "Rock climbing", group: "Outdoors", query: "rock climbing technique", keys: ["climbing", "bouldering"]),
        Topic(name: "Sailing", group: "Outdoors", query: "learn to sail", keys: ["sailing", "sailboat", "yacht"]),
        Topic(name: "Chess", group: "Outdoors", query: "chess strategy explained", keys: ["chess", "gambit", "grandmaster"]),
        Topic(name: "Hiking", group: "Outdoors", query: "scenic hiking trails", keys: ["hiking", "trail", "backpacking"]),
        Topic(name: "Table tennis", group: "Outdoors", query: "table tennis highlights", keys: ["table tennis", "ping pong"]),
        Topic(name: "Skateboarding", group: "Outdoors", query: "skateboarding tricks", keys: ["skate", "skateboard"]),
        Topic(name: "Philosophy", group: "Ideas", query: "philosophy explained simply", keys: ["philosophy", "stoic", "nietzsche", "plato"]),
        Topic(name: "Urban planning", group: "Ideas", query: "urban planning and cities", keys: ["urban", "city planning", "transit"]),
        Topic(name: "Economics", group: "Ideas", query: "economics explained", keys: ["economy", "economics", "inflation", "market"]),
        Topic(name: "Psychology", group: "Ideas", query: "psychology research explained", keys: ["psychology", "brain", "behavior"]),
        Topic(name: "Design history", group: "Ideas", query: "history of graphic design", keys: ["graphic design", "typography", "bauhaus"]),
        Topic(name: "Calligraphy", group: "Skills", query: "calligraphy for beginners", keys: ["calligraphy", "lettering"]),
        Topic(name: "Magic tricks", group: "Skills", query: "magic tricks revealed", keys: ["magic trick", "magician", "card trick"]),
        Topic(name: "Sign language", group: "Skills", query: "learn sign language basics", keys: ["sign language", "asl"]),
        Topic(name: "Home repair", group: "Skills", query: "home repair basics", keys: ["diy", "home repair", "plumbing"]),
        Topic(name: "Photography", group: "Skills", query: "photography composition tips", keys: ["photography", "camera", "lens"]),
        Topic(name: "Drawing", group: "Skills", query: "drawing for beginners", keys: ["drawing", "sketch", "illustration"]),
    ]
}
