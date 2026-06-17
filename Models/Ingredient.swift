import Foundation

struct Ingredient: Identifiable, Equatable, Codable {
    let id: String
    let displayName: String
    let nameNl: String
    let normalizedName: String
    let category: String
    let subcategory: String
    let form: String
    let aliases: [String]
    let popularityScore: Int
    let isActive: Bool
    let localeTags: [String]
    let dietTags: [String]
    let amount: String

    init(
        id: String = UUID().uuidString,
        name: String? = nil,
        displayName: String? = nil,
        nameNl: String? = nil,
        normalizedName: String? = nil,
        category: String = "",
        subcategory: String = "",
        form: String = "",
        aliases: [String] = [],
        popularityScore: Int = 0,
        isActive: Bool = true,
        localeTags: [String] = [],
        dietTags: [String] = [],
        amount: String = ""
    ) {
        let resolvedName = name?.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedDisplayName = displayName?.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedNameNl = nameNl?.trimmingCharacters(in: .whitespacesAndNewlines)
        let fallbackName = resolvedDisplayName?.isEmpty == false
            ? resolvedDisplayName!
            : (resolvedName?.isEmpty == false ? resolvedName! : (resolvedNameNl?.isEmpty == false ? resolvedNameNl! : "Ingredient"))
        let resolvedNormalizedName = normalizedName?.trimmingCharacters(in: .whitespacesAndNewlines)
        let catalogAliases = aliases.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

        self.id = id
        self.displayName = fallbackName
        self.nameNl = resolvedNameNl?.isEmpty == false ? resolvedNameNl! : fallbackName
        self.normalizedName = resolvedNormalizedName?.isEmpty == false
            ? resolvedNormalizedName!
            : Self.normalizedSearchText(from: self.nameNl)
        self.category = category
        self.subcategory = subcategory
        self.form = form
        self.aliases = catalogAliases
        self.popularityScore = popularityScore
        self.isActive = isActive
        self.localeTags = localeTags
        self.dietTags = dietTags
        self.amount = amount
    }

    var name: String {
        displayName
    }

    func localizedName(for language: AppLanguage) -> String {
        switch language {
        case .english:
            return displayName
        case .dutch:
            return nameNl.isEmpty ? displayName : nameNl
        }
    }

    var searchableTerms: [String] {
        Array(
            Set(
                ([displayName, nameNl, normalizedName] + aliases)
                    .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                    .filter { !$0.isEmpty }
            )
        )
    }

    func matches(query: String) -> Bool {
        let normalizedQuery = Self.normalizedSearchText(from: query)
        guard !normalizedQuery.isEmpty else { return isActive }

        return searchableTerms.contains { term in
            Self.normalizedSearchText(from: term).contains(normalizedQuery)
        }
    }

    func matchPriority(for query: String) -> Int {
        let normalizedQuery = Self.normalizedSearchText(from: query)
        guard !normalizedQuery.isEmpty else { return 3 }

        let normalizedTerms = searchableTerms.map(Self.normalizedSearchText(from:))

        if normalizedTerms.contains(normalizedQuery) {
            return 0
        }

        if normalizedTerms.contains(where: { $0.hasPrefix(normalizedQuery) }) {
            return 1
        }

        if normalizedTerms.contains(where: { $0.contains(normalizedQuery) }) {
            return 2
        }

        return 3
    }

    static func normalizedSearchText(from text: String) -> String {
        text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
            .lowercased()
            .replacingOccurrences(of: "@", with: "")
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case displayName
        case nameNl
        case normalizedName
        case category
        case subcategory
        case form
        case aliases
        case popularityScore
        case isActive
        case localeTags
        case dietTags
        case amount
        case name
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        self.init(
            id: try container.decodeIfPresent(String.self, forKey: .id) ?? UUID().uuidString,
            name: try container.decodeIfPresent(String.self, forKey: .name),
            displayName: try container.decodeIfPresent(String.self, forKey: .displayName)
                ?? container.decodeIfPresent(String.self, forKey: .name),
            nameNl: try container.decodeIfPresent(String.self, forKey: .nameNl),
            normalizedName: try container.decodeIfPresent(String.self, forKey: .normalizedName),
            category: try container.decodeIfPresent(String.self, forKey: .category) ?? "",
            subcategory: try container.decodeIfPresent(String.self, forKey: .subcategory) ?? "",
            form: try container.decodeIfPresent(String.self, forKey: .form) ?? "",
            aliases: try container.decodeIfPresent([String].self, forKey: .aliases) ?? [],
            popularityScore: try container.decodeIfPresent(Int.self, forKey: .popularityScore) ?? 0,
            isActive: try container.decodeIfPresent(Bool.self, forKey: .isActive) ?? true,
            localeTags: try container.decodeIfPresent([String].self, forKey: .localeTags) ?? [],
            dietTags: try container.decodeIfPresent([String].self, forKey: .dietTags) ?? [],
            amount: try container.decodeIfPresent(String.self, forKey: .amount) ?? ""
        )
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(displayName, forKey: .displayName)
        try container.encode(nameNl, forKey: .nameNl)
        try container.encode(normalizedName, forKey: .normalizedName)
        try container.encode(category, forKey: .category)
        try container.encode(subcategory, forKey: .subcategory)
        if !form.isEmpty {
            try container.encode(form, forKey: .form)
        }
        try container.encode(aliases, forKey: .aliases)
        try container.encode(popularityScore, forKey: .popularityScore)
        try container.encode(isActive, forKey: .isActive)
        try container.encode(localeTags, forKey: .localeTags)
        try container.encode(dietTags, forKey: .dietTags)

        if !amount.isEmpty {
            try container.encode(amount, forKey: .amount)
        }
    }
}
