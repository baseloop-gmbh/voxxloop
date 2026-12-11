import CoreGraphics

/// The loop symbol, the solid drawing meant for small sizes (baseloop brand kit).
enum LoopGlyph {
    /// SVG path data, y pointing down, inside `bounds`.
    static let pathData =
        "M1783 399Q1769 413 1758 423Q1743 436 1730 447Q1714 459 1698 468Q1681 479 1664 487Q1645 496 1626 500Q1604 505 1584 505Q1561 505 1540 499Q1517 492 1498 479Q1477 465 1462 445Q1447 425 1439 400Q1430 375 1430 348Q1430 322 1439 297Q1447 272 1462 252Q1477 232 1498 218Q1517 204 1540 198Q1561 192 1584 192Q1604 192 1626 197Q1645 201 1664 210Q1681 218 1698 229Q1714 238 1730 250Q1743 261 1758 274Q1769 284 1783 298Q1797 284 1809 274Q1823 261 1837 250Q1852 238 1868 229Q1885 218 1902 210Q1921 201 1940 197Q1962 192 1982 192Q2005 192 2026 198Q2049 204 2069 218Q2089 232 2104 252Q2119 272 2128 297Q2136 322 2136 348Q2136 375 2128 400Q2119 425 2104 445Q2089 465 2069 479Q2049 492 2026 499Q2005 505 1982 505Q1962 505 1940 500Q1921 496 1902 487Q1885 479 1868 468Q1852 459 1837 447Q1823 436 1809 423Q1797 413 1783 399ZM2059 320Q2054 306 2046 295Q2038 285 2028 277Q2018 271 2006 267Q1995 264 1982 264Q1970 264 1957 267Q1945 270 1932 276Q1919 282 1906 290Q1894 297 1881 307Q1870 316 1857 328Q1847 337 1835 348Q1847 360 1857 369Q1870 381 1881 390Q1894 400 1906 407Q1919 415 1932 421Q1945 427 1957 430Q1970 433 1982 433Q1995 433 2006 430Q2018 426 2028 420Q2038 412 2046 402Q2054 391 2059 377Q2064 363 2064 348Q2064 334 2059 320ZM1732 348Q1720 337 1710 328Q1697 316 1685 307Q1672 297 1660 290Q1647 282 1635 276Q1621 270 1609 267Q1596 264 1584 264Q1571 264 1560 267Q1548 271 1538 277Q1528 285 1520 295Q1512 306 1507 320Q1503 334 1503 348Q1503 363 1507 377Q1512 391 1520 402Q1528 412 1538 420Q1548 426 1560 430Q1571 433 1584 433Q1596 433 1609 430Q1621 427 1635 421Q1647 415 1660 407Q1672 400 1685 390Q1697 381 1710 369Q1720 360 1732 348Z"

    static let bounds = CGRect(x: 1430, y: 192, width: 706, height: 313)

    /// Width divided by height.
    static var aspectRatio: CGFloat { bounds.width / bounds.height }

    /// The loop scaled to fit `rect`, centred, for a coordinate system with y pointing up.
    static func path(fitting rect: CGRect) -> CGPath {
        let scale = min(rect.width / bounds.width, rect.height / bounds.height)
        let width = bounds.width * scale
        let height = bounds.height * scale
        let originX = rect.midX - width / 2
        let originY = rect.midY - height / 2
        let map = { (x: CGFloat, y: CGFloat) -> CGPoint in
            CGPoint(x: originX + (x - bounds.minX) * scale, y: originY + (bounds.maxY - y) * scale)
        }

        let path = CGMutablePath()
        var numbers: [CGFloat] = []
        var command: Character?
        func flush() {
            switch command {
            case "M" where numbers.count >= 2:
                path.move(to: map(numbers[0], numbers[1]))
            case "Q" where numbers.count >= 4:
                path.addQuadCurve(to: map(numbers[2], numbers[3]), control: map(numbers[0], numbers[1]))
            case "L" where numbers.count >= 2:
                path.addLine(to: map(numbers[0], numbers[1]))
            case "Z":
                path.closeSubpath()
            default:
                break
            }
            numbers.removeAll()
        }
        for token in tokens(pathData) {
            if let letter = token.first, letter.isLetter {
                flush()
                command = letter
            } else if let value = Double(token) {
                numbers.append(CGFloat(value))
            }
        }
        flush()
        return path
    }

    /// Splits "M1783 399Q1769 413" into "M", "1783", "399", "Q", ...
    private static func tokens(_ data: String) -> [Substring] {
        var result: [Substring] = []
        var start = data.startIndex
        var index = data.startIndex
        while index < data.endIndex {
            let character = data[index]
            if character.isLetter || character == " " || character == "," {
                if start < index { result.append(data[start..<index]) }
                if character.isLetter { result.append(data[index...index]) }
                start = data.index(after: index)
            }
            index = data.index(after: index)
        }
        if start < data.endIndex { result.append(data[start...]) }
        return result
    }
}
