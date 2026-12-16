# FloatKeys

A Gboard-style floating on-screen keyboard for touch-screen laptops,
built with Qt 6 Quick/QML and KDE Kirigami.

It is **not** a picture of a laptop keyboard. It is a small floating
window that:

- starts in the **bottom-right corner** of your screen, always on top
  (note: KWin/Wayland may ignore the initial position and centre new
  windows. Just drag it to the corner once and it stays wherever you
  put it)
- is **resizable to any size**: drag the right/bottom edges or the
  corner grip, and the keys reflow and re-size with the window
- can be **dragged anywhere** by its header
- **collapses to a slim pill** in the corner when you don't need it
  (chevron button in the header)
- has the Gboard layout: a big multi-line output area, `?123` symbol
  page, and an emoji page modelled on Gboard's: white "Search emoji"
  pill, category tabs (Recents, Smileys, People, Animals, Food,
  Activities, Travel) with a blue underline on the selected tab, a
  section heading, and bare colour emojis on the dark panel
- smart suggestions like modern keyboards: next-word predictions
  after a space (e.g. "thank" → "you"), completions ranked by words
  you have already used in the text, and an emoji suggestion for
  words like "happy" → 😊
- long-press variants (e.g. hold `a` → `àáâãäå`), hold-to-repeat
  backspace, ⇧/⇪ shift behaviour, and long-press the space bar to
  switch language

## Screenshots

![FloatKeys dark keyboard with starter suggestions](screenshots/keyboard-dark.png)

![Typed text with next-word and emoji suggestions](screenshots/typed-suggestions.png)

![Symbols page](screenshots/symbols.png)

![Built-in emoji picker with search and category tabs](screenshots/emoji-picker.png)

## Build & run

```sh
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build -j
./build/floatkeys
qmllint qml/Main.qml qml/Key.qml qml/HeaderButton.qml
```

Launch options: `--emoji` starts on the emoji page, `--symbols`
starts on the symbols page, `--width=900 --height=500` sets the
starting size, and `--demo-text=...` loads sample text into the
output area.

Dependencies: Qt 6 (Core/Gui/Qml/Quick), KF6 Kirigami, KF6 I18n,
KF6 CoreAddons, Extra CMake Modules. The emoji panel uses Plasma's
built-in emoji engine at runtime (QML module `org.kde.plasma.emoji`
from plasma-workspace, the same model behind Plasma's own emoji
picker, with ~1900 emojis plus category and search filters).

## How typing works (honest limitations)

FloatKeys types into its own preview field. Press **Copy** in the
header to put the text on the clipboard and paste it anywhere.

Making a keyboard that injects keystrokes into *other* apps needs the
Wayland `zwp_virtual_keyboard` protocol (this is what KDE's built-in
virtual keyboard / Maliit use). That is the planned next step, along
with:

- a proper Wayland input-method (virtual keyboard) backend
- learning/used-word suggestions instead of a static dictionary
- swipe typing, voice input button, themes
