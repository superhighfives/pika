import Defaults
import SwiftUI

private enum FooterRowKind {
    case wcag
    case apca
}

private struct FooterRow: View {
    let kind: FooterRowKind
    @ObservedObject var foreground: Eyedropper
    @ObservedObject var background: Eyedropper
    var combineCompliance: Bool
    /// When false there isn't the width for the compliance badges, so the whole right-hand
    /// side (divider + toggle group) drops and only the left-most ratio value remains.
    var showsCompliance: Bool = true

    private var contrastHeader: String {
        kind == .wcag ? PikaText.textColorRatio : PikaText.textLightnessContrastValue
    }

    private var complianceLabel: String {
        kind == .wcag ? PikaText.textColorWCAG : PikaText.textColorAPCA
    }

    private var contrastRatioString: String {
        kind == .wcag
            ? foreground.color.toLocalizedContrastRatioString(with: background.color)
            : foreground.color.toAPCAcontrastValue(with: background.color)
    }

    private var complianceData: ComplianceData {
        kind == .wcag
            ? .wcag(foreground.color.toWCAGCompliance(with: background.color))
            : .apca(foreground.color.toAPCACompliance(with: background.color))
    }

    var body: some View {
        HStack(spacing: 16.0) {
            VStack(alignment: .leading, spacing: 0.0) {
                Text(contrastHeader)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(.secondary)
                    .fixedSize()
                if kind == .wcag {
                    HStack(spacing: 2.0) {
                        Text(contrastRatioString)
                            .font(.system(size: 18))
                            .fixedSize()
                        HStack(spacing: 1.0) {
                            Text(":")
                                .font(.system(size: 18))
                                .foregroundStyle(Color.secondary)
                                .fixedSize()
                            Text("1")
                                .font(.system(size: 18))
                                .foregroundStyle(Color.secondary)
                                .fixedSize()
                        }
                    }
                } else {
                    Text(contrastRatioString)
                        .font(.system(size: 18))
                        .fixedSize()
                }
            }

            if showsCompliance {
                AdaptiveDivider(axis: .vertical)

                VStack(alignment: .leading, spacing: 3.0) {
                    Text(complianceLabel)
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(.secondary)

                    ComplianceToggleGroup(
                        complianceData: complianceData,
                        theme: combineCompliance ? .contrast : .weight
                    )
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct CompactBadge: View {
    var title: String
    var large = false
    var isCompliant: Bool

    var body: some View {
        HStack(alignment: .center, spacing: 2.0) {
            IconImage(name: isCompliant ? "checkmark.circle.fill" : "xmark.circle", resizable: true)
                .frame(width: 12.0, height: 12.0)
                // Otherwise VoiceOver reads the symbol's own name, as in `ComplianceToggle`.
                .accessibilityLabel(isCompliant ? PikaText.textColorPass : PikaText.textColorFail)
            Text(large ? "\(title) \(PikaText.textColorLargeAbbr)" : title)
                .font(.system(size: 11, weight: .medium))
                .fixedSize()
                // VoiceOver would spell out the abbreviation ("L G"); read the word.
                .accessibilityLabel(large ? "\(title) \(PikaText.textColorLarge)" : title)
        }
        .foregroundStyle(isCompliant ? Color.primary : Color.secondary.opacity(0.5))
    }
}

private struct CompactBothFooter: View {
    @Default(.combineCompliance) var combineCompliance
    @ObservedObject var foreground: Eyedropper
    @ObservedObject var background: Eyedropper

    var body: some View {
        let wcag = foreground.color.toWCAGCompliance(with: background.color)
        let apca = foreground.color.toAPCACompliance(with: background.color)

        VStack(alignment: .leading, spacing: 4.0) {
            HStack(spacing: 6.0) {
                Text("WCAG")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .fixedSize()

                HStack(spacing: 2.0) {
                    Text(foreground.color.toLocalizedContrastRatioString(with: background.color))
                        .font(.system(size: 13, weight: .medium))
                        .fixedSize()
                    HStack(spacing: 1.0) {
                        Text(":")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(Color.secondary)
                            .fixedSize()
                        Text("1")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(Color.secondary)
                            .fixedSize()
                    }
                }

                Spacer()

                if combineCompliance {
                    HStack(spacing: 10.0) {
                        CompactBadge(title: "AA", large: true, isCompliant: wcag.ratio30)
                        CompactBadge(title: "AA/AAA", large: true, isCompliant: wcag.ratio45)
                        CompactBadge(title: "AAA", isCompliant: wcag.ratio70)
                    }
                } else {
                    HStack(spacing: 10.0) {
                        CompactBadge(title: "AA", isCompliant: wcag.ratio45)
                        CompactBadge(title: "AAA", isCompliant: wcag.ratio70)
                        CompactBadge(title: "AA", large: true, isCompliant: wcag.ratio30)
                        CompactBadge(title: "AAA", large: true, isCompliant: wcag.ratio45)
                    }
                }
            }

            AdaptiveDivider()
                .padding(.horizontal, -12.0)

            HStack(spacing: 6.0) {
                Text("APCA")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .fixedSize()

                Text(foreground.color.toAPCAcontrastValue(with: background.color))
                    .font(.system(size: 13, weight: .medium))
                    .fixedSize()

                Spacer()

                HStack(spacing: 10.0) {
                    CompactBadge(title: PikaText.textAPCABaseline, isCompliant: abs(apca.value) >= 30)
                    CompactBadge(title: PikaText.textAPCAHeadline, isCompliant: abs(apca.value) >= 45)
                    CompactBadge(title: PikaText.textAPCATitle, isCompliant: abs(apca.value) >= 60)
                    CompactBadge(title: PikaText.textAPCABody, isCompliant: abs(apca.value) >= 75)
                }
            }
        }
        .padding(.vertical, 6.0)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct Footer: View {
    @Default(.combineCompliance) var combineCompliance
    @Default(.contrastStandard) var contrastStandard
    @ObservedObject var foreground: Eyedropper
    @ObservedObject var background: Eyedropper
    /// Whether there's width for the compliance badges. WCAG/APCA drop the badges entirely
    /// when there isn't; the denser "both" view instead clips its right edge (below).
    var showsCompliance: Bool = true
    /// Drawn as a rounded panel that floats over the bottom of the colours, rather than as a
    /// band across the window.
    var floating: Bool = false

    @State private var isHovering = false

    var body: some View {
        HStack(spacing: 12.0) {
            Group {
                if contrastStandard == .both {
                    CompactBothFooter(
                        foreground: foreground,
                        background: background
                    )
                    .frame(maxHeight: 50.0)
                } else {
                    FooterRow(
                        kind: contrastStandard == .wcag ? .wcag : .apca,
                        foreground: foreground,
                        background: background,
                        combineCompliance: combineCompliance,
                        showsCompliance: showsCompliance
                    )
                    .frame(maxHeight: 50.0)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            // Only the dense "both" view can overflow (its badges pack right against a Spacer);
            // when narrow they spill past the edge and clip, short of the help button, rather
            // than compressing the value. WCAG/APCA instead drop their badges outright (see
            // `showsCompliance`), so nothing there overflows and the clip is a harmless no-op.
            .clipped()

            // One way in to what the results mean: Help's first cards explain contrast, the
            // two standards and every badge.
            // Shown while the pointer is over the bar, so it doesn't crowd the results. It keeps
            // its space, so the badges don't shift, and VoiceOver still finds it.
            HelpLink {
                NSApp.sendAction(#selector(AppDelegate.openHelpWindow), to: nil, from: nil)
            }
            .opacity(isHovering ? 1 : 0)
            .allowsHitTesting(isHovering)
        }
        .padding(.horizontal, 12.0)
        .modify { footer in
            if floating {
                footer
                    .padding(.vertical, 2.0)
                    // Material plus a wash of the window colour: the colours still show through,
                    // but not enough to tint the bar's text.
                    .background(
                        RoundedRectangle(cornerRadius: Self.floatingCornerRadius, style: .continuous)
                            .fill(Color(NSColor.windowBackgroundColor).opacity(0.6))
                            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: Self.floatingCornerRadius, style: .continuous))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: Self.floatingCornerRadius, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.14))
                    )
                    .clipShape(RoundedRectangle(cornerRadius: Self.floatingCornerRadius, style: .continuous))
                    .shadow(color: .black.opacity(0.25), radius: 10, x: 0, y: 4)
                    // Floats over the pick areas, but isn't one.
                    .defaultPointer()
            } else {
                footer.background(AdaptivePanelBackground())
            }
        }
        // Continuous rather than `.onHover`, which re-fires as content mounts under the cursor.
        .onContinuousHover { phase in
            switch phase {
            case .active: isHovering = true
            case .ended: isHovering = false
            }
        }
        .animation(.easeInOut(duration: 0.15), value: isHovering)
    }

    static let floatingCornerRadius: CGFloat = 14
    /// Gap between the floating bar and the edges of the colours.
    static let floatingInset: CGFloat = 10
    /// The bar's height when floating: the row's 50pt plus its vertical padding.
    static let floatingHeight: CGFloat = 54
}

struct FooterView_Previews: PreviewProvider {
    static var previews: some View {
        let foreground = Eyedropper(type: .foreground, color: PikaConstants.initialColors.randomElement()!)
        let background = Eyedropper(type: .background, color: NSColor.black)
        Footer(foreground: foreground, background: background)
            .frame(width: 420.0)
    }
}
