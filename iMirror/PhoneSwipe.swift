import AppKit

final class PhoneSwipe {
    private enum Axis {
        case upright
        case sideways
        case free
    }

    private static let smallest = 6.0
    private static let rim = 31.0
    private static let brink = 1.5
    private static let corner = 0.92
    private static let side = 0.04
    private static let turn = (0.38, 0.68)
    private static let share = 0.42
    private static let margin = 30.0
    private static let recent = 0.06
    private static let tick = 0.008
    private static let quick = 300.0
    private static let least = 900.0
    private static let rushing = 1300.0
    private static let brisk = 2000.0
    private static let quickest = 3600.0
    private static let flight = 0.133
    private static let shortest = 0.066
    private static let glide = 0.5
    private static let rest = 0.12
    private static let slant = 2.0
    private static let line = 66.0
    private static let lines = 4.0
    private static let spin = 1100.0
    private static let chase = 0.1
    private static let pause = 0.12

    private let touch: PhoneTouch
    private var size = PhoneShape.page
    private var hasHomeButton = false
    private var trailing: DispatchWorkItem?
    private var wheel: Timer?
    private var turnedAt = 0.0
    private var left = CGVector.zero
    private var place = CGPoint.zero
    private var start = CGPoint.zero
    private var finger = CGPoint.zero
    private var axis = Axis.free
    private var isDown = false
    private var isSpent = false
    private var moves: [(time: Double, step: CGVector)] = []

    init(touch: PhoneTouch) {
        self.touch = touch
    }

    private var bottom: CGPoint { CGPoint(x: 0.5, y: 1 - Self.brink / size.height) }

    func fit(_ size: CGSize, hasHomeButton: Bool) {
        self.size = size
        self.hasHomeButton = hasHomeButton
    }

    func follow(_ event: NSEvent, from point: CGPoint, by delta: CGVector) {
        guard event.momentumPhase.isEmpty else { return }
        guard !event.phase.isEmpty else { return event.hasPreciseScrollingDeltas ? trail(from: point, by: delta) : roll(event, from: point) }
        stopWheel()
        if !event.phase.isDisjoint(with: [.mayBegin, .began]) { begin(at: point) }
        if !event.phase.isDisjoint(with: [.began, .changed]) { move(by: delta) }
        if !event.phase.isDisjoint(with: [.ended, .cancelled]) { end() }
    }

    func goHome() {
        pull(from: bottom, to: 0.45, over: 0.18)
    }

    func showApps() {
        pull(from: bottom, to: 0.56, over: 0.28, resting: 0.55)
    }

    func openControls(at pace: Double) {
        guard !hasHomeButton else { return pull(from: bottom, to: 0.45, over: 0.22 * pace) }
        pull(from: CGPoint(x: Self.corner, y: Self.brink / size.height), to: 0.2, over: 0.22 * pace)
    }

    func turnControls(isForward: Bool) {
        let (top, bottom) = Self.turn
        pull(from: CGPoint(x: Self.side, y: isForward ? bottom : top), to: isForward ? top : bottom, over: 0.12)
    }

    private func pull(from start: CGPoint, to end: Double, over time: Double, resting: Double = 0) {
        stopWheel()
        self.end()
        let steps = Int(time * 60)
        touch.press(at: start)
        for step in 1...steps {
            let part = Double(step) / Double(steps)
            DispatchQueue.main.asyncAfter(deadline: .now() + time * part) { [touch] in
                touch.drag(to: CGPoint(x: start.x, y: start.y + (end - start.y) * part))
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + time + resting + 0.002) { [touch] in touch.release() }
    }

    private func trail(from point: CGPoint, by delta: CGVector) {
        trailing?.cancel()
        if trailing == nil {
            stopWheel()
            begin(at: point)
        }
        move(by: delta)
        let work = DispatchWorkItem { [weak self] in
            self?.trailing = nil
            self?.lift()
        }
        trailing = work
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.pause, execute: work)
    }

    private func roll(_ event: NSEvent, from point: CGPoint) {
        let step = CGVector(dx: Self.reach(event.scrollingDeltaX), dy: Self.reach(event.scrollingDeltaY))
        guard step != .zero else { return }
        if wheel == nil || left.dx * step.dx + left.dy * step.dy < 0 {
            begin(at: point)
            left = .zero
        }
        left.dx += step.dx
        left.dy += step.dy
        guard wheel == nil else { return }
        turnedAt = CACurrentMediaTime()
        let timer = Timer(timeInterval: Self.tick, repeats: true) { [weak self] _ in self?.turnWheel() }
        RunLoop.main.add(timer, forMode: .common)
        wheel = timer
    }

    private func turnWheel() {
        let now = CACurrentMediaTime(), length = max(left.length, 1)
        let speed = min(max(length / Self.chase, Self.spin), Self.brisk)
        let part = min(speed * (now - turnedAt) / length, 1)
        turnedAt = now
        move(by: CGVector(dx: left.dx * part / size.width, dy: left.dy * part / size.height))
        left = CGVector(dx: left.dx * (1 - part), dy: left.dy * (1 - part))
        guard part == 1 else { return }
        stopWheel()
        end()
    }

    private func stopWheel() {
        trailing?.cancel()
        trailing = nil
        wheel?.invalidate()
        wheel = nil
    }

    private func begin(at point: CGPoint) {
        end()
        place = point
        start = CGPoint(x: point.x * size.width, y: point.y * size.height)
        finger = start
        isSpent = false
        moves = []
        touch.aim(at: point)
    }

    private func move(by delta: CGVector) {
        guard delta != .zero else { return }
        let now = CACurrentMediaTime(), step = CGVector(dx: delta.dx * size.width, dy: delta.dy * size.height)
        let part = min(Self.brisk * min(max(now - (moves.last?.time ?? 0), Self.tick), Self.recent) / step.length, 1)
        moves.removeAll { now - $0.time > Self.recent }
        moves.append((now, step))
        if isSpent {
            guard speed(now).length < Self.rushing else { return }
            isSpent = false
            finger = start
        }
        finger.x += step.dx * part
        finger.y += step.dy * part
        if !isDown {
            let travel = CGVector(dx: finger.x - start.x, dy: finger.y - start.y)
            guard travel.length > Self.smallest else { return }
            press(toward: travel)
        }
        let goal = held(finger), end = kept(goal)
        guard end != goal else { return touch.drag(to: shrunk(end)) }
        isSpent = speed(now).length > Self.rushing
        lift(toward: end, over: isSpent ? 0 : Self.shortest)
        finger = start
    }

    private func press(toward travel: CGVector) {
        isDown = true
        axis = abs(travel.dy) > Self.slant * abs(travel.dx) ? .upright : abs(travel.dx) > Self.slant * abs(travel.dy) ? .sideways : .free
        let isUpright = abs(travel.dy) > abs(travel.dx)
        if isUpright {
            start.y = Self.beginning(start.y, toward: travel.dy, within: size.height)
        } else {
            start.x = Self.beginning(start.x, toward: travel.dx, within: size.width)
        }
        finger = CGPoint(x: start.x + travel.dx, y: start.y + travel.dy)
        touch.press(at: shrunk(start), isQuick: true)
    }

    private func end() {
        guard isDown else { return }
        let speed = speed(CACurrentMediaTime()), length = min(max(speed.length, Self.least), Self.quickest)
        guard speed.length > Self.quick else { return lift() }
        let from = kept(held(finger)), time = Self.flight * Self.glide / (Self.glide + Self.flight) * length / speed.length
        let goal = held(CGPoint(x: from.x + speed.dx * time, y: from.y + speed.dy * time)), end = kept(goal, Self.margin)
        let part = hypot(end.x - from.x, end.y - from.y) / max(hypot(goal.x - from.x, goal.y - from.y), 1)
        lift(toward: end, over: max(Self.flight * part, Self.shortest))
    }

    private func lift(toward end: CGPoint? = nil, over time: Double = 0) {
        guard isDown else { return }
        isDown = false
        if let end { touch.release(toward: shrunk(end), over: time) } else { touch.release(after: Self.rest) }
        touch.hover(at: place)
    }

    private func speed(_ now: Double) -> CGVector {
        let last = moves.filter { now - $0.time <= Self.recent }
        guard let first = last.first else { return .zero }
        let time = now - first.time + Self.tick
        return CGVector(dx: last.reduce(0) { $0 + $1.step.dx } / time, dy: last.reduce(0) { $0 + $1.step.dy } / time)
    }

    private func held(_ point: CGPoint) -> CGPoint {
        CGPoint(x: axis == .upright ? start.x : point.x, y: axis == .sideways ? start.y : point.y)
    }

    private func kept(_ point: CGPoint, _ rim: CGFloat = PhoneSwipe.brink) -> CGPoint {
        CGPoint(x: min(max(point.x, rim), size.width - rim), y: min(max(point.y, rim), size.height - rim))
    }

    private func shrunk(_ point: CGPoint) -> CGPoint {
        CGPoint(x: point.x / size.width, y: point.y / size.height)
    }

    private static func reach(_ lines: CGFloat) -> CGFloat {
        lines == 0 ? 0 : (lines < 0 ? -1 : 1) * min(max(abs(lines), 1), Self.lines) * line
    }

    private static func beginning(_ value: CGFloat, toward travel: CGFloat, within length: CGFloat) -> CGFloat {
        if value < rim, travel > 0 { return brink }
        if value > length - rim, travel < 0 { return length - brink }
        return travel < 0 ? max(value, length * share) : min(value, length * (1 - share))
    }
}

private extension CGVector {
    var length: Double { hypot(dx, dy) }
}
