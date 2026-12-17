# xel_jail

Sentences for XEL servers. The police send someone in handcuffs to jail with `/jail [player] <minutes> <reason>`; only the time
they play counts. `/unjail` lets them out, `/jailtime` says what is left. Needs `xel_core`, and `xel_jobs` for the handcuffs.

```text
/place add jail main
/place add jail_exit main
```

Settings and every text are in `config.luau`. `restart xel_jail` after a change.
[Documentation](../../docs/addons/xel_jail.md)
