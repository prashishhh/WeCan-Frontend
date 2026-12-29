# WE CAN design system

The single source for how the app looks on iPhone and Android. It adapts the Apple-style brief (an analysis of apple.com) to phone screens, with the WE CAN logo's colours. The code in `lib/design_system/` implements exactly what is written here: **change both together.**

To see every style on a phone, run the app in debug mode and tap **View styles**, or open `/styles`.

## 1. Principles

- Calm, restrained, Apple-like. Few shadows; surfaces and contrast separate things.
- One accent colour (WE CAN navy), kept for actions and links.
- Same look on iPhone and Android: fonts are bundled, not borrowed from the phone.
- Every style follows the phone's text-size setting. Never put text in a fixed-height box.
- Text meets WCAG AA contrast (4.5:1; 3:1 for borders). A test checks this.

## 2. Fonts

| Use | Font | Why |
| --- | --- | --- |
| Headings (Large Title to Title 3) | **Inter Tight** | Closest free match to SF Pro Display |
| Everything else | **Inter** | Closest free match to SF Pro Text |

SF Pro itself is not used: Apple's licence allows it only on Apple devices, so it can't ship in the Android app. Both fonts are free (SIL Open Font License) and live in `assets/fonts/`, with their licences. They are variable fonts, so any weight from 100 to 900 works.

Weights: **400** regular for reading, **600** semibold for emphasis, headings and buttons, **700** bold for Large Title, Display and Poster, and for section titles on the home page.

## 3. Text styles

Sizes are at the default text size, in points (iPhone) / dp (Android), which match. They follow Apple's iPhone text styles. Body text lines are 1–2 points taller than Apple's, as Inter is taller than SF Pro.

| Style | Font | Size / line height | Weight | Use | Flutter role |
| --- | --- | --- | --- | --- | --- |
| Display | Inter Tight | 38 / 41 | 700 | The one title on a large picture or navy panel | `AppTypography.display` |
| Day | Inter Tight | 60 / 62 | 700 | The day and the time of a plan, the seats left, the name on a profile, and two lines that lead a navy page; grows to 1.1 times at most | `AppTypography.day` |
| Dial | Inter Tight | 46 / 50 | 700 | The length of time in the middle of a dial, and a name while it is typed | `AppTypography.dial` |
| Poster | Inter Tight | 32 / 35 | 700 | The same, when panels share a row, a question or a time on a midnight page, and the person's names | `AppTypography.poster` |
| Large Title | Inter Tight | 34 / 41 | 700 | Screen titles | `headlineLarge`, `displayLarge`, `displayMedium` |
| Title 1 | Inter Tight | 28 / 34 | 600 | Big section titles | `headlineMedium`, `displaySmall` |
| Title 2 | Inter Tight | 22 / 28 | 600 | Section titles | `headlineSmall` |
| Title 3 | Inter Tight | 20 / 25 | 600 | Card and sheet titles | `titleLarge` |
| Headline | Inter | 17 / 22 | 600 | Emphasised lines, list titles | `titleMedium` |
| Body | Inter | 17 / 24 | 400 | Main reading text | `bodyLarge` |
| Callout | Inter | 16 / 22 | 400 | Supporting paragraphs | `AppTypography.callout` |
| Subheadline | Inter | 15 / 21 | 400 | Secondary lines, default text | `bodyMedium` (600: `titleSmall`) |
| Footnote | Inter | 13 / 18 | 400 | Helper text, notes (secondary colour) | `bodySmall` (500: `labelMedium`) |
| Caption 1 | Inter | 12 / 16 | 400 | Labels under icons, timestamps | `AppTypography.caption1` (500: `labelSmall`) |
| Caption 2 | Inter | 11 / 14 | 400 | Smallest allowed text | `AppTypography.caption2` |
| Button | Inter | 17 / 22 | 600 | Button labels | `labelLarge` |

Letter spacing: Inter uses its designers' size-based tracking (slightly tight at 17, neutral at 12). Inter Tight needs none, except Day (-1.8), Dial (-1.2), Display (-1) and Poster (-0.8).

Not used on phones: the brief's 40–80 hero sizes (billboard size on a phone) and 10 legal text (too small; 11 is the minimum).

## 4. Colours

Brand colours come from the logo vector, `design/logo/WeCan-Solid-3-colour.svg`. Neutrals are the brief's Apple greys. Screens use theme roles (`Theme.of(context).colorScheme`), never hex values.

| Role | Light | Dark | Use |
| --- | --- | --- | --- |
| Primary | `#062966` WE CAN navy | `#7DA4E8` navy for dark* | Main buttons, links, focus |
| On primary | `#FFFFFF` | `#031B42` | Text on primary |
| Primary container | `#DCE4F5` | `#1B3A75` | Selected and highlighted areas |
| Secondary | `#031B42` deep navy | `#DCE4F5` | Second brand colour |
| Background | `#FFFFFF` | `#000000` | Screens |
| Card | `#F5F5F7` | `#1D1D1F` | Cards, grouped content |
| Panel card | `#F0F2F6` | `#1C1C1E` | Cards, search and round buttons on the home page (`AppPanelColors`) |
| Panel secondary text | `#62656E` | `#A1A1A6` | Less important words on a panel card or tint |
| Panel tint | `#E8EDF6` | `#141E33` | Behind an icon where a picture is missing |
| Feature panel | `#062966` | `#062966` | Navy panels with white text |
| Midnight | `#0A1429` | `#0A1429` | The page of one person, event or place, under its picture |
| Badge | `#C4241B` | `#C4241B` | Unread count |
| Field | `#FAFAFC` | `#161618` | Text field fill |
| Text | `#0E121B` logo ink | `#F5F5F7` | Main text |
| Secondary text | `#6E6E73` | `#A1A1A6` | Helper text, metadata |
| Border | `#86868B` | `#6E6E73` | Field outlines |
| Divider | `#D2D2D7` | `#3A3A3C` | Lines between items |
| Error | `#D70015`* | `#FF6961`* | Errors |
| Success | `#1F7A35`* | `#30D158`* | Success (`AppStatusColors`) |

\* Provisional: not from the logo or the brief. Replace when the design sets them.

## 5. Spacing

A 4-point grid, mostly steps of 8: **4, 8, 12, 16, 20, 24, 32, 48** (`AppSpacing`).

- Screen side margin: **20**, and **24** on full pages in midnight.
- Smallest tap target: **48** (iPhone needs 44, Android 48; 48 suits both).

## 6. Corners

| Size | Radius | Use |
| --- | --- | --- |
| Small | 8 | Tags, small chips |
| Medium | 12 | Text fields, compact controls |
| Large | 18 | Cards, panels |
| Card | 22 | Cards that scroll sideways, pictures in them |
| Extra large | 28 | Sheets, featured containers, the note field on a midnight page |
| Bar of We Can Now | 42 | Only the navy bar at the lower edge, whose ends follow the face in it |
| Pill | fully round | Buttons |

## 7. Components

Use the design system's widgets, not raw Material ones, so the Apple-style behaviour comes with them.

- **`WeCanButton`**, eleven kinds, all pill-shaped and 52 tall:
  - `primary`: navy fill, white Button text. One per screen, for the main action.
  - `dark`: ink fill (near-black), white text; light fill in dark mode. A main action where the design calls for black, such as Continue on Get Started.
  - `secondary`: border outline, text colour. An alternative action.
  - `tonal`: grey fill, text colour. A quiet action, such as Sign out.
  - `provider`: white fill, 1px `#747775` border, `#1F1F1F` text, the same in dark mode. Only for Continue with Apple and Continue with Google, whose brand rules set these colours.
  - `onFeature`: white fill, navy text, the same in dark mode. The main action on the navy panel or a photo.
  - `onFeatureQuiet`: see-through white fill, white text. What is already done, on the same panels.
  - `text`: navy text, no fill. Links such as "Forgot password?".
  - `onFeatureText`: white text, no fill. A lesser step on the navy panel, such as Leave.
  - `danger`: error-colour fill. Only in the question before something is taken away for good.
  - `dangerText`: error-colour text, no fill. Leads to that question.
  - Disabled: grey fill and grey text, same shape.
- **`PillButton`:** a small button as wide as its word, at least 48 tall, 600 Subheadline, for rows, cards and bars. `primary` is navy, `quiet` the card colour, `onFeature` white and `onFeatureQuiet` see-through white on navy. At 50% opacity while it cannot be pressed.
- **`PageBar`:** the top of a page whose content is large already: back, a small centred title, and at most one `PillButton`. No line and no fill.
- **`WeCanTextField`**: Footnote-size label (500) above the field, never inside it, indented 16 so it lines up with the typed text and helper text. 12 corners, field fill, 1px border; 2px navy when focused; red border with red Footnote error text below on error; helper text below in secondary colour.
- **`SearchField`:** one line in the card colour, pill-shaped and at least 48 tall, with a quiet search icon of 20 in front, left out with large text, and the word "Clear" once there is text. No label above it.
- **`NotificationRow`** (in the discovery feature)**:** a round face of 56, or a navy circle with a white W where nobody is named; a Callout sentence with one 600 name in it; the time in a secondary Subheadline; and a primary dot of 10 while unread.
- **Brand** (`lib/design_system/brand`): `WeCanLogo` paints the mark and its launch animation in code; `WeCanWordmark` draws the "we can" lettering whose faces follow a finger and wink when tapped; `DancingWordmark` is the small lettering at the top of the home page, whose letters hop with the keyframes of the designer's Blender file "WeCan - Header Loop", twice on arrival and once for a tap or fresh data; `BrandIntro` plays the launch animation and lands the logo in a slot on the next screen. `WeCanLogo` and `BrandIntro` are drawn for light backgrounds, so the launch flow always uses the light theme on pale grey `#F5F5F7`, the same colour as the phone's splash screen on iOS and Android.
- **`PhotoPanel`:** a 28-corner panel with white words at its lower edge, over a photo or a drawing with a plain dark shade as tall as the words, so every line keeps 4.5 to 1 on a white photo, or over navy without one. It grows with its words.
- **`showAppSheet`, `SheetBody`, `SheetRow`:** the app's bottom sheet: a title, a sentence, and choices. `showConfirmSheet` asks before a step that others notice or that is hard to undo; what cannot be undone has a red button. Its last button stands 8 above the space the phone needs, and at least 16 above the edge.
- **`PhotoOr`:** builds a card with its picture, and again without one when the picture is missing or does not load.
- **`AppIcon`:** Phosphor icons. Outlines for controls, filled ones for the chosen tab and in place of a picture.
- **`ChoiceChips`, `WordChip`:** a sideways row of words for choosing one, and a single such word for choices that wrap or go together: 40 high (48 with `isTall`, where many can be chosen) on the page inside a 48 tap area, 48 on navy. The chosen one is black on white, or white on black in the dark.
- **`PhotoEntry`, `PictureEntry`, `TitleEntry`** (in the discovery feature)**:** the items of a whole list, told apart by white space of 24, never by lines, arrows or icon boxes. A photo across the page with 28 corners and a Title 1; a picture of 88 by 104 with 18 corners beside a Title 2; or the words alone, with the name in the same Title 2. The line above the name is a 600 Subheadline, in the primary colour on the page.
- **Titles of a whole list** end with the area, "Places in Bharatpur", the second line in the secondary colour. They grow to 1.2 times at most and names in a list to 1.4, so long words stay whole.
- **`TitleTabs`:** a page title that switches between lists: their names side by side on one line of writing, the chosen one in the Large title and the text colour, the others at the size of a Title 2 in the secondary colour. A tap lets one grow while the other shrinks, in the slow speed, and the rows of the new list fade in. A single name is a plain title. It grows to 1.2 times at most.
- **Plans** (in the discovery feature)**:** what waits for an answer leads in the "words first" row, with a face of 88 and no ring. The next plan has its day and time in the Day size, on navy with the host's face or under the cover. Others are a `PictureEntry` whose 600 line under the name says how the person stands with it; the picture of a cancelled plan is at 45% opacity, and an event without a cover shows its day on navy.
- **The page of a plan, `PlanLook`** (in the discovery feature)**:** the day and the time in the Day size, the day quieter. An activity is all navy, with the host's face of 104 at the top right and the words at the lower edge. An event is its cover over 39% of the height, and a sheet in the page's own colour with 28 corners below; without a cover the top is navy with the name of the category. How the person stands with it is a small pill in the page, never on the photo. Facts are pairs of a quiet word and a 600 one, without icons or lines; with large text one stands above the other. The buttons stay at the lower edge.
- **`SheetPage`:** a page whose upper part is a photo or navy, with a sheet in the page's own colour and 28 corners over it. The sheet scrolls up over the top and the buttons stay, except in very large text on a small phone, where they scroll too. The event page and the profile use it.
- **`FeatureWords`:** two lines in the Day size on navy, the first one quieter, with a sentence below. For one message at a time: "Show your face", "That is everything".
- **`AskPage`:** one question on a plain page: the way out, the question in the Large title, what can be answered, and one button above the keyboard. `AskHint` is the line of help, quiet, strong, green or red. Only a text says good or bad, never a coloured box.
- **`HeadlineField`:** something to write, as large as others will read it and without a box: a text in Title 1, a name in the Dial size that gets smaller to fit.
- **The own profile** (in the discovery feature)**:** the photo over half the height, thin bars instead of dots for more than one, and the name in the Day size, navy, on the sheet. Before there is a photo the top is navy and says what is left. Nothing stands on the photo but the round buttons and the bars.
- **People of a plan, `PeopleLayout`** (in the discovery feature)**:** the seats left in the Day size on navy, the overlapping faces of 46, and a sheet with 28 corners that holds the chips and the rows. A request has a face of 88 with Accept and Decline below the name; others a face of 60 with one quiet pill at the end.
- **Making a plan** (in the discovery feature)**:** which kind is two halves of the page, white and navy, with the name in a Display. The questions stand on midnight like "I'm free": the title is written in a Display and the words in a Title 3, without boxes; times are in the dial size and open the wheels in a sheet. The preview is the page of the plan itself, with a pill that says it is a preview.
- **`DayRow`, `NumberStepper`:** on midnight. Days are tiles of 64 by 84 with 18 corners, the chosen one white. The stepper has a number in the dial size, which can be typed, between two round buttons of 60.
- **`showTimeSheet`:** the wheels known from iPhone in a sheet, in steps of 5 minutes, the same on Android.
- **`CardRail`, `SectionHeader`:** a sideways row whose cards share one height and stop at the screen's edge, and the title above it.
- **`AppTabBar`:** solid, a hairline on top, filled icon and primary colour for the chosen tab. No blur. It ends where `LowerEdge` says.
- **`LowerEdge`:** around the whole app. iPhone reserves 34 below, of which its home indicator fills 13, so the app keeps 19 free there. Buttons, sheets and the tab bar sit as low as in other apps. Android keeps all of its space.
- **`TopFade`, `FadeEdge`:** let a page scroll behind the clock and battery and fade out there, instead of ending at a bar.
- **`TimeRing`:** time left, clockwise from the top; a full ring is two hours. The line is 8 wide around a face and 20 wide around words. Only for We Can Now.
- **We Can Now, "words first"** (in the discovery feature)**:** a person's own sentence is the headline of their row, 700 Title 1 and never larger than 1.4 times; the name leads the line below; the face stands at the right in a ring of 104 with the time under it. With large text the face goes above the words. On the person's page the sentence is a Display over the photo, and the time left is a number in a ring of 76 beside the name, never a label on the photo. The person's own time is a navy bar that floats over the lower edge.
- **`TimeDial`:** the wide ring with a dot at its end, to turn with one finger. The ring stays under the finger, the words change at the nearest length with the `selection` haptic, and letting go brings the ring to that length. It is a slider for screen readers.
- **People** (in the discovery feature)**:** what both like is the headline of a row, 700 Title 1, with the name and the city below and a face of 112 at the right. A card is navy with the shared words in the Day size and the photo between them and the name; only the card moves, the buttons stay. The next card stands behind it at 28% opacity. New connections are portraits of 156 by 190, others a face of 72. A person's page is the frame of the own profile. A photo opened alone stands whole on black in both modes.
- **Chat** (in the discovery feature)**:** bubbles in Callout with 22 corners, at most 78% of the width: the person's own at the end in navy with white text, everybody else's at the start in the card colour. Times, the tip and the days are centred Footnotes; a time appears after a pause of an hour. The field is 48 tall in the card colour with 28 corners, and the word "Send" appears beside it once there is text. The line about the closing time stands above the field; on a low screen or with large text it scrolls with the messages. Messages of one person stand 4 apart, others 16. In a group the name stands above the first and a face of 40 beside the last. A deleted message is an outline. Typing is three dots that rise 3 points one after the other, and stand still with reduced motion. On the Chats tab, what is new leads as portraits (`PortraitTile`), and a group is a navy tile with its first letter.
- **Choices on a midnight page:** pills 48 tall in see-through white with white text; the chosen one is white with navy text. The note field has the same fill, no label (its hint says what it is for), 28 corners, and a 2px white border when focused.
- **`Skeleton`, `MessageView`, `PageMessage`:** the outline of a page while it loads, and the reason when it has nothing to show. `PageMessage` says it in a Display at the left, without an icon, for pages whose words are the picture.
- **Card:** card colour, 18 corners, no shadow.
- **Shadows:** avoid. Use surface colour to separate things.

## 8. Motion and behaviour

Same on iPhone and Android. The aim is the quiet, physical feel of Apple's own apps: things respond instantly, move a few points, and settle. Motion explains what happened; it never performs.

### What we use

- **Pressing (`PressFeedback`, built into `WeCanButton`):** no Android ripple. Pressing shrinks the control to 97% and dims it to 70% in 120 ms. Releasing springs it back (response 0.35 s, damping 0.75, the feel of UIKit's default spring), with an overshoot under 1% that you feel more than see.
- **Screen entrance (`StaggeredEntrance`):** when a screen first appears, its content fades in while rising 12 points, each item 40 ms after the one before, 420 ms each. Only the first 6 items are staggered, so nobody waits. It plays once and never on rebuild.
- **Screens:** slide in from the right; swipe from the left edge to go back.
- **Scrolling:** bounces at the edges, with no Android glow or stretch.
- **Speeds (`AppMotion`):** fast **120 ms** (press, small changes), normal **250 ms** (most transitions), slow **400 ms** (sheets, big changes). Curve: ease-out (starts fast, settles gently). Release and anything that is "let go" uses the spring.

### Haptics (`AppHaptics`)

| Moment | Haptic |
| --- | --- |
| Main button pressed | `tap` (light) |
| Switch, picker, segmented control changed | `selection` |
| Something completed, e.g. registration done | `success` |
| Needs attention before continuing | `warning` |
| Failed, e.g. wrong verification code | `error` |

Nothing else vibrates. Secondary and text buttons, scrolling and typing are silent.

### Performance

Every animation must hold a smooth frame rate on a low-end Android phone. Animate only opacity, scale and position, using transitions that repaint without rebuilding; avoid animating blur, shadows, clips or size. Rules and reasons are in [the coding standard](../CODING_STANDARD.md#4-performance).

### Reduce motion

When the phone's "reduce motion" setting is on (`AppMotion.reduced`), nothing scales, slides or bounces: changes only fade, and presses only dim. Every new animation must follow this.

### Avoid

These make an app feel cheap or generated:

- Gradients, glows, neon, glassy blobs, or shadows used for decoration.
- Big or bouncy movement: anything travelling more than about 16 points, overshooting visibly, or wobbling.
- Animating everything at once, or the same element twice. One motion per change.
- Slow animations: nothing the user waits on takes longer than 400 ms.
- Animations that replay on every rebuild or scroll, or loop forever (the logo intro is the one deliberate exception).
- Haptics on every tap.
- Emoji, sparkles, or confetti as decoration.

## 9. Changing the design

1. Change the table here.
2. Change the matching file: `lib/design_system/tokens/` (values), `lib/design_system/theme/` (themes and behaviour) or `lib/design_system/widgets/` (components).
3. Run `bash tool/check.sh`; the contrast test fails if a colour becomes hard to read.
4. Check the Styles screen on a phone, in light and dark mode, and at a large text size.
