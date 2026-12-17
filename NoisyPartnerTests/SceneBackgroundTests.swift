import Testing
@testable import NoisyPartner

@Test func crowdComposition() {
    let w = SceneBackground.walkers(seed: 7)
    #expect(w.count == 54)
    #expect(w.filter { $0.row == .far }.count == 20)
    #expect(w.filter { $0.row == .mid }.count == 18)
    #expect(w.filter { $0.row == .near }.count == 16)
    for row in [Walker.Row.far, .mid, .near] {
        let r = w.filter { $0.row == row }
        #expect(abs(r.filter { $0.direction == .right }.count - r.filter { $0.direction == .left }.count) <= 1)
    }
}

@Test func sceneIndexCycles() {
    #expect(SceneBackground.sceneIndex(at: 0) == 0)
    #expect(SceneBackground.sceneIndex(at: 7) == 1)
    #expect(SceneBackground.sceneIndex(at: 13) == 2)
    #expect(SceneBackground.sceneIndex(at: 19) == 3)
    #expect(SceneBackground.sceneIndex(at: 25) == 0)
}

@Test func scenesFadeInAndOut() {
    #expect(SceneBackground.sceneOpacity(at: 0) == 0)
    #expect(SceneBackground.sceneOpacity(at: 3) == 1)
    #expect(SceneBackground.sceneOpacity(at: 5.9) < 0.2)
}
