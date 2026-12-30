import QuartzCore

final class PhoneTouch {
    private struct Stroke {
        let start: CGPoint
        let began: Double
        let isQuick: Bool
        var path: [(time: Double, point: CGPoint)] = []
        var ended: Double?

        func point(at time: Double) -> CGPoint {
            path.last { $0.time <= time }?.point ?? start
        }

        func next(after time: Double) -> Double? {
            path.first { $0.time > time }?.time ?? ended.flatMap { $0 > time ? $0 : nil }
        }
    }

    private static let beat = 0.033
    private static let settle = 0.1
    private static let hold = 0.1
    private static let gap = 0.15
    private static let pause = 0.07
    private static let calm = 0.2
    private static let careful = 0.6
    private static let fresh = 0.5
    private static let slip = 4.0
    private static let pull = 0.05
    private static let isExact = false

    private let link: PhoneLink
    private let queue = DispatchQueue(label: "pl.michal.iMirror.touch", qos: .userInteractive)
    private var size = PhoneShape.page
    private var strokes: [Stroke] = []
    private var rest: CGPoint?
    private var place: CGPoint?
    private var sent = 0
    private var sure = 0
    private var isSettled: Bool { sent > 1 && sure > 0 }
    private var isShifted = false
    private var finger = CGPoint.zero
    private var isDown = false
    private var isMoving = false
    private var mustPress = false
    private var mustRelease = false
    private var lag = 0.0
    private var sentAt = 0.0
    private var placedAt = 0.0
    private var pressedAt = 0.0
    private var releasedAt = 0.0
    private var isWaiting = false
    private var endings: [(Double) -> Void] = []

    init(link: PhoneLink) {
        self.link = link
    }

    func fit(_ size: CGSize) {
        change { $0.size = size }
    }

    func hover(at point: CGPoint) {
        change { $0.rest = point }
    }

    func aim(at point: CGPoint) {
        change {
            let isFresh = $0.place == point && $0.placedAt > max(CACurrentMediaTime() - Self.fresh, $0.releasedAt + Self.calm)
            if !isFresh { ($0.sent, $0.sure) = (0, 0) }
            $0.rest = point
        }
    }

    func press(at point: CGPoint, isQuick: Bool = false) {
        let now = CACurrentMediaTime()
        change {
            $0.rest = nil
            $0.strokes.append(Stroke(start: point, began: now, isQuick: isQuick))
        }
    }

    func drag(to point: CGPoint) {
        let now = CACurrentMediaTime()
        change {
            guard let last = $0.strokes.indices.last, $0.strokes[last].ended == nil else { return }
            $0.strokes[last].path.append((now, point))
        }
    }

    func release(after rest: Double = 0) {
        let now = CACurrentMediaTime()
        change {
            guard let last = $0.strokes.indices.last, $0.strokes[last].ended == nil else { return }
            $0.strokes[last].ended = now + rest
        }
    }

    func release(toward end: CGPoint, over time: Double) {
        let now = CACurrentMediaTime()
        change {
            guard let last = $0.strokes.indices.last, $0.strokes[last].ended == nil else { return }
            let from = $0.strokes[last].path.last?.point ?? $0.strokes[last].start
            let steps = max(Int((time / Self.beat).rounded()), 1)
            for step in 1...steps {
                let part = Double(step) / Double(steps)
                $0.strokes[last].path.append((now + time * part, CGPoint(x: from.x + (end.x - from.x) * part, y: from.y + (end.y - from.y) * part)))
            }
            $0.strokes[last].ended = now + time
        }
    }

    func whenDone(_ act: @escaping (Double) -> Void) {
        change { $0.endings.append(act) }
    }

    func forget() {
        change {
            $0.strokes = []
            $0.rest = nil
            $0.place = nil
            $0.isDown = false
            $0.mustRelease = false
        }
    }

    private func change(_ edit: @escaping (PhoneTouch) -> Void) {
        queue.async { [self] in
            edit(self)
            run()
        }
    }

    private func run() {
        guard !isWaiting else { return }
        while let time = step(CACurrentMediaTime()) {
            let delay = time - CACurrentMediaTime()
            guard delay > 0.0005 else { continue }
            isWaiting = true
            queue.asyncAfter(deadline: .now() + delay) { [self] in
                isWaiting = false
                run()
            }
            return
        }
    }

    private func step(_ now: Double) -> Double? {
        if strokes.isEmpty, !mustRelease { finish(now) }
        let isBusy = !strokes.isEmpty || mustRelease || rest != nil
        guard now >= sentAt + Self.beat else { return isBusy ? sentAt + Self.beat : nil }
        if mustRelease {
            mustRelease = false
            return send(.motion, HIDPayload.motion(), now)
        }
        guard let stroke = strokes.first else { return linger(now) }
        return isDown ? follow(stroke, now) : begin(stroke, now)
    }

    private func finish(_ now: Double) {
        for act in endings { link.whenSent { act(CACurrentMediaTime() - now) } }
        endings = []
    }

    private func linger(_ now: Double) -> Double? {
        guard let rest, rest != place || !isSettled else { return nil }
        return put(rest, now)
    }

    private func begin(_ stroke: Stroke, _ now: Double) -> Double {
        let isReady = stroke.isQuick ? sure > (now < releasedAt + Self.careful ? 1 : 0) : isSettled
        guard stroke.start == place, isReady else { return put(stroke.start, now) }
        let time = max(placedAt + (stroke.isQuick ? Self.beat : Self.settle), releasedAt + Self.gap)
        guard now >= time else { return time }
        isDown = true
        isMoving = false
        mustPress = true
        pressedAt = now
        lag = now - stroke.began
        finger = scaled(stroke.start)
        return send(.motion, HIDPayload.motion(buttons: 1), now)
    }

    private func follow(_ stroke: Stroke, _ now: Double) -> Double? {
        let time = now - lag
        let goal = scaled(stroke.point(at: time)), start = scaled(stroke.start)
        let move = CGVector(dx: goal.x - finger.x, dy: goal.y - finger.y)
        if hypot(goal.x - start.x, goal.y - start.y) > Self.slip { isMoving = true }
        if isMoving, hypot(move.dx, move.dy) >= 0.5 {
            let isLast = stroke.ended.map { time >= $0 } == true
            if isLast, now < pressedAt + Self.hold { return pressedAt + Self.hold }
            let next = Self.isExact ? carry(to: goal, now) : pull(by: move, now)
            return isLast ? lift(now) : next
        }
        if mustPress {
            mustPress = false
            return send(.motion, HIDPayload.motion(buttons: 1), now)
        }
        guard let next = stroke.next(after: time) else {
            guard stroke.ended != nil else { return nil }
            guard now >= pressedAt + Self.hold else { return pressedAt + Self.hold }
            return lift(now)
        }
        return next + lag
    }

    private func put(_ point: CGPoint, _ now: Double) -> Double {
        let isAgain = point == place
        let time = isAgain ? max(placedAt + Self.beat, releasedAt + Self.calm) : releasedAt + Self.pause
        guard now >= time else { return time }
        sent = isAgain ? sent + 1 : 1
        sure = (isAgain ? sure : 0) + (now >= releasedAt + Self.calm ? 1 : 0)
        isShifted.toggle()
        place = point
        placedAt = now
        return send(.position, HIDPayload.position(point, isShifted: isShifted), now)
    }

    private func pull(by move: CGVector, _ now: Double) -> Double {
        let length = hypot(move.dx, move.dy)
        let count = (length / Self.pull).squareRoot()
        let x = (move.dx / length * count).rounded(), y = (move.dy / length * count).rounded()
        let gain = hypot(x, y) * Self.pull
        finger.x += x * gain
        finger.y += y * gain
        return send(.motion, HIDPayload.motion(x: Int16(x), y: Int16(y), buttons: 1), now)
    }

    private func carry(to goal: CGPoint, _ now: Double) -> Double {
        isShifted.toggle()
        finger = goal
        link.send(.position, HIDPayload.position(CGPoint(x: goal.x / size.width, y: goal.y / size.height), isShifted: isShifted))
        return send(.motion, HIDPayload.motion(x: isShifted ? 1 : -1, buttons: 1), now)
    }

    private func lift(_ now: Double) -> Double {
        strokes.removeFirst()
        isDown = false
        mustRelease = true
        releasedAt = now
        if isMoving { place = nil }
        return send(.motion, HIDPayload.motion(), now)
    }

    private func send(_ report: HIDReport, _ data: Data, _ now: Double) -> Double {
        link.send(report, data)
        sentAt = now
        return now + Self.beat
    }

    private func scaled(_ point: CGPoint) -> CGPoint {
        CGPoint(x: point.x * size.width, y: point.y * size.height)
    }
}
