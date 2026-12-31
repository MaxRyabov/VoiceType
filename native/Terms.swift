import Foundation

/// Optional spelling hints. Never substitute unqualified «кодекс».
enum Terms {
    static func apply(_ text: String) -> String {
        let rules = [
            (#"(?i)\bджир(?:ой|е|у|а)\b"#, "Jira"),
            (#"(?i)\bкейклок(?:ом|е|а|у)?\b"#, "Keycloak"),
            (#"(?i)\b(запусти|открой|обнови) кодекс\b"#, "$1 Codex"),
            (#"(?i)\bкубернетес\b"#, "Kubernetes")
        ]
        return rules.reduce(text) { value, rule in
            value.replacingOccurrences(of: rule.0, with: rule.1, options: .regularExpression)
        }
    }
}
