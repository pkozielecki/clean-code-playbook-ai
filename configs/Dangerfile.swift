// Dangerfile from Clean Code Playbook Kit 0.1.0
// https://github.com/pkozielecki/clean-code-playbook-ai
//
// Runs on pull requests with Danger Swift: https://github.com/danger/swift

import Danger
import Foundation

let danger = Danger()
let pullRequest = danger.github.pullRequest

// Reviewers engage with 500 lines. They skim 5,000. (Clean Code Playbook, tip 29)
let changedLines = (pullRequest.additions ?? 0) + (pullRequest.deletions ?? 0)
if changedLines > 500 {
    warn(
        "This pull request changes \(changedLines) lines, generated files included. "
            + "If most of them aren't generated, consider splitting it into smaller, reviewable steps."
    )
}

// A description tells the reviewer where to start.
let description = (pullRequest.body ?? "").replacingOccurrences(of: "\r\n", with: "\n")
if description.trimmingCharacters(in: .whitespacesAndNewlines).count < 50 {
    warn("Please add a description: what changes, why, and how you proved it works.")
}

// Every claim comes with what was observed, and what wasn't checked.
func section(_ title: String, in body: String) -> String? {
    guard let start = body.range(of: "## \(title)") else { return nil }
    let rest = body[start.upperBound...]
    let end = rest.range(of: "\n## ")?.lowerBound ?? rest.endIndex
    return String(rest[..<end])
        .replacingOccurrences(of: "<!--[\\s\\S]*?-->", with: "", options: .regularExpression)
        .trimmingCharacters(in: .whitespacesAndNewlines)
}

for title in ["Proof (observed)", "Not verified"] where section(title, in: description)?.isEmpty ?? true {
    warn("Fill in the \"\(title)\" section of the description: what you saw, and what you didn't check.")
}

// Changed logic gets tests.
let touchedFiles = danger.git.modifiedFiles + danger.git.createdFiles
let swiftFiles = touchedFiles.filter { $0.hasSuffix(".swift") }
let testFiles = swiftFiles.filter { $0.contains("Tests/") }
let notSources = ["Package.swift", "Dangerfile.swift"]
let sourceFiles = swiftFiles.filter {
    !$0.contains("Tests/") && !notSources.contains(URL(fileURLWithPath: $0).lastPathComponent)
}

if !sourceFiles.isEmpty, testFiles.isEmpty {
    warn("Swift sources changed, but no tests did. If that's intentional, say why in the description.")
}
