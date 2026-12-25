# Contributing

Thank you for helping. Sleep Steward is a small project: please open an issue or an idea before a large
change, so that we can agree on it first.

- **Bugs**: [Issues](https://github.com/ChanOJ/SleepSteward/issues). The app fills one for you:
  Diagnostics tab > **Report on GitHub…**.
- **Ideas**: [Discussions > Ideas](https://github.com/ChanOJ/SleepSteward/discussions/categories/ideas).
- **Security issues**: never in public, see [SECURITY.md](SECURITY.md).

## Pull requests

1. Build and test: [Build from source](docs/building.md).
2. Read [docs/architecture.md](docs/architecture.md) for the part you change.
3. Every UI string change carries its translations in all six languages (`scripts/localization.py`
   reports missing ones; terms in [docs/localization.md](docs/localization.md)).
4. Write in English, with neutral, inclusive wording.

The pull request template lists what a change must carry with it (docs, test plans, the files CI
compares); [AGENTS.md](AGENTS.md) has the details.

The check **Build, test, package** must pass; [docs/testing.md](docs/testing.md) says what runs
when. By contributing, you agree that your work is published under the [MIT license](LICENSE).
