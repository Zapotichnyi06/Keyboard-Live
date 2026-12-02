import Foundation

extension SupportedLanguage {
    var letterRows: [[String]] {
        switch self {
        case .english:
            return [
                Array("qwertyuiop").map(String.init),
                Array("asdfghjkl").map(String.init),
                Array("zxcvbnm").map(String.init) + [",", "."]
            ]
        case .french:
            return [
                Array("azertyuiop").map(String.init),
                Array("qsdfghjklm").map(String.init),
                Array("wxcvbn").map(String.init) + [",", "?", "!"]
            ]
        case .russian:
            return [
                Array("йцукенгшщзх").map(String.init),
                Array("фывапролджэ").map(String.init),
                Array("ячсмитьбю").map(String.init)
            ]
        case .ukrainian:
            return [
                Array("йцукенгшщзхї").map(String.init),
                Array("фівапролджє").map(String.init),
                Array("ячсмитьбю").map(String.init)
            ]
        }
    }

    func alternate(for character: String) -> String? {
        switch (self, character.lowercased()) {
        case (.russian, "е"): return "ё"
        case (.russian, "ь"): return "ъ"
        case (.ukrainian, "г"): return "ґ"
        case (.french, "a"): return "à"
        case (.french, "c"): return "ç"
        case (.french, "e"): return "é"
        case (.french, "i"): return "î"
        case (.french, "o"): return "ô"
        case (.french, "u"): return "ù"
        default: return nil
        }
    }
}


extension SupportedLanguage {
    func alternates(for character: String) -> [String] {
        switch (self, character.lowercased()) {
        case (.french, "a"): return ["à", "â", "æ"]
        case (.french, "e"): return ["é", "è", "ê", "ë"]
        case (.french, "i"): return ["î", "ï"]
        case (.french, "o"): return ["ô", "œ"]
        case (.french, "u"): return ["ù", "û", "ü"]
        case (.french, "y"): return ["ÿ"]
        default: return alternate(for: character).map { [$0] } ?? []
        }
    }
}
