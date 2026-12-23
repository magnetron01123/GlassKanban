import SwiftUI
import AppKit

/// Design tokens for the board.
///
/// Depth model ("a real kanban board"): the window is the only large glass
/// surface, columns are recessed lanes cut into the board, cards are
/// near-opaque paper sticky notes resting on top. Depth comes from
/// contrasting treatments (fill, contour, shadow), not from stacking blur.
///
/// This is also the Liquid Glass model Apple describes: glass belongs to the
/// chrome — window backdrop, toolbar, popovers — never to the content plane.
enum Board {
    // Layout — a centered block of four equally wide lanes with real air
    // between them. Focus comes from what the cards reveal (see
    // KanbanStatus.cardDensity), not from lane geometry.
    static let boardPadding: CGFloat = 20
    static let columnSpacing: CGFloat = 20
    static let columnMinWidth: CGFloat = 292
    static let columnMaxWidth: CGFloat = 412
    /// Four lanes at their minimum, the air between them and the margin
    /// around. Everything in it grows with the display size.
    static func boardMinWidth(_ scale: CGFloat) -> CGFloat {
        (columnMinWidth * 4 + columnSpacing * 3 + boardPadding * 2) * scale
    }
    /// Never scaled: a window this short is about the screen, not the type.
    static let boardMinHeight: CGFloat = 560
    static let cardSpacing: CGFloat = 8
    /// The lane's inner margin — one value for the header, its hairline, the
    /// cards and the "more" button, so everything inside a lane shares a
    /// single left edge.
    ///
    /// Two values, chosen by the board as a whole: 12 while no card carries a
    /// size, and room for the size tab plus its air once one does (see
    /// `sizeTabAir`). Sizing is optional, and a board that never uses it must
    /// not pay for it — with the wider margin always on, every title lost 6pt
    /// and every lane stood further in for a tab that was never there
    /// (01.10.2026). The switch is board-wide rather than per lane or per
    /// card, so lanes never differ from each other and a date badge stands in
    /// the same place on every row; it happens once, when the first size is
    /// set, and animates.
    static func laneMargin(sized: Bool) -> CGFloat {
        sized ? sizeTabOverhang + sizeTabAir : 12
    }
    /// A card's own text margins. Leading is wider because the list stripe
    /// sits inside it; the zone hairlines follow the same insets. Trailing
    /// follows the same switch as `laneMargin(sized:)`.
    static let cardInsetLeading: CGFloat = 14
    static func cardInsetTrailing(sized: Bool) -> CGFloat {
        sized ? sizeTabOverhang + sizeTabAir : 12
    }
    // Card heights: one grid, two sizes.
    //
    // A ticket is one of exactly two heights, and the tall one is four of
    // the short one. Both were intrinsic before — whatever the content
    // happened to measure — so a Backlog row grew a point when it carried a
    // date badge, and a working-lane card ranged from 118 to 133 depending
    // on how many lines its note and title took. Four columns side by side
    // then had four different row rhythms, none of them a multiple of the
    // others, and the board read as slightly out of true without it being
    // obvious why.
    //
    // Fixed rather than minimum, because "same size" has to hold for the
    // card that has the most to say, not just the emptiest one.

    /// The storage lanes' single-line row: 15pt text plus 9pt above and
    /// below, rounded up the one point a date badge needs. Also the drop
    /// placeholder's height — which is finally the truth rather than a
    /// close guess.
    static let compactCardHeight: CGFloat = 38
    /// The working lanes' card. Exactly four short rows, which is the
    /// smallest multiple that still holds the fullest ticket the anatomy
    /// allows — a three-line title over a three-line note measures 141, and
    /// three rows would be 114. The slack sits in the notes zone, where the
    /// card wants air anyway (see `CardView.fullBody`).
    static let fullCardHeight: CGFloat = compactCardHeight * 4
    // The menu bar tray. A menu bar panel, not a small board (retaken
    // 11.09.2026): one layer of glass, sections and rows like a menu.

    /// Wide enough for a title to be read, not just recognised — the tray
    /// is opened to finish something, and "Romina bei Live Akt…" is not a
    /// thing one can finish. The width of the system's own panels.
    static let trayWidth: CGFloat = 340
    /// The tray's minimum clearance from a screen's side edge.
    static let trayEdgeClearance: CGFloat = 8
    /// How the panel hangs from its status item — the system's own numbers,
    /// measured against this app's own `NSMenu` opened from the same item and
    /// checked against Time Machine's (13.09.2026): the menu's left edge
    /// stands 4 pt left of the item's left edge, and its top 1 pt below the
    /// menu bar. A first measurement the day before read 3 and left the panel
    /// one point off its neighbours. Centred under the item, as the panel was
    /// before, it looked unlike every other menu up there.
    static let trayMenuEdgeInset: CGFloat = 4
    static let trayMenuTopGap: CGFloat = 1
    /// The panel's inner margin, a menu's own: a menu's highlight stands 5 pt
    /// in from its edge (measured 13.09.2026), and so do the rows' here.
    static let trayPadding: CGFloat = 5
    /// Above the first head: what the system's panels give, so the first
    /// line does not cling to the rim.
    static let trayTopPadding: CGFloat = 9
    /// The air on each side of the hairline between two groups. Half what it
    /// was while air alone did the separating: the line carries the division
    /// now, so the space around it only has to keep it from touching the
    /// text (12.09.2026, retaken — see `MenuBarTrayView.separator`).
    static let trayGroupSpacing: CGFloat = 6
    /// A row's own text margin, inside the highlight. With `trayPadding` it
    /// puts the first letter 16 pt from the glass edge — where a menu's text
    /// and its separators begin (measured 13.09.2026), so a head in here and
    /// an item in the menu beside it start on one line.
    static let trayRowInset: CGFloat = 11
    /// One menu row. The system's own menu rows are 22–24pt; two more for
    /// a target that is dragged onto, not just clicked.
    static let trayRowHeight: CGFloat = 26
    /// How far a moved row travels while it fades into its new section —
    /// a nudge, not a slide (14.09.2026).
    static let trayFlowOffset: CGFloat = 4
    /// The list's colour as a dot in front of the title — the one piece of
    /// context a glance uses, in the smallest form that still reads.
    static let trayDotSize: CGFloat = 7
    /// The field at the margin that holds an app icon in the footer rows.
    /// Heads have no glyph (23.09.2026): the system's section heads are bare
    /// text; the rows' glyphs live in their own, indented field
    /// (`trayRowGlyphSlot`).
    static let traySymbolSlot: CGFloat = 16
    /// From a glyph's field to its text. Tighter than the gap between the
    /// other parts of a row: the glyph belongs to the word beside it.
    static let traySymbolGap: CGFloat = 6
    /// How far a row steps in under its head. This is what makes the panel a
    /// tree rather than a list — head at the margin, entries beneath it, the
    /// way the Finder and Reminders sidebars do it. A first cut (12.09.2026,
    /// morning) put head and title on one x and the panel read as seven
    /// equal lines with a glyph in front.
    static let trayRowIndent: CGFloat = traySymbolSlot + traySymbolGap
    /// An app icon in a menu row — the size a menu draws them (the Finder's
    /// "Open With", Spotlight), in the footer's glyph field.
    static let trayAppIconSize: CGFloat = 16
    /// The field for a row's own glyph — the list's dot, the capture's plus.
    /// Narrower than the head's, because it holds smaller things and
    /// because a second 16-pt column would push the titles too far in.
    static let trayRowGlyphSlot: CGFloat = 12
    /// The panel's corner: rounder than a menu, flatter than a Control Centre
    /// module — Liquid Glass reads rounder than the same material with a tight
    /// corner. The row highlight sits one step under it, per the nesting rule.
    static let trayRadius: CGFloat = 12
    static let trayRowShape = RoundedRectangle(cornerRadius: 6, style: .continuous)
    /// The columns a row's trailing facts stand in — the dwell time and the
    /// due date —, each reserved by every row of a section as soon as one
    /// row shows it, the way an `NSMenu` gives every item the key-equivalent
    /// column once one item has a shortcut. Without that, titles beside a
    /// fact ended a word earlier than titles without one, and the ragged
    /// edge read as disorder (13.09.2026, user). Minimums, not widths: the
    /// widest labels measured at 11 pt are "Überfällig" (51 pt) and
    /// "99 Tage" (42 pt); a label that ever measures more pushes the title
    /// instead of losing its own last letters.
    static let trayDueColumn: CGFloat = 52
    static let trayDwellColumn: CGFloat = 44
    /// An overdue date written as text: the system's own red, as Reminders
    /// writes its overdue dates. Not `overdueFill` — that one is darkened
    /// for white text *on* it and, used as text, dropped to ~2:1 on the dark
    /// panel (review, 13.09.2026).
    static let overdueText = Color.red
    /// A section a row is about to land in. Faint: a menu highlights, it
    /// does not announce.
    static let trayDropTint: Double = 0.12
    /// Around the panel's waiting and refused-access states, which are a
    /// sentence and a button rather than rows.
    static let trayNoticePadding: CGFloat = 16

    /// A card only reports its dwell time once it has lingered this long —
    /// below it, sitting in a column is simply normal. The number itself
    /// lives on `KanbanCard`, where the panel's rule can also read it.
    static let agingThresholdDays = KanbanCard.agingThresholdDays

    // Radii, stepped down with nesting depth so a card's corner never looks
    // wider than the lane holding it.
    static let columnRadius: CGFloat = 14
    static let cardRadius: CGFloat = 11

    // Shapes. Always `.continuous`: `RoundedRectangle(cornerRadius:)` defaults
    // to `.circular`, a plain arc, while every shape macOS itself draws — the
    // window, sheets, popovers and each Liquid Glass control — is the
    // continuous squircle. Mixing the two is the difference between "native"
    // and "nearly native" that a viewer notices but cannot name. Exported as
    // tokens so the style cannot be forgotten at an individual call site.
    static func columnShape(_ scale: CGFloat) -> RoundedRectangle {
        RoundedRectangle(cornerRadius: columnRadius * scale, style: .continuous)
    }
    static let columnShape = columnShape(1)
    static func cardShape(_ scale: CGFloat) -> RoundedRectangle {
        RoundedRectangle(cornerRadius: cardRadius * scale, style: .continuous)
    }
    static let cardShape = cardShape(1)
    // The size tab — a clear index tab clipped onto the card's trailing edge
    // (CONCEPT.md, "T-Shirt-Größen"). One rule fixes every number: the tab
    // sits centred on the edge, half on the card and half in the lane margin,
    // and leaves the row's own 8pt rhythm (`sizeTabAir`) on both sides — to
    // the card's content and to the lane's wall. Lane margin and trailing
    // inset grow from 12 to 18 for it once a size is in use (see
    // `laneMargin(sized:)`); the columns are 12pt wider than they were
    // before sizes existed, so a card with a tab is as wide as a card always
    // was (01.10.2026).
    //
    // Two measured builds came before this one. 16×22 with 4pt of air read
    // as crammed. 16×20 with 8pt of air still did, and the reason was inside
    // the tab: 3.5pt beside the letter against 6pt above it. A square gives
    // the letter the same room on all four sides, and at the date badge's
    // height the two share their top and bottom lines.
    //
    // All of it in points at display size 1; like every card measure, the
    // views multiply by the board's scale.
    static let sizeTabSide: CGFloat = 20
    static let sizeTabOverhang: CGFloat = sizeTabSide / 2
    /// The gap between any two things in a card row — and so the tab's too.
    static let sizeTabAir: CGFloat = 8
    /// Centres the tab on the first 38pt band — the middle of a Backlog row,
    /// and the same spot on an unfolded card, which grows downward past it.
    static let sizeTabTop: CGFloat = (compactCardHeight - sizeTabSide) / 2
    /// Rounder than a key cap: between the badge's capsule and the card's own
    /// corner, so the row holds one family of round forms.
    static func sizeTabShape(_ scale: CGFloat) -> RoundedRectangle {
        RoundedRectangle(cornerRadius: 6.5 * scale, style: .continuous)
    }
    /// Frosted clear plastic, drawn rather than sampled. Both system glasses
    /// were measured first (30.09.2026): `.glassEffect` turns flat grey
    /// whenever the window is inactive — which on a second screen is nearly
    /// always — and `NSVisualEffectView` reads as a grey patch on white paper.
    /// What lies under the tab is two flat colours and one edge, so there is
    /// nothing for a blur to do except soften the edge that is meant to show.
    ///
    /// Dark mode lightens what lies beneath, and the tab stands out from card
    /// and lane alike. Light mode cannot mirror that with white — the paper is
    /// already white, and a white tab on it was told apart by its shadow alone
    /// (01.10.2026, user: tab and background too alike). So there it is a
    /// dense, faintly grey frost: a step darker than the paper, a step lighter
    /// than the lane, distinct from both. Dense also so the edge underneath is
    /// a hint, not a split: at 0.55 the letter stood on a background cut in
    /// two tones.
    ///
    /// Dark mode follows the same rule since the review of 01.10.2026: as
    /// clear glass (white at 0.15) the card's edge ran through the letter as
    /// a hard line. Half as clear, the edge is still there to see and the
    /// letter stands on one surface.
    static func sizeTabFill(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(white: 0.52).opacity(0.5) : Color(white: 0.92).opacity(0.9)
    }
    /// The rim catches light from above, like every glass edge on macOS 26 —
    /// a flat grey outline made the tab a checkbox. On white paper the rim
    /// disappears and the shadow alone lifts the tab, which is the point: no
    /// drawn line crosses the card.
    static func sizeTabRim(_ scheme: ColorScheme, _ contrast: ColorSchemeContrast) -> LinearGradient {
        let colors: [Color] = if contrast == .increased {
            [cardBorder(contrast), cardBorder(contrast)]
        } else if scheme == .dark {
            [.white.opacity(0.42), .white.opacity(0.12)]
        } else {
            [.white, .white.opacity(0.55)]
        }
        return LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom)
    }
    static func sizeTabShadow(_ scheme: ColorScheme) -> (color: Color, radius: CGFloat, y: CGFloat) {
        (Color.black.opacity(scheme == .dark ? 0.28 : 0.16), 2, 1)
    }
    /// The opened card. Its corner grows with it — the same note brought
    /// closer, not a lane-sized corner stretched across twice the width,
    /// which is what makes an enlarged panel look flat.
    static func openCardShape(_ scale: CGFloat) -> RoundedRectangle {
        RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
    }
    static let openCardShape = openCardShape(1)
    /// What lifts the opened card off the dimmed board: one wide, soft
    /// shadow on top of the resting contact shadow every card has. The
    /// board's largest shadow, for the one thing held up in front of it —
    /// lane cards keep their two small ones. A token since 23.12.2026; the
    /// value stood inline in `TicketEditSheet` before.
    static let openCardShadow = (color: Color.black.opacity(0.22), radius: CGFloat(30), y: CGFloat(12))
    /// Text margins in the opened card, wider than a lane card's for the same
    /// reason its type is larger: it is read, not scanned.
    static let openCardInset: CGFloat = 20
    /// Caption to the field it names, in the opened card.
    ///
    /// It was 3 — less than the 4pt the hover wash bleeds past the field's
    /// own frame (see `editableHint`), so approaching a field pushed its
    /// highlight up into the line box of the caption naming it, and the
    /// label read as part of the box about to be typed in. 6 leaves the wash
    /// 2pt clear of it. The pair still binds: the next caption down is 25pt
    /// away across a zone divider, four times this gap.
    static let editorCaptionSpacing: CGFloat = 6

    /// One shape for every chip that carries a small, quiet value — the date
    /// badge on a card and the count in a lane header. These had drifted into
    /// three different treatments for one role (rounded rect 6, capsule,
    /// rounded rect 7) at two different fill strengths. Same role, same shape,
    /// same fill; the capsule is also what macOS 26 uses for value chips.
    /// The search field deliberately stays a rounded rect: it is an input
    /// control, not a value, and should not read as one.
    static let chipShape = Capsule()
    /// The air inside a chip — the lane's count capsule and the card's date
    /// badge alike. They were 2 pt and 3 pt tall, under the line above that
    /// says one shape serves every chip; 3 pt is the one the size tab is
    /// measured against (20 pt, "as tall as the date capsule"). The menu bar
    /// panel's over-limit count is not a chip: it is head text that takes a
    /// tint, and keeps its own tighter fit so the head does not change
    /// height when the limit is passed.
    static let chipPaddingHorizontal: CGFloat = 7
    static let chipPaddingVertical: CGFloat = 3
    static let chipFill: Double = 0.7

    /// A WIP limit is a statement about *capacity*, not urgency, so it stays
    /// out of the warm family (orange = due today, red = overdue). Teal reads
    /// as neutral flow and, unlike the accent colour, cannot collide with a
    /// user who runs their system in orange.
    static let wipLimitTint = Color.teal

    // Badges. Three weights carry urgency: solid (overdue), tinted (today),
    // quiet grey (everything else). System colours are calibrated as fills and
    // glyphs, never as small text on a light background — Reminders and
    // Calendar both use orange as a plane, not as a label. So the tint colours
    // the capsule and the label always takes a system text colour.
    static let badgeTintFill: Double = 0.22
    /// System red behind white 11pt semibold lands near 3.5:1 — under the
    /// 4.5:1 minimum. Darkening the fill keeps the alarm and clears the bar.
    static let overdueFill = Color.red.mix(with: .black, by: 0.24)
    /// The over-limit capsule needs the same treatment as a badge: teal text
    /// on a teal wash measured ~2:1, so the label moves to the system colour
    /// and the capsule carries the teal.
    static let wipCapsuleFill: Double = 0.28

    // Contours. Depth here is carried almost entirely by contour rather than
    // fill (the lane wash is only 6.5% in light mode), so Increase Contrast
    // has to reach these values — otherwise the setting does nothing on the
    // board's two most important edges.
    static func columnBorder(_ contrast: ColorSchemeContrast) -> Color {
        Color.primary.opacity(contrast == .increased ? 0.30 : 0.12)
    }

    static func cardBorder(_ contrast: ColorSchemeContrast) -> Color {
        Color.primary.opacity(contrast == .increased ? 0.26 : 0.10)
    }

    /// Top edge of a card catches light, like the edge of a paper note.
    static let cardTopHighlight = Color.white.opacity(0.5)

    /// Cards stay neutral paper (Apple surfaces are never tinted wholesale);
    /// the Reminders list color appears as a slim marker stripe on the
    /// leading edge, the way physical tickets carry a color code.
    static let cardStripeWidth: CGFloat = 3

    // Surfaces. Cards are OPAQUE paper: translucent materials made card
    // brightness depend on the wallpaper behind the window, which inverted
    // the elevation (cards rendered darker than the lanes). Solid fills keep
    // the depth order deterministic — lanes always recede below the window
    // glass, paper always sits above them ("elevated = lighter" in dark).
    static func columnFill(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.black.opacity(0.25) : Color.black.opacity(0.065)
    }

    /// Finished work recedes a step — but only a step. Dimming it to the
    /// ~92% that "receding" suggests would collapse the contrast against
    /// the lane (measured: 28 grey values down to 6) and undo the elevation
    /// entirely, so the paper stays bright and the shadow does the receding.
    static func cardFill(_ scheme: ColorScheme, isDone: Bool = false) -> Color {
        if scheme == .dark {
            return isDone ? Color(white: 0.22) : Color(white: 0.25)
        }
        return isDone ? Color(white: 0.97) : .white
    }

    /// What a glass surface becomes when "Transparenz reduzieren" is on.
    ///
    /// The setting is about seeing *through* the window to the desktop, so it
    /// only ever concerns real materials — `columnFill` and `cardFill` need no
    /// stand-in at all: one is black at a few percent over an opaque window
    /// background, the other is already a solid colour. Both were nonetheless
    /// swapped for semantic AppKit colours, and those carry their own relative
    /// order: in dark mode `controlBackgroundColor` (0.118) is *darker* than
    /// `underPageBackgroundColor` (0.157), so every card sank below the lane
    /// it lay on and the "+" disc read as a hole. Turning on an accessibility
    /// setting inverted the one thing the opaque fills exist to guarantee.
    ///
    /// So the fallbacks are gone, and what is left is this: one tone for the
    /// chrome that really is glass — the tooltip, the empty-board notice, the
    /// "+" disc. It sits *above* paper (0.32 against the card's 0.25 in dark),
    /// because chrome floats over the board rather than lying on it.
    static func opaqueGlassFill(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(white: 0.32) : .white
    }

    /// The lane's inner shadow, the last of the well tokens to still be one
    /// fixed value. `columnFill`, `wellFill` and `editableHoverFill` all
    /// branch by scheme; black at 10% over the dark lane's own 25% black was
    /// effectively invisible, so in dark mode the recess was carried by its
    /// contour alone.
    static func columnInnerShadow(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.black.opacity(0.35) : Color.black.opacity(0.10)
    }

    /// Grouped content inside a popover — the stats window's wells.
    ///
    /// Not `columnFill`, which they used to borrow. That value is tuned for a
    /// lane cut into the window's large glass sheet, where dark mode needs a
    /// heavy 25% black to read as a recess; dropped into a popover it made
    /// the wells nearly opaque slabs, so the panel was visibly less
    /// see-through in dark than in light. Measured side by side, that was a
    /// 3.8× difference in overlay strength between the two modes.
    ///
    /// Dark lifts with white rather than pressing with black, which is how
    /// the system grouped content on a dark material (Control Centre modules,
    /// Notification Centre cards) and the only way to separate a group
    /// without spending the translucency the material exists for. Both modes
    /// now sit near 5–7%, so the panel reads equally glassy either way.
    static func wellFill(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.07) : Color.black.opacity(0.05)
    }

    /// The wash under an editable field while the pointer is over it.
    ///
    /// Much fainter than `columnFill`: a lane is a place, this is only a hint
    /// that you may type here. It exists because the opened card sets its
    /// title and notes as plain text — right for a card, but it leaves
    /// nothing to say the text can be changed until you have already clicked
    /// it. Shown on approach and gone again, so the card at rest stays paper.
    static func editableHoverFill(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.06) : Color.black.opacity(0.045)
    }

    /// Corner of that wash. One step under the card's own, per the nesting
    /// rule: what sits inside a shape never curves wider than it.
    static func editableHoverShape(_ scale: CGFloat) -> RoundedRectangle {
        RoundedRectangle(cornerRadius: 6 * scale, style: .continuous)
    }
    static let editableHoverShape = editableHoverShape(1)

    // Card shadows: tight contact shadow + soft ambient = physical elevation
    static let cardShadowResting = (color: Color.black.opacity(0.10), radius: CGFloat(1.5), y: CGFloat(1))
    static let cardShadowAmbient = (color: Color.black.opacity(0.05), radius: CGFloat(5), y: CGFloat(3))
    static let cardShadowHover = (color: Color.black.opacity(0.16), radius: CGFloat(9), y: CGFloat(5))

    /// Wells that zone the stats popover's sections — the lanes' recessed
    /// treatment at panel scale, the way the system's own inset groups zone
    /// Settings. Same fill as a lane (`columnFill`), radius one step under
    /// the tooltip's per the nesting rule. Not glass: a well is content
    /// sitting *in* the popover's glass, and the one thing it must never do
    /// is blur what is behind it a second time.
    static let wellShape = RoundedRectangle(cornerRadius: 9, style: .continuous)

    // Tooltips. Chrome, not content — so glass is right here, unlike on a
    // card. The radius is the card's own, less one: a tooltip rests directly
    // on paper, and matching its curve family is what keeps it from reading
    // as a foreign box dropped onto the board.
    static let tooltipRadius: CGFloat = 10
    static let tooltipShape = RoundedRectangle(cornerRadius: tooltipRadius, style: .continuous)
    /// A hard cap, not a width. The panel measures its own text and only
    /// wraps once a line would pass this — so a three-word tooltip stays
    /// three words wide instead of sitting in an oversized plate.
    static let tooltipMaxWidth: CGFloat = 240
    /// Slower than a hover highlight, faster than the system's own tooltip:
    /// long enough not to fire while the cursor crosses the board, short
    /// enough that looking something up does not feel like waiting.
    static let tooltipDelay: Duration = .milliseconds(450)
    /// Two layers, like a card — but lifted. The contact shadow keeps its
    /// edge readable on white paper, the ambient one says it is floating
    /// rather than lying on the board.
    static let tooltipShadowContact = (color: Color.black.opacity(0.10), radius: CGFloat(2), y: CGFloat(1))
    static let tooltipShadowAmbient = (color: Color.black.opacity(0.14), radius: CGFloat(16), y: CGFloat(6))

    // Motion
    static let hoverAnimation: Animation = .easeOut(duration: 0.16)
    static let dropTargetAnimation: Animation = .easeOut(duration: 0.15)
    /// A count capsule taking or losing its over-limit tint — on the board's
    /// lane heads and in the menu bar panel alike.
    static let capsuleAnimation: Animation = .easeInOut(duration: 0.2)
    /// The dashed outline of a place a card belongs: the drop placeholder and
    /// the empty lane's standing slot. One stroke, so the two read as the
    /// same statement in two colours — they were 1 pt / 4-4 and 1.5 pt / 5-4,
    /// under a comment promising they were identical.
    static let slotStroke = StrokeStyle(lineWidth: 1.5, dash: [5, 4])
    /// A card changing lanes — the board's single most common movement, so
    /// its speed *is* the board's sense of pace: this one curve drives every
    /// reflow when `store.cards` changes (a card leaving one lane, arriving
    /// in another, the rest closing the gap — see `BoardView`), and the
    /// arrival scale-in rides it too. Short and lightly sprung on purpose —
    /// quick enough to stay under a fast hand, with just enough bounce to
    /// read as reactive rather than as a slow slide. It was a flat 0.35s
    /// spring, which left every move feeling a beat behind the drop.
    static let cardMoveAnimation: Animation = .spring(duration: 0.22, bounce: 0.18)

    /// Unfolding a lane, and folding it back.
    ///
    /// The largest layout change the board can make — eleven or more rows
    /// appearing at once — and for a long time it also had the *fastest*
    /// curve on the board: a 0.2s ease-out, shorter than a single card
    /// changing lanes, with every revealed card playing its own arrival
    /// scale-in on top. Fifteen tickets popping in together inside a fifth
    /// of a second reads as the lane being thrown open, which is a lot of
    /// noise for "here is what was already there".
    ///
    /// So: slower than a card's move rather than quicker. The bigger the
    /// change, the more time the eye needs to follow it — and nothing here
    /// has *happened*, so nothing should snap. Motion is spent on events
    /// (see `settleDelay`); a fold is a disclosure, and a disclosure
    /// unrolls.
    ///
    /// Ease-in-out, and deliberately **not** a spring. A spring — even
    /// critically damped, even with `bounce: 0` — leaves at full speed and
    /// brakes into place: that is the shape of something *arriving*, and it
    /// was still the wrong character here even at a longer duration. It read
    /// as the lane being flung open a little more slowly. Ease-in-out starts
    /// from rest, so the pile begins to move rather than being thrown, and
    /// settles the same way at the other end. It is also the only curve on
    /// this board with no physical metaphor at all, which is right for the
    /// one gesture that moves nothing — the cards were always there.
    ///
    /// 0.35 s, against 0.22 for a card changing lanes: one and a half times
    /// the time for roughly ten times the distance. Not proportional — that
    /// would take seconds — but far enough from the board's working pace
    /// to read as a different kind of act, and in the range the system
    /// gives its own disclosures (an outline view opens in ~0.25–0.3 s, a
    /// Control Centre module grows in ~0.3 s). It was half a second until
    /// 13.09.2026; in the menu bar panel, where the same fold plays, that
    /// read as slow (user). One value for board and panel, on purpose:
    /// the same gesture must look the same in both.
    ///
    /// The revealed cards drop their scale-in for the same reason — see
    /// `ColumnView.isFolding`.
    static let foldDuration: TimeInterval = 0.35
    static let foldAnimation: Animation = .easeInOut(duration: foldDuration)
    /// How long a just-arrived card waits before its settle plays — the
    /// transit above plus a small margin. The board's feedback runs on two
    /// clocks: the *hand's* (haptics and the chime, immediate at the drop —
    /// the hand acted now and its answer must not lag) and the *board's*
    /// (the visual settles — the pull shake, the completion pen stroke —
    /// which react to the card being *there*, so they hold until the reflow
    /// and fade-in have landed). Without this delay the shake began while
    /// the card was still fading in, a reward playing mid-flight for an
    /// arrival that had not happened yet — which read as broken, not as
    /// eager. Motion is spent on things that just happened, never on a
    /// standing invitation: an empty lane is its own pull signal — Kanban's
    /// answer to "what should I start next" has always been the free slot
    /// on the board, not an effect layered over it.
    static let settleDelay: Duration = .milliseconds(240)
    /// Taking a ticket off the board, and putting it back.
    ///
    /// A spring, because every panel macOS opens is sprung — but damped
    /// almost flat. The pull shake bounces on purpose; this must not. A
    /// card you are about to read should arrive and stop, and an overshoot
    /// at this size reads as a wobble rather than as life.
    ///
    /// One constant for the whole gesture: the lanes going out of focus, the
    /// board dimming and the card growing all run on this, so it reads as one
    /// movement instead of three that happen to coincide.
    static let cardOpenAnimation: Animation = .spring(response: 0.30, dampingFraction: 0.86)

    /// How far under full size the card starts. Small on purpose — enough to
    /// read as arriving, not so much that it flies in.
    static let cardOpenScale: CGFloat = 0.92
}

/// The board's type scale.
///
/// Typography was the one design axis with no tokens: every size sat inline
/// at its call site. That is how the lane header and the card title ended up
/// 13pt and 14pt at the same weight and the same colour — a difference too
/// small to read as hierarchy, so the two competed instead of ranking.
/// Separation comes from weight and colour (see `ColumnView.header`), not
/// from a single point of size.
///
/// The two card titles below are the same rule applied a second time: one
/// size, two weights.
///
/// Colour ranks with it, and there are exactly two — each with one meaning,
/// so a shade of grey is never just a shade:
///
/// - **primary** — what the ticket SAYS: its title and its note, on the card
///   and in the opened editor alike.
/// - **secondary** — what merely describes it: the footer facts (list name,
///   dwell time), field captions, lane headers.
///
/// The split is content against annotation, not important against
/// unimportant — which is why a note keeps its colour when a card is opened.
/// Ranking it down on the card made the same body of writing look like two
/// different things on the way into the editor; on the card the title still
/// leads, carried by size and weight (15pt semibold over 12pt regular), the
/// same pair that separates them in the editor.
///
/// "No Notes", "No URL", "No Date" are secondary, and that is the
/// rule rather than an exception to it: a placeholder is not what the ticket
/// says, it is the app saying there is nothing — annotation, like a caption.
/// They were briefly primary, on the argument that the words already say
/// "empty"; on screen that made "No Notes" indistinguishable from a real
/// note, and put "No Date" in the same black as a date. There is still no
/// third shade — this is the second one, doing what it is for.
///
/// A one-rank board would have no way to separate a ticket from what
/// annotates it; a third stopped reading as hierarchy at all — see the list
/// name in `CardView.fullBody`.
enum BoardText {
    // One size for every card title, in two weights. 15 rather than the
    // original 14 for glanceability on a board that is looked at from across
    // the room — and the same 15 in the storage lanes, because a card that
    // changes lane is the same card: its name must not resize under the
    // cursor while it is being dragged. What the lane decides is how much of
    // a card is shown (notes, dates, dwell time — see
    // `KanbanStatus.cardDensity`), never how loud its name is.
    //
    // Two sizes here meant the title jumped 13 → 15 plus a weight step on
    // every move, which read as the card being replaced rather than
    // relocated. Weight alone carries "working lane" now — semibold against
    // regular, see `titleCompact` — and the 13pt lane header sits further
    // from both than it did from either before.

    /// Card title in the working lanes — the board's primary content.
    static func title(_ scale: CGFloat) -> Font { .system(size: 15 * scale, weight: .semibold) }
    static let title = title(1)
    /// Card title in the single-line lanes, where a row is a list entry
    /// rather than a ticket. Same size, regular against the working lanes'
    /// semibold.
    ///
    /// It was medium until 23.12.2026 — one step under semibold, and on
    /// screen the step did not read: thirteen Backlog rows stood as heavy as
    /// the two cards in work, so the lanes that only store outweighed the
    /// lanes where work happens. Two weights with a rung between them is
    /// also the ladder the system's own text styles use (regular for
    /// content, semibold for emphasis); medium stays where it was measured
    /// for a reason of its own — the size tab's letter, the fold line.
    static func titleCompact(_ scale: CGFloat) -> Font { .system(size: 15 * scale, weight: .regular) }
    static let titleCompact = titleCompact(1)
    /// Lane header. Always paired with the secondary foreground: a header
    /// labels content, it is not content.
    static func header(_ scale: CGFloat) -> Font { .system(size: 13 * scale, weight: .semibold) }
    static let header = header(1)
    /// Running text — notes excerpt, popover copy.
    static func body(_ scale: CGFloat) -> Font { .system(size: 12 * scale) }
    static let body = body(1)
    /// A row in the menu bar tray — the system's menu size, because the
    /// tray is a menu bar panel and not a small board.
    static let trayRow = Font.system(size: 13)
    /// Chips: date badges, lane counts, dwell time.
    static func chip(_ scale: CGFloat) -> Font { .system(size: 11 * scale, weight: .semibold) }
    static let chip = chip(1)
    /// Quiet metadata — list name, "Show N more", weekday letters.
    static func meta(_ scale: CGFloat) -> Font { .system(size: 11 * scale) }
    static let meta = meta(1)
    /// Inline symbols sitting beside `meta` or `chip` text. Deliberately
    /// smaller than its companion text: a glyph reads at a smaller size than
    /// a letterform does.
    static func glyph(_ scale: CGFloat) -> Font { .system(size: 9 * scale, weight: .semibold) }
    static let glyph = glyph(1)
    /// The letter on a card's size tab. One point above `chip`: a single
    /// capital alone in a square needs the size a word in a capsule does not.
    /// Medium, not semibold: the letter is primary for legibility, and at
    /// semibold a lane of sized cards grew a ladder of black glyphs down its
    /// right edge that outweighed the titles (01.10.2026).
    static func sizeTab(_ scale: CGFloat) -> Font { .system(size: 12 * scale, weight: .medium) }
    /// A single emphasised number — the streak counter.
    static let value = Font.system(size: 12, weight: .semibold)

    // The opened card, one rung up the scale.
    //
    // A card in a lane is scanned at a glance from across the desk; the same
    // card held open is read and typed into. Enlarging the surface alone
    // would only have set lane-sized text in a bigger field — which reads as
    // a card that was stretched rather than one brought closer.
    /// Title field in the opened card.
    static func editorTitle(_ scale: CGFloat) -> Font { .system(size: 17 * scale, weight: .semibold) }
    static let editorTitle = editorTitle(1)
    /// Notes and every value in the opened card.
    static func editorBody(_ scale: CGFloat) -> Font { .system(size: 13 * scale) }
    static let editorBody = editorBody(1)
    /// Field captions in the opened card ("Title", "Due Date"). Semibold
    /// for the same reason `chip` is: small text that has to stay legible.
    static func editorCaption(_ scale: CGFloat) -> Font { .system(size: 12 * scale, weight: .semibold) }
    static let editorCaption = editorCaption(1)
    /// The one inline symbol at editor scale — the "open in Reminders" corner
    /// mark beside the 17pt title. `glyph` (9pt) is sized for the 11–12pt
    /// text elsewhere on the board; scaled to match this larger companion
    /// the same way, an icon reads smaller than the letterform beside it.
    static func editorGlyph(_ scale: CGFloat) -> Font { .system(size: 13 * scale, weight: .regular) }
    static let editorGlyph = editorGlyph(1)

    /// The streak row — flame, count and "days in a row" — set as one
    /// uniform line rather than a hero number with a caption trailing it.
    /// One size, one (regular) weight: nothing in the row outranks anything
    /// else in it, the flame's own colour is the only emphasis it carries.
    static let heroUnitSize: CGFloat = 20
    static let heroUnit = Font.system(size: heroUnitSize, weight: .regular)

    // Tooltip lines. Both 11pt — the rank comes from weight and colour, as
    // everywhere else on this board. The first draft set the lead at 11.5
    // against 11, which is both off the macOS grid (11/12/13) and exactly the
    // half-point distinction this scale exists to prevent.
    //
    // Declared as NSFont because the tooltip measures its own text before
    // drawing it, and a measurement taken in a different font than the one
    // drawn is how text ends up clipped. The SwiftUI faces are derived from
    // these, so the two cannot drift apart.
    static let tooltipLeadFont = NSFont.systemFont(ofSize: 11, weight: .medium)
    static let tooltipDetailFont = NSFont.systemFont(ofSize: 11)
    static let tooltipLead = Font(tooltipLeadFont)
    static let tooltipDetail = Font(tooltipDetailFont)
}
