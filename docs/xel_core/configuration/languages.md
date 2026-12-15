# Languages

English and French are ready. One setting changes the whole server, the other resources included:
`locale = "fr"` in `resources/xel_core/config/config.luau`.

A resource can speak another language than the rest: set `locale` in its own `config.luau`, which is `nil`
otherwise.

Items, jobs, grades, gangs and looks are translated too, from the `names` list of the language file. It goes by
the English text: something you rename in `config/` keeps the name you gave it. The help of the core's commands
and most answers of staff commands are in English only.

## Adding a language to the core

1. Copy `xel_core/locales/fr.luau` to `es.luau`, for example. (`en.luau` leaves out the texts of the
   interface; the French file has them.)
2. In it, change `Locales.fr` to `Locales.es`, and translate. Keep the words in `{braces}` as they are.
3. In `xel_core/resource.toml`, add `"locales/es.luau",` under `"locales/fr.luau",`.
4. Set `locale = "es"` in `config.luau` and restart.

A text you leave out is shown in English. `ui.locale_code` (`"es-ES"`) decides how numbers and dates are
written. `ui.dob_order` is the order in which a date of birth is asked: `"dmy"`, `"mdy"` or `"ymd"`.

## Adding one to another resource

Copy the `en = { ... }` block inside `Config.text`, name it `es` and translate it. It is used as soon as the
server's language is `es`. A text you leave out is shown in English.
