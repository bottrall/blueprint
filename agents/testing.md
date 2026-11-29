## Testing

- Every module of behaviour gets a test file, even if it's only a smoke test. A unit needs no test file if it has no behaviour (pure constants, data definitions, types), is a script that doesn't ship, or is a wrapper over stdlib. `Bottrall/RequireTestFile` and `bottrall/require-colocated-test` check that a file defining behaviour has one.
- Only test what can change. Static code — generated files, constants, trivial accessors — gets at most a smoke test. Generated code is pinned at its generator: test the generator, not each generated output.
- A test file tests only the concerns of the unit it's mapped to. If testing X requires driving Y's entry point, either the behaviour belongs in X's own file with collaborators injected, or Y's file is covering for a missing X test. A behaviour belongs to the unit whose contract it is, even when observing it means calling through an object that unit returns. A composer's tests assert the composer's outcomes only — never a collaborator's branches, which are pinned in the collaborator's own file.
- Order tests the way the code is ordered: `describe` blocks follow the order of the methods in the source. `Bottrall/TestOrder` and `bottrall/test-order` check this. Inside one, refusals and early returns come first, in the order the code checks them, then the main path, then whole-result tests. In Ruby, `bin/ci` prints the order a `describe`'s tests should follow, by how far into its method each one runs, when they differ. Put a new test where its branch sits, not at the end.
- Test all branches in reason: every early return, conditional, and error path gets a test — unless the branch is dead or a programmer-error tripwire.
- Branch coverage is gated at 100%; a tripwire branch takes `# simplecov:disable branch -- <reason>`.
- A test must fail when you delete the branch it covers: build the input so every earlier guard passes, and give each operand of `a && b` a test where it alone decides.
- When you move behaviour into a new unit, move its tests in the same commit; the old caller keeps one test showing it's wired up.
- One assertion per test: each `it` makes exactly one `assert_*` or `expect`. A test that wants two is two tests.
- In Ruby, to check an error's message, use `assert_raises_with_message`; capturing the error and asserting on it is two assertions.
- Never mock code you own. Don't patch a module, method or import to change what it does (`vi.mock`, `vi.spyOn`, `Minitest::Mock`, `stub`); pass the unit a fake through the parameters it already takes its collaborators by.
