# Languages

English and French are ready. The core and each resource have their own `locale` setting, so a French server
changes it in six files:

- `resources/xel_core/config/config.luau`
- `config.luau` in `resources/xel_banking`, `xel_garage`, `xel_shops`, `xel_society` and `xel_jobs`

The names of jobs, grades, gangs, items and looks are not part of the languages. They are the `label` lines of
the files in `xel_core/config/`, in English: translate them there. The help of the core's commands and most
answers of staff commands are in English only.

## Adding a language to the core

1. Copy `xel_core/locales/fr.luau` to `es.luau`, for example. (`en.luau` leaves out the texts of the
   interface; the French file has them.)
2. In it, change `Locales.fr` to `Locales.es`, and translate. Keep the words in `{braces}` as they are.
3. In `xel_core/resource.toml`, add `"locales/es.luau",` under `"locales/fr.luau",`.
4. Set `locale = "es"` in `config.luau` and restart.

A text you leave out is shown in English. `ui.locale_code` (`"es-ES"`) decides how numbers and dates are
written. `ui.dob_order` is the order in which a date of birth is asked: `"dmy"`, `"mdy"` or `"ymd"`.

## Adding one to another resource

Copy the `en = { ... }` block inside `Config.text`, name it `es`, translate it, and set `locale = "es"`. A text
you leave out is shown in English.
