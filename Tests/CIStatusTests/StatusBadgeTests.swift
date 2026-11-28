import Foundation
import XCTest
@testable import CIStatus

final class StatusBadgeTests: XCTestCase {
    func testMenuBarImageFitsTwoBadges() {
        let image = StatusBarBadgeRenderer.image(for: [.success, .failure], phase: 0)

        XCTAssertEqual(image.size, NSSize(width: 48, height: 22))
    }

    func testMainFailureAndPassingPullRequestHaveSeparateStatuses() throws {
        let main = try run(id: 1, branch: "main", event: "push", conclusion: "failure")
        var pullRequest = try run(id: 2, branch: "feature", event: "pull_request", conclusion: "success")
        pullRequest.pullRequestState = "open"

        XCTAssertEqual(BranchStatus(branch: "main", runs: [main, pullRequest]).statusKind, .failure)
        XCTAssertEqual(PullRequestStatus(runs: [main, pullRequest]).statusKind, .success)
    }

    func testPullRequestFailureDoesNotTurnMainRed() throws {
        let main = try run(id: 1, branch: "main", event: "push", conclusion: "success")
        var pullRequest = try run(id: 2, branch: "feature", event: "pull_request", conclusion: "failure")
        pullRequest.pullRequestState = "open"

        XCTAssertEqual(BranchStatus(branch: "main", runs: [main, pullRequest]).statusKind, .success)
        XCTAssertEqual(PullRequestStatus(runs: [main, pullRequest]).statusKind, .failure)
    }

    func testClosedPullRequestDoesNotAffectPullRequestBadge() throws {
        var pullRequest = try run(id: 1, branch: "feature", event: "pull_request", conclusion: "failure")
        pullRequest.pullRequestState = "closed"

        XCTAssertEqual(PullRequestStatus(runs: [pullRequest]).statusKind, .cancelled)
    }

    func testRunningPullRequestUsesRunningBadge() throws {
        var pullRequest = try run(id: 1, branch: "feature", event: "pull_request", status: "in_progress")
        pullRequest.pullRequestState = "open"

        XCTAssertEqual(PullRequestStatus(runs: [pullRequest]).statusKind, .running)
    }

    private func run(id: Int, branch: String, event: String, status: String = "completed", conclusion: String? = nil) throws -> WorkflowRun {
        let fields: [String: Any] = [
            "id": id,
            "name": "Build",
            "event": event,
            "status": status,
            "conclusion": conclusion as Any? ?? NSNull(),
            "head_branch": branch,
            "head_sha": "sha\(id)",
            "html_url": "https://github.com/example/repo/actions/runs/\(id)",
            "created_at": "2026-11-28T12:00:00Z",
            "updated_at": "2026-11-28T12:01:00Z"
        ]
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        var run = try decoder.decode(WorkflowRun.self, from: JSONSerialization.data(withJSONObject: fields))
        run.sourceRepository = "example/repo"
        return run
    }
}
