# Translations: what still needs a native reader

BROWNOUT is written in English first. Nobody who speaks Filipino or Hiligaynon as a first language has checked these files yet.
Corrections are welcome as an issue or a pull request. No programming is needed.

| Language | Night watch, menus, settings | Earlier editions | State |
|---|---|---|---|
| English | `en.json` | in the code, paired in `earlier.json` | source text |
| Filipino (Tagalog) | `fil.json`, complete | `earlier.json`, complete | **needs native review** |
| Hiligaynon | `hil.json`, complete | not translated, shown in Filipino | **needs native review, most of all** |

## How to help

1. Open the file for your language. Each line is `"KEY": "what the player reads"`. Change only the right-hand side.
2. Keep words in braces such as `{n}`, and marks such as `%d` and `%s`, exactly as they are and in the same order. They become numbers and names.
3. Lines must stay short. Buttons and hints have about the room the English line takes, plus a third.
4. Run `python lang/table.py check` and `python lang/earlier.py check`. Both say so if a line is missing or a mark was lost.

## Please look hardest at

- Combat words: guard, parry, dodge, stagger, stamina. Plain words that players already use are better than dictionary ones.
- Warnings that are read in half a second, such as `RAID_*` and `LESSON_*`.
- The old neighbours in `data/people.gd`: does each still sound like one person?
- Hiligaynon verb forms, and any word that is really Tagalog.
- Names of creatures. They follow common spelling, which differs between regions.
