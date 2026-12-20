# blueprint

bottrall's project conventions in one place: how code is styled and checked, how a repo is laid out, how everything is run, and how a project is set up.

| Part                                                                | What it is                                                                                    | How a repo gets it                       |
| ------------------------------------------------------------------- | --------------------------------------------------------------------------------------------- | ---------------------------------------- |
| [`packages/rubocop-bottrall/`](packages/rubocop-bottrall/README.md) | `rubocop-bottrall`: the shared RuboCop style and the `Bottrall/` cops                         | A gem, kept current by Renovate          |
| [`packages/oxlint-config/`](packages/oxlint-config/README.md)       | `@bottrall/oxlint-config`: shared oxlint configs, the `bottrall/` rules and a `tsconfig` base | An npm package, kept current by Renovate |
| [`references/`](references/)                                        | Reference files for each kind of project: AGENTS.md, `bin/` scripts, CI, tool configs, docs   | A starting point, adapted to the project |

[`SETUP.md`](SETUP.md) explains how to set up a project and check an existing one: technologies, reference files, GitHub settings, deps and releases. Point Claude at this repo and ask.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). Changes to a rule or a reference file follow [Changing blueprint](AGENTS.md#changing-blueprint).

## License

[MIT](LICENSE)
