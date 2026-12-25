import AppKit

@main
struct DocumentCheck {
    static func main() throws {
        let input = URL(fileURLWithPath: CommandLine.arguments[1])
        let directory = URL(fileURLWithPath: CommandLine.arguments[2], isDirectory: true)
        guard let document = ScreenshotDocument(data: try Data(contentsOf: input)) else {
            throw NSError(domain: "DocumentCheck", code: 1)
        }
        func write(_ name: String) throws {
            guard let data = document.pngData() else { throw NSError(domain: "DocumentCheck", code: 2) }
            try data.write(to: directory.appendingPathComponent(name + ".png"))
        }
        try write("original")
        document.setCrop(CGRect(x: 8, y: 6, width: 20, height: 18))
        try write("cropped")
        document.undo()
        try write("restored")
        document.redo()
        try write("redone")
        document.undo()
        document.add(Annotation(tool: .pen,
                                points: [CGPoint(x: 4, y: 4), CGPoint(x: 20, y: 15), CGPoint(x: 48, y: 4)],
                                color: .white, lineWidth: 3, text: ""))
        try write("pen")
        document.undo()
        try write("penUndone")
        document.redo()
        try write("penRedone")
        document.add(Annotation(tool: .pixelate,
                                points: [CGPoint(x: 0, y: 0), CGPoint(x: 32, y: 24)],
                                color: .white, lineWidth: 3, text: ""))
        try write("mosaic")

        document.undo()
        document.undo()
        let points = [CGPoint(x: 48, y: 32), CGPoint(x: 8, y: 31)]
        let fine = Annotation.drawing(tool: .pixelate, points: points, color: .white,
                                      lineWidth: 3, alternative: false, mosaicBlockSize: 8)
        let coarse = Annotation.drawing(tool: .pixelate, points: points, color: .white,
                                        lineWidth: 3, alternative: true, mosaicBlockSize: 8)
        precondition(fine.isDrawable && fine.effectiveMosaicBlockSize == 8)
        precondition(coarse.isDrawable && coarse.effectiveMosaicBlockSize == 16)
        precondition(!Annotation.drawing(tool: .pixelate, points: [points[0], points[0]],
                                        color: .white, lineWidth: 3, alternative: false).isDrawable)
        document.add(fine)
        try write("fineMosaic")
        document.undo()
        try write("mosaicUndone")
        document.add(coarse)
        try write("coarseMosaic")
        document.setCrop(CGRect(x: 10, y: 29, width: 44, height: 5))
        try write("mosaicCropped")

        document.undo()
        document.undo()
        document.add(fine)
        document.add(coarse)
        let frame = Annotation.drawing(tool: .rectangle, points: [CGPoint(x: 12, y: 8), CGPoint(x: 42, y: 22)],
                                       color: .white, lineWidth: 3, alternative: false)
        document.add(frame)
        let beforeStyleEdit = document.annotations
        let originalPNG = document.pngData()

        let sliderDrag = UUID()
        document.updateLatestAnnotation(for: .pixelate, group: sliderDrag) { $0.mosaicBlockSize = 12 }
        document.updateLatestAnnotation(for: .pixelate, group: sliderDrag) { $0.mosaicBlockSize = 20 }
        let afterStyleEdit = document.annotations
        let updatedPNG = document.pngData()
        precondition(afterStyleEdit[0] == fine && afterStyleEdit[2] == frame)
        precondition(afterStyleEdit[1].points == coarse.points && afterStyleEdit[1].effectiveMosaicBlockSize == 40)
        precondition(updatedPNG != nil && updatedPNG != originalPNG)
        document.undo()
        precondition(document.annotations == beforeStyleEdit && document.pngData() == originalPNG)
        document.updateLatestAnnotation(for: .pixelate) { $0.mosaicBlockSize = coarse.mosaicBlockSize }
        document.redo()
        precondition(document.annotations == afterStyleEdit && document.pngData() == updatedPNG)
    }
}
