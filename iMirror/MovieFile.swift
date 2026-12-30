import AVFoundation

final class MovieFile {
    let place: URL

    private static let soundRate = 48_000
    private static let step = CMTime(value: 1, timescale: 60)

    private let writer: AVAssetWriter
    private let video: AVAssetWriterInput
    private let sound: AVAssetWriterInput
    private var last: CMSampleBuffer?
    private var lastTime = CMTime.invalid

    init(at place: URL, size: CGSize) throws {
        self.place = place
        writer = try AVAssetWriter(outputURL: place, fileType: .mp4)
        video = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: Int(size.width),
            AVVideoHeightKey: Int(size.height),
            AVVideoScalingModeKey: AVVideoScalingModeResizeAspect,
            AVVideoCompressionPropertiesKey: [
                AVVideoAverageBitRateKey: 14_000_000,
                AVVideoExpectedSourceFrameRateKey: 60,
                AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel
            ]
        ])
        sound = AVAssetWriterInput(mediaType: .audio, outputSettings: [
            AVFormatIDKey: kAudioFormatMPEG4AAC,
            AVSampleRateKey: Self.soundRate,
            AVNumberOfChannelsKey: 2,
            AVEncoderBitRateKey: 192_000
        ])
        for input in [video, sound] {
            input.expectsMediaDataInRealTime = true
            writer.add(input)
        }
        guard writer.startWriting() else { throw writer.error ?? CocoaError(.fileWriteUnknown) }
        writer.startSession(atSourceTime: Self.now)
    }

    func add(picture frame: CMSampleBuffer) {
        add(frame, at: CMSampleBufferGetPresentationTimeStamp(frame))
        last = frame
    }

    func add(sound samples: CMSampleBuffer) {
        guard lastTime.isValid, sound.isReadyForMoreMediaData else { return }
        sound.append(samples)
    }

    func finish(_ done: @escaping (Bool) -> Void) {
        if let last { add(last, at: Self.now) }
        [video, sound].forEach { $0.markAsFinished() }
        writer.finishWriting { [writer] in done(writer.status == .completed) }
    }

    func begin(with frame: CMSampleBuffer) {
        add(frame, at: Self.now)
        last = frame
    }

    private func add(_ frame: CMSampleBuffer, at time: CMTime) {
        guard video.isReadyForMoreMediaData, !lastTime.isValid || time > lastTime else { return }
        var timing = CMSampleTimingInfo(duration: Self.step, presentationTimeStamp: time, decodeTimeStamp: .invalid)
        var copy: CMSampleBuffer?
        CMSampleBufferCreateCopyWithNewTiming(allocator: nil, sampleBuffer: frame, sampleTimingEntryCount: 1, sampleTimingArray: &timing, sampleBufferOut: &copy)
        guard let copy, video.append(copy) else { return }
        lastTime = time
    }

    private static var now: CMTime { CMClockGetTime(CMClockGetHostTimeClock()) }
}
