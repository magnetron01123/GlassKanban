import SwiftUI
import UniformTypeIdentifiers

struct ColumnView: View {
    let status: KanbanStatus

    @EnvironmentObject private var store: RemindersStore
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.undoManager) private var undoManager
    @Environment(\.boardScale) private var scale
    @State private var isTargeted = false
    @State private var expanded = false
    /// True for the length of a fold, so the cards it reveals fade in
    /// instead of playing the arrival scale-in.
    ///
    /// A card that grows the last few percent into place is saying *it just
    /// got here*. The cards a fold uncovers have been in this lane all
    /// along — the fold only stopped drawing them. Fifteen of them claiming
    /// an arrival at once was the single loudest moment on the board, and
    /// it was announcing nothing.
    @State private var isFolding = false
    @State private var moreHovered = false
    @State private var addHovered = false
    /// Height of a real card in this lane, so the drop placeholder can match
    /// it exactly instead of guessing at a constant.
    @State private var cardHeight: CGFloat?

    private var cards: [KanbanCard] { store.cards(for: status) }
    private var singleLine: Bool { status.cardDensity.isSingleLine }

    /// The two stack lanes fold away what the resting board does not need:
    /// Backlog rests at what it could actually pull today and caps a huge pile
    /// at a count, Erledigt rests at the last week and brings back a month on
    /// request (see `DoneWindow`). Same gesture, different cut — one is "there
    /// is a later, and there is more of the same", the other is "there is a
    /// past".
    private var restingCards: [KanbanCard] {
        // No fold while the board is narrowed down. The fold answers "what
        // does the resting board need?" — but a search has already answered
        // that question, and cutting the answer away afterwards leaves the
        // lane showing nothing at all: not the card, and not "Keine Treffer"
        // either, because the card *was* found. Searching for a ticket that
        // is sitting right there and being shown an empty lane is the worst
        // thing Finden can do. The board makes this same call in two other
        // places already — it reveals a card whose editor just closed, and it
        // resets the whole filter rather than let a brand-new ticket hide.
        guard !store.isFiltering else { return cards }
        return Self.restingCut(cards, for: status, foldsNotYetDue: store.foldNotYetDue)
    }

    /// The resting cut as a function, because two places must agree on it:
    /// the lane's own rendering above, and the keep-in-sight check after an
    /// editor closes (see `onChange(of: store.editingCardID)`), which has to
    /// re-derive the cut from *fresh* store data rather than from this
    /// view's captured inputs.
    private static func restingCut(
        _ cards: [KanbanCard],
        for status: KanbanStatus,
        foldsNotYetDue: Bool
    ) -> [KanbanCard] {
        switch status {
        case .backlog:
            return BacklogFold.restingCut(cards, foldsNotYetDue: foldsNotYetDue)
        case .done:
            return DoneWindow.recent(cards)
        // Listed rather than defaulted: a lane added later must fail to
        // compile here, not silently inherit "no fold".
        case .next, .inProgress:
            return cards
        }
    }

    private var displayedCards: [KanbanCard] { expanded ? cards : restingCards }

    /// Whether this lane has more cards than its resting cut shows — i.e.
    /// whether there is a fold at all. Once there is not, `expanded` has
    /// nothing left to mean and is dropped (see `onChange` below), so a lane
    /// opened this morning does not stay open for the rest of the session
    /// and quietly swallow the fold when one would form again.
    private var hasFold: Bool { cards.count > restingCards.count }

    /// True when the lane's content can outgrow its viewport. Used by the
    /// clip exemption below, which is only safe while nothing can scroll.
    private var canScroll: Bool { displayedCards.count > Self.clipSafeCardCount }

    /// Above this many cards a lane is assumed to scroll at any usable window
    /// size. Deliberately conservative: guessing too low only costs the pull
    /// shake its headroom in a lane that is already crowded.
    private static let clipSafeCardCount = 3

    /// How many cards the resting cut folds away right now — the number the
    /// footer offers to bring back, and the reason the footer exists at all.
    private var foldedCount: Int { cards.count - restingCards.count }

    /// What the fold is holding — the tail `restingCut` stopped at.
    private var foldedCards: ArraySlice<KanbanCard> {
        cards.dropFirst(restingCards.count)
    }

    /// True when everything under the fold is there because its turn has not
    /// come, not because the lane ran out of room. Then the line can name the
    /// reason ("3 noch nicht fällig") instead of counting ("3 weitere"), which
    /// is the whole point of cutting at that line: the fold answers *why*.
    /// Delegates to `BacklogFold` (see there) rather than checking this inline
    /// — the decision is exactly the one place a wrong label would misreport
    /// a ripe card as "not due", so it lives where it can be unit-tested.
    private var foldIsAllLater: Bool {
        BacklogFold.canNameNotYetDue(folded: Array(foldedCards))
    }

    /// True while a card from this very lane is being dragged. Dropping it
    /// back here changes nothing, so the lane must not promise a landing
    /// spot it will not honour.
    private var isDragSource: Bool {
        guard let draggingID = store.draggingCardID else { return false }
        return cards.contains { $0.id == draggingID }
    }

    /// Only lanes that would actually receive the card light up.
    private var showsDropFeedback: Bool { isTargeted && !isDragSource }

    /// The card the dragged one will come to rest in front of, nil when it
    /// goes behind everything this lane shows (see `KanbanCard.landingIndex`).
    private var landingBeforeID: String? {
        guard let draggingID = store.draggingCardID,
              let dragged = store.cards.first(where: { $0.id == draggingID }) else { return nil }
        let index = KanbanCard.landingIndex(of: dragged, in: status, among: displayedCards)
        return index < displayedCards.count ? displayedCards[index].id : nil
    }

    /// The invitation lives in the *free slot*, not on a card: Kanban's answer
    /// to "what next" has always been the open space on the board, and putting
    /// it here means no single ticket gets singled out as the one to take.
    ///
    /// Every lane carries one now, not just "In Bearbeitung". Backlog and
    /// Erledigt will rarely be caught empty, but a lane that says nothing at
    /// all when it runs dry reads as a rendering fault rather than as a state.
    ///
    /// Two lanes are fed by a pull and so must not invite one that cannot
    /// happen: "In Bearbeitung" needs something upstream to take, "Als
    /// Nächstes" needs a Backlog to choose from. Backlog and Erledigt are not
    /// pull-fed — one fills from the "+" and the Reminders app, the other by
    /// finishing work — so emptiness alone is reason enough to speak.
    ///
    /// Silent while `EmptyBoardNotice` is up: a board with nothing on it
    /// already says so once, in the middle, and four ghosts murmuring behind
    /// that panel would be the same news four more times.
    private var showsEmptySlot: Bool {
        // Not while the board is narrowed down: the lane is not empty, it is
        // filtered, and "Fertigwerden beginnt hier" over a lane that holds
        // three cards is the app stating something untrue about the board.
        guard cards.isEmpty, store.emptiness == nil, !store.isFiltering else { return false }
        // The rule itself lives on `KanbanStatus`: it is a property of the
        // lane, not of this view.
        return status.invitesWhenEmpty(
            nextIsEmpty: store.cards(for: .next).isEmpty,
            backlogIsEmpty: store.cards(for: .backlog).isEmpty)
    }

    /// Completions done today, for the Erledigt header hint.
    private var todayCount: Int {
        let calendar = Calendar.current
        return cards.filter { $0.completionDate.map(calendar.isDateInToday) ?? false }.count
    }

    var body: some View {
        VStack(spacing: 0) {
            header

            // Hairline between header and cards, like a physical label strip.
            Rectangle()
                .fill(Board.columnBorder(contrast))
                .frame(height: 1)
                .padding(.horizontal, Board.laneMargin(sized: store.usesSizes) * scale)

            ScrollViewReader { scroller in
                ScrollView {
                    LazyVStack(spacing: (singleLine ? 5 : Board.cardSpacing) * scale) {
                        ForEach(displayedCards) { card in
                            // The landing spot stands where the lane's own order
                            // will put the card, not at the foot of the pile.
                            if showsDropFeedback, card.id == landingBeforeID {
                                insertionSlot
                            }
                            // No custom drag preview: SwiftUI rasterizes preview
                            // closures into a bitmap, which turned rotation and
                            // material fills into a pixelated snapshot. The
                            // system's native lift preview renders the card
                            // itself crisply and adds its own depth; the
                            // drag-preview content shape rounds its corners so
                            // no rectangular snapshot edge shows behind them.
                            //
                            // The system snapshots the view's own frame, whatever
                            // the content shape says: with the bare card as the
                            // frame, the half of the size tab that stands out past
                            // the edge was cut off the lifted card (measured
                            // 01.10.2026). So the frame is widened by the tab's
                            // overhang for the drag, and narrowed again below so
                            // the lane's layout never sees it.
                            CardView(card: card)
                                .padding(.trailing, Board.sizeTabOverhang * scale)
                                .contentShape(.dragPreview, CardOutline(
                                    hasSizeTab: CardOutline.hasSizeTab(card),
                                    scale: scale,
                                    trailingInset: Board.sizeTabOverhang * scale))
                                .draggable(card.id)
                                .padding(.trailing, -Board.sizeTabOverhang * scale)
                                // Runs alongside the system drag purely to note
                                // which card is moving. Deliberately additive:
                                // if it ever stops firing, dragging still works.
                                // Threshold 0 so it can never lag the system drag
                                // — at 6pt the source lane briefly treated the
                                // card as foreign and offered itself as a target.
                                .simultaneousGesture(
                                    DragGesture(minimumDistance: 0)
                                        .onChanged { value in
                                            // Threshold 0 keeps the gesture ahead
                                            // of the system drag, but it also fires
                                            // on plain mouse-down — which ghosted
                                            // the card to 40% on every single
                                            // click. The travel check restores the
                                            // distinction without giving the
                                            // threshold back: one pixel of movement
                                            // still comes long before the system
                                            // starts its own drag.
                                            guard value.translation != .zero else { return }
                                            store.beginDrag(cardID: card.id)
                                        }
                                        .onEnded { _ in store.endDrag() })
                                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
                                    // One card is enough to size the placeholder.
                                    if card.id == displayedCards.first?.id {
                                        cardHeight = height
                                        // The pull slot next door borrows this
                                        // measurement (see `nextTopCardHeight`).
                                        if status == .next { store.nextTopCardHeight = height }
                                    }
                                }
                                // A card arriving in a lane settles into place
                                // instead of blinking on: it grows the last few
                                // percent into the shape this lane gives it.
                                // Erledigt and In Bearbeitung are the exceptions,
                                // both for the same reason: a card arriving there
                                // plays its own settle (the completion pen stroke,
                                // the pull shake-and-pop), and a second scale
                                // running underneath it made the arrival stutter —
                                // for the pull, the generic scale-in and the pop
                                // even pull in opposite directions and partly
                                // cancel.
                                .transition(.asymmetric(
                                    insertion: isFolding || status == .done || status == .inProgress
                                        ? .opacity
                                        : .scale(scale: 0.93).combined(with: .opacity),
                                    removal: .opacity))
                        }

                        // The landing spot belongs to the stack of cards, not
                        // behind the lane's furniture. Below the fold line and
                        // the "+" it sat detached from the pile it was promising
                        // to join — in a folded Backlog with a scrolled lane,
                        // often out of sight entirely.
                        if showsDropFeedback {
                            // Behind every card shown: the end of the pile, or a
                            // card that belongs under the fold.
                            if landingBeforeID == nil { insertionSlot }
                        } else if showsEmptySlot {
                            emptySlot
                        }

                        if foldedCount > 0 {
                            moreButton
                        }

                        if status == .backlog {
                            addTicketButton
                        }
                    }
                    .padding(.horizontal, Board.laneMargin(sized: store.usesSizes) * scale)
                    .padding(.top, 10 * scale)
                    .padding(.bottom, 12 * scale)
                }
                // No scroll indicator inside the wells: the system's overlay bar
                // is the one element that would draw *above* the cards and break
                // the lane's depth model (recessed well, paper on top). The fade
                // below is the board's own "there is more" signal, and scrolling
                // itself is untouched.
                .scrollIndicators(.never)
                // "In Bearbeitung" alone gets headroom: the pull shake pops and
                // tilts the top card a few points past its own row, and the
                // scroll viewport clipped those corners flat right under the
                // header — the ticket slid *beneath* the lane's label in the one
                // moment it is the main event. Unclipped, the shaking card draws
                // over the hairline and header (the scroll view is the later
                // sibling), which is the correct depth: paper above chrome. The
                // other lanes keep their clip — with scrolling content, disabled
                // clipping would let scrolled-away cards peek out above the
                // viewport, and no other lane's settle ever leaves its row (the
                // pen stroke stays inside the card).
                // Only while the lane cannot scroll. The headroom exists for the
                // pull shake, which lifts the top card a few points past its row
                // — but unclipped, a lane with more cards than fit also lets the
                // ones scrolled away draw over the header and its count. That is
                // exactly the reason the other lanes keep their clip, and "In
                // Bearbeitung" scrolls as soon as its soft limit is passed
                // ("Passt schon").
                .scrollClipDisabled(status == .inProgress && !canScroll)
                .mask {
                    scrollFade.padding(
                        status == .inProgress
                            ? EdgeInsets(top: -Self.shakeHeadroom, leading: -Self.shakeHeadroom,
                                         bottom: 0, trailing: -Self.shakeHeadroom)
                            : EdgeInsets())
                }
                // The landing spot has to be in sight. Since it stands where
                // the lane's order puts the card, an unfolded lane scrolled
                // to its foot would promise a place at its head, off screen:
                // the lane tinted and no slot anywhere. Entering the lane
                // brings the spot into view — once, on the event, never
                // while the card merely hovers. A lane that fits its
                // viewport has nowhere to scroll and stays still.
                .onChange(of: showsDropFeedback) { _, shows in
                    guard shows, let neighbour = landingBeforeID ?? displayedCards.last?.id else { return }
                    withAnimation(reduceMotion ? nil : Board.dropTargetAnimation) {
                        scroller.scrollTo(neighbour, anchor: .center)
                    }
                }
            }
        }
        .frame(
            minWidth: Board.columnMinWidth * scale,
            maxWidth: Board.columnMaxWidth * scale,
            maxHeight: .infinity,
            alignment: .top)
        .background { columnSurface }
        .overlay { columnContour }
        // Clicking the bare lane — not a card, not a control — is "outside"
        // for any inline edit open anywhere on the board: the usual pattern is
        // that an edit ends when you click away from it. Cards claim their own
        // taps first, so this only ever fires on empty space.
        .onTapGesture {
            store.activeEdit = nil
        }
        .animation(reduceMotion ? nil : Board.dropTargetAnimation, value: showsDropFeedback)
        // `onDrop(of:delegate:)` instead of `dropDestination`: only a
        // DropDelegate can tell macOS which *operation* a drop is, and without
        // that answer the system assumes copy and hangs its green "+" badge on
        // the cursor for the whole drag (found 05.09.2026 while shooting the
        // LinkedIn clip). A lane change is a move; the delegate says so.
        .onDrop(of: [.text], delegate: LaneDropDelegate(
            entered: {
                // No tick for the lane the card came from — nothing snaps there.
                if !isTargeted && !isDragSource { MoveFeedback.dragEnteredTarget() }
                isTargeted = true
            },
            exited: { isTargeted = false },
            perform: { id in
                store.endDrag()
                // The WIP question — raised by the store, for every move route —
                // follows the move. No haptic here: the move itself answers the
                // hand (see `MoveFeedback`, inside `move`), and a second thud
                // from the drop site on top of it was a double knock for one
                // landing.
                _ = store.move(cardID: id, to: status, undoManager: undoManager)
            }))
        // A lane that empties must forget its last card's height, or the
        // standing pull slot gets sized by whatever happened to be here last.
        .onChange(of: displayedCards.isEmpty) { _, isEmpty in
            if isEmpty {
                cardHeight = nil
                if status == .next { store.nextTopCardHeight = nil }
            }
        }
        // Closing an edit must never hide the card that was just in hand.
        // A ticket the "+" just made sorts by the lane's own order — dateless
        // and unprioritized, that is the *end* of the pile, which on a full
        // Backlog lies inside the fold: the editor would close and the new
        // ticket simply would not be there. The same holds for an edit that
        // *moves* a card into the fold (say, its due date was removed). If
        // the card an editor just released exists in this lane but not in
        // its resting cut, the lane opens the fold so the card stays in
        // sight — the fold line flips to "Weniger anzeigen", which also
        // *says* what just happened.
        //
        // The check waits out the editor's close: an *abandoned* creation is
        // only taken back in the editor's `onDisappear`, which fires when
        // the close animation (`Board.cardOpenAnimation`, ~0.3s) finishes —
        // checking immediately would see the doomed empty ticket still in
        // the lane and unfold for a card about to vanish. It also reads the
        // store afresh instead of this view's captured inputs, which are a
        // render old by then.
        // Once there is nothing folded away, "aufgeklappt" has no meaning
        // left. Without this it survived the rest of the session and ate the
        // next fold that would have formed.
        // "Board → Neues Ticket" (⌘N) runs the very same creation the "+"
        // does, rather than a second path with its own rules. Only the
        // Backlog lane listens — that is where new work enters the board.
        .onReceive(NotificationCenter.default.publisher(for: .glassKanbanNewTicket)) { _ in
            guard status == .backlog else { return }
            createTicket()
        }
        .onChange(of: hasFold) { _, stillHasFold in
            if !stillHasFold { expanded = false }
        }
        .onChange(of: store.editingCardID) { previous, current in
            guard current == nil, let closed = previous,
                  status == .backlog || status == .done else { return }
            revealBelowFold(closed, after: .milliseconds(450))
        }
        // The same promise for a card that was dragged here: a recurring
        // ticket with a future date is "not yet due" the moment it lands in
        // Backlog, so the fold swallows it in the very frame it arrives —
        // the card fades out of the lane it left and is never drawn in the
        // one it went to. Nothing on screen says it worked except a number
        // in the fold line going up by one, which reads as a drop that
        // missed. The lane opens instead, exactly as it does for a card
        // whose editor just closed.
        .onChange(of: store.lastLandedCardID) { _, landed in
            guard let landed, status == .backlog || status == .done else { return }
            revealBelowFold(landed, after: Board.settleDelay)
        }
        // Without this a card announces its title and nothing about where it
        // is — on a board, the lane is half the meaning.
        .accessibilityElement(children: .contain)
        .accessibilityLabel(spokenHeader)
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 8 * scale) {
            // Secondary, and that is the hierarchy: the header once sat at
            // 13pt semibold in the primary colour, one point from the card
            // titles and in the same colour, so the label of a group competed
            // with the content inside it. Colour is what settled it. The
            // titles have since moved to 15pt (see `BoardText`), which widens
            // the gap as well — but the colour is still what carries it, and
            // is what the header must keep.
            Text(status.displayName)
                .font(BoardText.header(scale))
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Spacer()
            // A lane header states one number: how many cards are in it. The
            // Erledigt header also carried today's count ("7 · heute 2"),
            // which made the one piece of permanent chrome on every lane say
            // two different things. It survives in the tooltip and the
            // accessibility label — information without pixels.
            Text(countLabel)
                .font(BoardText.chip(scale))
                .monospacedDigit()
                // Counts change one at a time; rolling the digit is how the
                // system animates a number that means something.
                .contentTransition(.numericText())
                // The middle weight of the board's badge scale: a tinted
                // backdrop, never tinted text. Teal on teal measured ~2:1 —
                // the capsule carries the colour, the label stays legible.
                // A solid fill would borrow the weight reserved for overdue;
                // being over capacity is worth noticing, not an emergency.
                // Primary under "Increase Contrast" too: on the capsule the
                // secondary colour measured 2.8:1 in the dark appearance
                // (02.10.2026), the weakest pair on the board, and until
                // then only outlines answered that setting.
                .foregroundStyle(isOverLimit || contrast == .increased
                    ? AnyShapeStyle(.primary) : AnyShapeStyle(.secondary))
                .padding(.horizontal, Board.chipPaddingHorizontal * scale)
                .padding(.vertical, Board.chipPaddingVertical * scale)
                .background {
                    if isOverLimit {
                        Board.chipShape.fill(Board.wipLimitTint.opacity(Board.wipCapsuleFill))
                    } else {
                        Board.chipShape.fill(.quaternary.opacity(Board.chipFill))
                    }
                }
                .animation(reduceMotion ? nil : Board.capsuleAnimation, value: isOverLimit)
                // The over-limit signal is otherwise colour alone.
                .accessibilityValue(spokenCount)
                // Nothing is claimed before the first answer is in — and "0"
                // is a claim. Between access being granted and the first
                // fetch the four heads stood at "0", "0 / 5", "0 / 3", "0":
                // a board announcing it holds nothing, a moment before it
                // fills. Hidden rather than removed, so the head does not
                // change shape when the number arrives.
                .opacity(isAwaitingFirstAnswer ? 0 : 1)
                .accessibilityHidden(isAwaitingFirstAnswer)
        }
        .padding(EdgeInsets(
            top: 12 * scale, leading: Board.laneMargin(sized: store.usesSizes) * scale,
            bottom: 10 * scale, trailing: Board.laneMargin(sized: store.usesSizes) * scale))
        // The whole header band, not just the count capsule. On the capsule
        // alone the tooltip was a 20pt target nobody found — including the
        // person who asked for it — which makes "explicit" true only on
        // paper. The header is the thing you point at when you wonder what
        // this lane is holding.
        .contentShape(Rectangle())
        .boardTooltip(countHelp)
    }

    /// True until the store has heard from EventKit once.
    private var isAwaitingFirstAnswer: Bool { store.emptiness == .loading }

    private var wipLimit: Int? { store.wipLimit(for: status) }
    private var isOverLimit: Bool { wipLimit.map { limitedCount > $0 } ?? false }

    /// What a lane with a limit counts: the whole lane, even while a filter
    /// hides part of it (see `KanbanStatus.headerCount`).
    private var limitedCount: Int {
        KanbanStatus.headerCount(
            visible: cards.count, total: store.totalCount(for: status), hasLimit: wipLimit != nil)
    }

    /// What the capsule counts. Erledigt's membership is defined by its time
    /// window, so the capsule states what the lane shows and grows when the
    /// look back opens. Backlog's cap is a pure display crop — every card is
    /// genuinely in the lane — so its count stays the full pile.
    private var shownCount: Int {
        status == .done ? displayedCards.count : cards.count
    }

    /// The rule belongs on the board, not just in Settings ("make policies
    /// explicit"), so the limit rides along in the count itself.
    private var countLabel: String {
        if let wipLimit {
            return "\(limitedCount) / \(wipLimit)"
        }
        return "\(shownCount)"
    }

    /// One shape for all four lanes: a lead line stating what the lane holds,
    /// then at most a couple of short qualifiers, one per line.
    ///
    /// They used to be four different sentences in three different builds —
    /// Erledigt opened with today's completions while the others opened with a
    /// count, two lanes folded a second fact in behind a "·" and a third used
    /// an em dash. The panel ranks lines, so a second fact belongs on a second
    /// line rather than trailing the first behind a separator.
    private var countHelp: String {
        ([countSummary] + countDetails).joined(separator: "\n")
    }

    /// The same lines for VoiceOver. A line break is silent there, so the
    /// tooltip's lines ran together into one breathless phrase; a full stop
    /// gives each its own pause.
    private var spokenCount: String {
        ([countSummary] + countDetails).joined(separator: ". ")
    }

    private var spokenHeader: String {
        guard !isAwaitingFirstAnswer else { return status.displayName }
        return ([status.displayName, countSummary] + countDetails).joined(separator: ". ")
    }

    /// Every lane opens the same way, so the four read as one family.
    private var countSummary: String {
        guard let wipLimit else { return String(localized: "\(shownCount) cards") }
        return String(localized: "\(limitedCount) of \(wipLimit) cards")
    }

    private var countDetails: [String] {
        var details: [String] = []
        if status == .done, todayCount > 0 {
            details.append(String(localized: "\(todayCount) done today"))
        }
        // Same reasoning as `recurringHint`: a lane that shows less than it
        // could must be able to say so. Once the look back is open, the one
        // thing still missing lives in the Reminders app — named here, at
        // the exact moment someone is digging for it.
        if status == .done {
            if !expanded, foldedCount > 0 {
                details.append(String(localized: "\(foldedCount) older cards"))
            } else if expanded {
                details.append(String(localized: "Older tasks live in Reminders"))
            }
        }
        // Only the state, and only when there is one to name. Under the
        // limit this line used to carry a maxim ("Finish before you stack")
        // — standing advice in a tooltip and in every VoiceOver reading of
        // the header, long after Settings had dropped the same sentence for
        // being one (CONCEPT.md, "Ton der Texte").
        if isOverLimit {
            details.append(String(localized: "Over your limit"))
        }
        if let laterHint {
            details.append(laterHint)
        }
        return details
    }

    /// How much of the count is not ripe yet. Backlog's capsule states the
    /// whole pile — every card in it is genuinely in the lane — so the split
    /// between "could be pulled now" and "comes round later" has to be
    /// readable somewhere, the same reason the WIP limit rides along in the
    /// count ("make policies explicit"). Only ever present when it has
    /// something to report.
    private var laterHint: String? {
        let later = cards.count { $0.isNotYetDue() }
        guard later > 0 else { return nil }
        // Its own string, not the fold line's: this sits under "N of M cards"
        // and refers back to it ("of them"), where the fold line stands alone.
        return String(localized: "\(later) of them not yet due")
    }

    // MARK: - Pieces

    /// Dashed placeholder marking where the dragged card will land.
    private var insertionSlot: some View {
        Board.cardShape(scale)
            .strokeBorder(
                Color.accentColor.opacity(0.35),
                style: Board.slotStroke)
            .background(Color.accentColor.opacity(0.05), in: Board.cardShape(scale))
            .frame(height: slotHeight)
            .transition(.opacity)
    }

    /// The resting counterpart to `insertionSlot`: same card-shaped outline,
    /// so "a card belongs here" reads identically whether or not something is
    /// being dragged. Neutral rather than accent-coloured — accent stays
    /// reserved for the live drop target — and completely static. It is a
    /// standing invitation, not an event, and the board spends motion only on
    /// things that just happened.
    private var emptySlot: some View {
        Board.cardShape(scale)
            .strokeBorder(
                Color.primary.opacity(contrast == .increased ? 0.5 : 0.25),
                style: Board.slotStroke)
            .frame(height: emptySlotHeight)
            .overlay {
                Text(emptySlotText)
                    // Card scale, because this slot stands in for a card: at
                    // `body` it was a 12pt line adrift in a 118pt outline,
                    // reading as a caption for the empty space rather than as
                    // the ticket that belongs there. `titleCompact` is the
                    // card title's size at regular weight — present enough to
                    // fill the slot it occupies, light and secondary enough to
                    // stay the ghost it is.
                    .font(BoardText.titleCompact(scale))
                    .foregroundStyle(.secondary)
                    // One line, always. Two of the four lanes are 38pt tall
                    // (`Board.compactCardHeight`), so a wrap would not fit the
                    // outline it is standing in — and the slot's whole promise
                    // is that it is exactly the size of the card that belongs
                    // there. The strings are kept under the budget this
                    // implies (~28 characters at `Board.columnMinWidth`), so
                    // the truncation this guards against should never be
                    // reached; it is here so a future edit fails visibly small
                    // rather than silently breaking the geometry.
                    .lineLimit(1)
                    .padding(.horizontal, 12 * scale)
            }
            .transition(.opacity)
    }

    /// What each empty lane says. An *indirect appeal* rather than a label:
    /// the slot names what to do, never what the column is for — a board that
    /// explains its own columns is a board that does not trust them.
    ///
    /// Four different sentence shapes on purpose — negated infinitive, a
    /// contrast, "X beginnt hier", "Nur X zählt". Two of them once shared the
    /// "beginnt hier" construction, meant as a rhyme between the two
    /// WIP-limited lanes; side by side on the board they simply read as the
    /// same sentence twice.
    ///
    /// Each lane instead relates to a *neighbour* without copying it. "Als
    /// Nächstes" reaches left: Backlog says collect it out of your head, so
    /// the next lane answers stop collecting, choose. And Erledigt avoids the
    /// "fertig" vocabulary its own neighbour owns, saying what finishing is
    /// *worth* — Kanban's "stop starting, start finishing" in one breath.
    private var emptySlotText: String {
        switch status {
        case .backlog: String(localized: "Get it out of your head")
        case .next: String(localized: "Choose, don't collect")
        case .inProgress: String(localized: "Finishing starts here")
        case .done: String(localized: "Only finished counts")
        }
    }

    /// Matches a real card in this lane; falls back to the lane's own card
    /// metrics while the lane is still empty.
    private var slotHeight: CGFloat {
        cardHeight ?? (singleLine ? Board.compactCardHeight : Board.fullCardHeight) * scale
    }

    /// The slot's height: exactly the ticket that belongs in *this* lane, not
    /// "a card-ish rectangle" next to a visibly different real one.
    ///
    /// `slotHeight` already resolves that per lane — an empty lane has no
    /// measured card, so it falls back to its own density constant (38pt for
    /// Backlog and Erledigt, four times that for the working lanes). The one
    /// special case is "In Bearbeitung", which borrows the measured top card
    /// of "Als Nächstes": that is the card about to land here, both lanes
    /// render at full density, and the promised spot should be the size of the
    /// promise rather than of the generic constant.
    private var emptySlotHeight: CGFloat {
        guard status == .inProgress else { return slotHeight }
        return store.nextTopCardHeight ?? slotHeight
    }

    /// Quick-add for Backlog. Sits right after the last card, like the "+" at
    /// the foot of a lane in familiar Kanban tools — but scaled to this
    /// board's quiet chrome instead of a standalone accent button.
    ///
    /// Creating IS editing: the "+" makes the ticket and lifts it straight
    /// into the card editor, where title, notes, date and everything else
    /// live in one place. The earlier bare title row could hold nothing but
    /// a name and made every other field a second trip. A creation abandoned
    /// without any input is removed again on close (see
    /// `RemindersStore.finalizeNewTicket`) — no untitled ghosts.
    /// One fold, one motion — used by the button and by the keep-in-sight
    /// rule after an editor closes, so a lane never opens two different ways.
    private func toggleFold() {
        fold { expanded.toggle() }
    }

    /// Runs a fold: marks it as one for exactly as long as it lasts, so the
    /// cards it uncovers fade instead of announcing an arrival.
    ///
    /// The flag is cleared by the animation's own completion rather than by
    /// a timer set to roughly the same length — a duration written down
    /// twice is a duration that drifts apart.
    /// Opens the fold if the named card would otherwise be hidden by it — the
    /// one promise this board makes about cards the user just handled: they
    /// never vanish without a trace.
    private func revealBelowFold(_ cardID: String, after delay: Duration) {
        Task { @MainActor in
            try? await Task.sleep(for: delay)
            let laneCards = store.cards(for: status)
            guard !expanded,
                  laneCards.contains(where: { $0.id == cardID }),
                  !Self.restingCut(laneCards, for: status, foldsNotYetDue: store.foldNotYetDue)
                      .contains(where: { $0.id == cardID })
            else { return }
            fold { expanded = true }
        }
    }

    private func fold(_ change: @escaping () -> Void) {
        guard !reduceMotion else {
            change()
            return
        }
        isFolding = true
        withAnimation(Board.foldAnimation, completionCriteria: .removed) {
            change()
        } completion: {
            isFolding = false
        }
    }

    /// The board's one creating gesture, shared by the "+" and by ⌘N.
    private func createTicket() {
        guard let id = store.createTicketForEditing(undoManager: undoManager) else { return }
        withAnimation(reduceMotion ? nil : Board.cardOpenAnimation) {
            store.editingCardID = id
        }
    }

    private var addTicketButton: some View {
        HStack {
            Spacer()
            Button {
                createTicket()
            } label: {
                Image(systemName: "plus")
                    // A touch larger than the toolbar's controls: this is the
                    // one creating gesture on the board, and at the foot of a
                    // lane it has to be found without hunting. Presence through
                    // size, not colour.
                    .font(.system(size: 16 * scale, weight: .semibold))
                    // Secondary, not a flat black glyph: on the earlier
                    // hand-built material the `.primary` plus sat on top of the
                    // glass instead of in it and read as pasted on. The native
                    // glass effect below composites the symbol into the surface
                    // with its own vibrancy, so a softer weight is all it needs.
                    .foregroundStyle(.secondary)
                    .frame(width: 35 * scale, height: 35 * scale)
                    .modifier(AddButtonGlass(reduceTransparency: reduceTransparency, contrast: contrast))
                    // On hover the button lifts exactly like a card — same
                    // -1pt rise, same shadow, same animation — so the board
                    // speaks one depth language: flat at rest beneath the
                    // paper, and anything you are about to pick up comes to
                    // the same height. Without this the cards rose on hover
                    // and the button stayed pinned, which read as broken.
                    .shadow(
                        color: Board.cardShadowHover.color.opacity(addHovered ? 1 : 0),
                        radius: Board.cardShadowHover.radius,
                        y: Board.cardShadowHover.y)
                    .offset(y: addHovered && !reduceMotion ? -1 : 0)
            }
            .buttonStyle(.plain)
            .onHover { hovering in
                withAnimation(reduceMotion ? nil : Board.hoverAnimation) { addHovered = hovering }
            }
            .accessibilityLabel("Add a new task")
            .boardTooltip(String(localized: "Add a new task"))
            Spacer()
        }
        .padding(.vertical, 4 * scale)
    }

    /// The fold line of a stack lane, and the way back out.
    ///
    /// It sits *inside* the scroll content, directly under the last card —
    /// not pinned to the lane's foot, where it lived for a while. The lanes
    /// are always full window height, so the foot-of-lane position left the
    /// link orphaned hundreds of points below a short pile, in dead space no
    /// eye crosses after scanning the cards; it read as window chrome, not
    /// as the list continuing. Under the last card it is exactly where the
    /// scan stops, and where "older" and "more" physically live on a stack:
    /// beneath the pile. The collapse line then sits at the end of what it
    /// folds away — you finish reading the older cards and close the fold
    /// right there.
    ///
    /// A bare text line, not a plated button: the board's own rule is that
    /// glass belongs to the chrome and never to the content plane (see
    /// CONCEPT.md, Design-Anspruch) — the earlier `.glass` footer sat inside
    /// the recessed well as a raised plate and broke exactly that. Body
    /// scale, one step up from the meta it once was, with a chevron carrying
    /// the "there is more" affordance — the quietest mark that says
    /// *control* at first glance; hover still lifts it to primary. Any
    /// louder and it would outrank the cards it serves.
    private var moreButton: some View {
        Button {
            // Folding 15+ cards in or out at once is the largest layout
            // change the board can make, and the one most worth gating on
            // Reduce Motion. `Board.foldAnimation` is deliberately the
            // board's slowest curve — see there.
            toggleFold()
        } label: {
            HStack(spacing: 5 * scale) {
                Text(moreLabel)
                    .font(BoardText.body(scale))
                    // One weight up from body's regular: the only clickable
                    // line at this scale, and it has to read as a link, not
                    // as running text.
                    .fontWeight(.medium)
                Image(systemName: "chevron.down")
                    .font(BoardText.glyph(scale))
                    .rotationEffect(.degrees(expanded ? -180 : 0))
            }
            .foregroundStyle(moreHovered ? AnyShapeStyle(.primary) : AnyShapeStyle(.secondary))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 7 * scale)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        // The line does not ride the fold — it dissolves.
        //
        // It sits under the pile, so unfolding moves its resting place by
        // the full height of the revealed stack. Animating that as travel
        // sent a streak of high-contrast text across half the lane in a
        // third of a second — the fastest-moving thing the board ever drew,
        // and the eye's own anchor (the line just clicked) was the thing
        // doing the racing. An earlier fix kept its identity through the
        // flight (turning chevron, cross-fading label); that made the
        // streak tidier, not calmer.
        //
        // So the platform's distance rule applies: short moves animate,
        // long moves dissolve. `id(expanded)` makes the collapsed and the
        // expanded line two views — the old one fades out where it stands,
        // the new one fades in where it belongs, both on the fold's own
        // curve, and nothing crosses the screen in between. The cards fade,
        // the line fades: one quiet gesture.
        .id(expanded)
        .transition(.opacity)
        .onHover { hovering in
            withAnimation(reduceMotion ? nil : Board.hoverAnimation) { moreHovered = hovering }
        }
    }

    /// "noch nicht fällig" when the fold is purely a later (Backlog's usual
    /// case), "weitere" when it is only the pile being long, "ältere" for
    /// Erledigt (a look into the past) — the word carries what the click will
    /// do. A mixed Backlog fold falls back to the plain count: it is both
    /// things at once, and naming only one of them would misreport the rest.
    private var moreLabel: String {
        switch (status, expanded) {
        case (.done, false): String(localized: "Show \(foldedCount) older")
        case (.done, true): String(localized: "Hide older")
        case (_, false) where foldIsAllLater: String(localized: "\(foldedCount) not yet due")
        case (_, false): String(localized: "Show \(foldedCount) more")
        case (_, true): String(localized: "Show less")
        }
    }

    /// How far the shake may reach past the viewport before the mask cuts
    /// it: pop (+8% of a card) plus tilted corners (~4°) stay well inside.
    private static let shakeHeadroom: CGFloat = 20

    /// Cards fade out at the bottom edge, hinting there is more to scroll
    /// without a hard cut-off.
    private var scrollFade: some View {
        VStack(spacing: 0) {
            Rectangle().fill(.black)
            LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)
                .frame(height: 14)
        }
    }

    // MARK: - Recessed lane surface

    private var columnSurface: some View {
        Board.columnShape(scale)
            .fill(columnFill)
            .overlay {
                // Accent wash while a drag hovers over the lane.
                Board.columnShape(scale)
                    .fill(Color.accentColor.opacity(showsDropFeedback ? 0.07 : 0))
            }
            .overlay {
                // Inner top shadow: the lane is carved into the board.
                Board.columnShape(scale)
                    .inset(by: 0.5)
                    .strokeBorder(
                        LinearGradient(colors: [Board.columnInnerShadow(colorScheme), .clear], startPoint: .top, endPoint: .center),
                        lineWidth: 1.5)
                    .blur(radius: 1.5)
            }
            .allowsHitTesting(false)
    }

    private var columnContour: some View {
        Board.columnShape(scale)
            .strokeBorder(
                showsDropFeedback ? Color.accentColor.opacity(contrast == .increased ? 1 : 0.7) : Board.columnBorder(contrast),
                lineWidth: showsDropFeedback ? 1.5 : 1)
    }

    /// One fill in every mode — the lane is black at a few percent over the
    /// window's own background, not a material, so there is nothing for
    /// "Transparenz reduzieren" to switch off. See `Board.opaqueGlassFill`
    /// for what the old fallback did to the depth order.
    private var columnFill: Color {
        Board.columnFill(colorScheme)
    }
}

/// The circular glass surface behind the Backlog add button.
///
/// `HUDGlassMaterial`, not SwiftUI's native `.glassEffect`. The native effect
/// composites the "+" into the surface with more vibrancy, but it follows the
/// window's active state and offers no way to pin it: the moment the board
/// loses focus — which, on a second screen, is nearly always — the disc and
/// the glyph on it flatten and brighten, and this button became the one element
/// that receded while nothing around it did. Every other glass surface in the
/// app is already this same `HUDGlassMaterial` pinned to `state = .active`
/// (window back, tooltip, empty notice), so reusing it here keeps the button's
/// focused look whether or not the app is frontmost — the board's rule that no
/// element retreats just because the window is inactive (see CONCEPT.md,
/// "Immer-aktiv"). The trade is the native effect's press/hover vibrancy; the
/// hover lift on the button itself (a -1pt rise with a card shadow) carries the
/// press affordance instead. When "Transparenz reduzieren" is on it degrades to
/// the same solid disc the rest of the board uses in that mode.
private struct AddButtonGlass: ViewModifier {
    let reduceTransparency: Bool
    let contrast: ColorSchemeContrast
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content
            .background(disc)
            .overlay { Circle().strokeBorder(Board.columnBorder(contrast), lineWidth: 1) }
    }

    @ViewBuilder
    private var disc: some View {
        if reduceTransparency {
            Circle().fill(Board.opaqueGlassFill(colorScheme))
        } else {
            HUDGlassMaterial().clipShape(.circle)
        }
    }
}

/// The lane's drop target. It exists for one line: `dropUpdated` answers
/// `.move`, which is what keeps the copy badge off the cursor. Everything
/// else mirrors what `dropDestination` used to do — enter and exit drive the
/// lane's highlight, the drop decodes the card id the drag carries.
private struct LaneDropDelegate: DropDelegate {
    let entered: () -> Void
    let exited: () -> Void
    let perform: (String) -> Void

    func validateDrop(info: DropInfo) -> Bool { info.hasItemsConforming(to: [.text]) }
    func dropEntered(info: DropInfo) { entered() }
    func dropExited(info: DropInfo) { exited() }
    func dropUpdated(info: DropInfo) -> DropProposal? { DropProposal(operation: .move) }

    func performDrop(info: DropInfo) -> Bool {
        // macOS sends no exit after a landing; the highlight must not stick.
        exited()
        guard let provider = info.itemProviders(for: [.text]).first,
              provider.canLoadObject(ofClass: NSString.self) else { return false }
        // The provider hands the id over asynchronously — a drop delegate
        // cannot answer with the decoded value the way `dropDestination`
        // did. The move runs on the main queue once the id has arrived; the
        // store raises the WIP question from inside `move` as before.
        provider.loadObject(ofClass: NSString.self) { object, _ in
            guard let id = object as? String else { return }
            DispatchQueue.main.async { perform(id) }
        }
        return true
    }
}
