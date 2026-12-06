import Foundation

class Exporter {
    static func toText(foreground: Eyedropper, background: Eyedropper, style: CopyFormat) -> String {
        let colorWCAGCompliance = foreground.color.toWCAGCompliance(with: background.color)
        let colorContrastRatio = foreground.color.toContrastRatioString(with: background.color)

        let foregroundHex = foreground.color.toFormat(format: ColorFormat.hex, style: style)
        let foregroundRgb = foreground.color.toFormat(format: ColorFormat.rgb, style: style)
        let foregroundHsb = foreground.color.toFormat(format: ColorFormat.hsb, style: style)
        let foregroundHsl = foreground.color.toFormat(format: ColorFormat.hsl, style: style)
        let foregroundLab = foreground.color.toFormat(format: ColorFormat.lab, style: style)
        let foregroundOpengl = foreground.color.toFormat(format: ColorFormat.opengl, style: style)
        let foregroundOklch = foreground.color.toFormat(format: ColorFormat.oklch, style: style)
        let foregroundP3 = foreground.color.toFormat(format: ColorFormat.p3, style: style)

        let backgroundHex = background.color.toFormat(format: ColorFormat.hex, style: style)
        let backgroundRgb = background.color.toFormat(format: ColorFormat.rgb, style: style)
        let backgroundHsb = background.color.toFormat(format: ColorFormat.hsb, style: style)
        let backgroundHsl = background.color.toFormat(format: ColorFormat.hsl, style: style)
        let backgroundLab = background.color.toFormat(format: ColorFormat.lab, style: style)
        let backgroundOpengl = background.color.toFormat(format: ColorFormat.opengl, style: style)
        let backgroundOklch = background.color.toFormat(format: ColorFormat.oklch, style: style)
        let backgroundP3 = background.color.toFormat(format: ColorFormat.p3, style: style)
        let passMessage = PikaText.textColorPass
        let failMessage = PikaText.textColorFail

        // swiftlint:disable line_length
        // line_length is disabled because the export format strings are inherently long
        // and cannot be broken across lines without changing the output format.
        return """
        \(PikaText.textColorForeground): Hex \(foregroundHex) · RGB \(foregroundRgb) · HSB \(foregroundHsb) · HSL \(foregroundHsl) · LAB \(foregroundLab) · OpenGL \(foregroundOpengl) · OKLCH \(foregroundOklch) · P3 \(foregroundP3)
        \(PikaText.textColorBackground): Hex \(backgroundHex) · RGB \(backgroundRgb) · HSB \(backgroundHsb) · HSL \(backgroundHsl) · LAB \(backgroundLab) · OpenGL \(backgroundOpengl) · OKLCH \(backgroundOklch) · P3 \(backgroundP3)
        \(PikaText.textColorRatio): \(colorContrastRatio):1
        \(PikaText.textColorWCAG): AA Large (\(colorWCAGCompliance.ratio30 ? passMessage : failMessage)) · AA / AAA Large (\(colorWCAGCompliance.ratio45 ? passMessage : failMessage)) · AAA (\(colorWCAGCompliance.ratio70 ? passMessage : failMessage)) · Non-text (\(colorWCAGCompliance.ratio30 ? passMessage : failMessage))
        """
        // swiftlint:enable  line_length
    }

    static func toJSON(foreground: Eyedropper, background: Eyedropper, style: CopyFormat) -> String {
        let colorWCAGCompliance = foreground.color.toWCAGCompliance(with: background.color)
        let colorContrastRatio = foreground.color.toContrastRatioString(with: background.color)

        return """
        {
          "colors": {
            "foreground": {
              "hex": "\(foreground.color.toFormat(format: ColorFormat.hex, style: style))",
              "rgb": "\(foreground.color.toFormat(format: ColorFormat.rgb, style: style))",
              "hsb": "\(foreground.color.toFormat(format: ColorFormat.hsb, style: style))",
              "hsl": "\(foreground.color.toFormat(format: ColorFormat.hsl, style: style))",
              "lab": "\(foreground.color.toFormat(format: ColorFormat.lab, style: style))",
              "opengl": "\(foreground.color.toFormat(format: ColorFormat.opengl, style: style))",
              "oklch": "\(foreground.color.toFormat(format: ColorFormat.oklch, style: style))",
              "p3": "\(foreground.color.toFormat(format: ColorFormat.p3, style: style))",
              "name": "\(foreground.getClosestColor())"
            },
            "background": {
              "hex": "\(background.color.toFormat(format: ColorFormat.hex, style: style))",
              "rgb": "\(background.color.toFormat(format: ColorFormat.rgb, style: style))",
              "hsb": "\(background.color.toFormat(format: ColorFormat.hsb, style: style))",
              "hsl": "\(background.color.toFormat(format: ColorFormat.hsl, style: style))",
              "lab": "\(background.color.toFormat(format: ColorFormat.lab, style: style))",
              "opengl": "\(background.color.toFormat(format: ColorFormat.opengl, style: style))",
              "oklch": "\(background.color.toFormat(format: ColorFormat.oklch, style: style))",
              "p3": "\(background.color.toFormat(format: ColorFormat.p3, style: style))",
              "name": "\(background.getClosestColor())"
            }
          },
          "ratio": "\(colorContrastRatio)",
          "wcag": {
            "ratio30": \(colorWCAGCompliance.ratio30),
            "ratio45": \(colorWCAGCompliance.ratio45),
            "ratio70": \(colorWCAGCompliance.ratio70)
          }
        }
        """
    }

    /// `colors` holds the pairs, as it always has. A palette's single colours, if it has any,
    /// go in `swatches` as a list of hex values, so files without them are unchanged.
    static func paletteToJSON(pairs: [ColorPair], name: String?, singleColors: [PaletteColor] = []) -> String {
        let isHistory = name == nil
        let formatter = isHistory ? ISO8601DateFormatter() : nil
        let entries: [[String: String]] = pairs.map { pair in
            var entry: [String: String] = [
                // In the current colour space, like every other value Pika shows or copies.
                "foreground": pair.foregroundColor.toHexString(),
                "background": pair.backgroundColor.toHexString(),
            ]
            if let formatter {
                entry["date"] = formatter.string(from: pair.date)
            }
            return entry
        }

        var wrapper: [String: Any] = [
            "name": name ?? "Color History",
            "colors": entries,
        ]
        if !singleColors.isEmpty {
            wrapper["swatches"] = singleColors.map { $0.color.toHexString() }
        }

        if let data = try? JSONSerialization.data(
            withJSONObject: wrapper, options: [.prettyPrinted, .sortedKeys]
        ),
            let json = String(data: data, encoding: .utf8)
        {
            return json
        }
        return "{}"
    }
}
