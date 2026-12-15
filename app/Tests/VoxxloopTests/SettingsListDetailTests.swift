import SwiftUI
import Testing

@testable import Voxxloop

/// The arrow keys in the list of a settings page.
@MainActor
struct SettingsListDetailTests {
    private typealias List = SettingsListDetail<Int, EmptyView, EmptyView, EmptyView, EmptyView>

    @Test(arguments: [
        (Int?(2), MoveCommandDirection.down, Int?(3)), (2, .up, 1), (3, .down, nil), (1, .up, nil),
        (nil, .down, 1), (nil, .up, 3), (9, .down, 1), (2, .left, nil),
    ])
    func movesToTheNeighbour(selection: Int?, direction: MoveCommandDirection, expected: Int?) {
        #expect(List.neighbour(of: selection, in: [1, 2, 3], direction: direction) == expected)
    }

    @Test func emptyListHasNoNeighbour() {
        #expect(List.neighbour(of: nil, in: [], direction: .down) == nil)
    }
}
