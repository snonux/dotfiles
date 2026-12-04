---
name: go-best-practices
description: "Enforce Go best practices for project structure, style, and conventions in the current codebase. Use when writing, reviewing, or refactoring Go code, or auditing a Go project for convention compliance. Triggers on: go best practices, go style, go conventions, go project layout, review go code."
disable-model-invocation: true
---

# Go Best Practices

Apply the user's Go conventions when writing code. During an audit, distinguish
those conventions from correctness defects and evidence-supported design problems.

## When to Use

- Use this skill when working on a Go project to ensure the code follows the established best practices.
- Use this skill to review or refactor existing Go code for compliance.

## Instructions

When writing or modifying Go code in the current project, follow all of the conventions below.

### Audit Classification

Read [the shared finding rules](../auditing-code-quality/references/report.md#shared-finding-rules)
when reviewing or auditing. Treat the layout, file ordering, Mage choice,
60% coverage target, and roughly 50-line function guideline below as local
conventions, not correctness guarantees or automatic severity thresholds.
Check the project's requirements and enforced checks; a convention difference
alone does not justify a HIGH or MEDIUM task. Show its practical impact.

Investigate safety-related diagnostics for actual failure modes. Route confirmed
defects through **find-code-bugs**; keep preferences and design issues under
the shared classification rules. Reuse checks already run for the same scope
and revision rather than repeating them for each review lens.

### Semantics and receivers

* Prefer value semantics over pointer semantics if feasible
* Have either pointer or value receivers, not both, for methods on a type

### File layout and order

* Constants, global variables, and type definitions always at the top of the file, before functions and methods
* Public functions and methods before private ones in the file
* Constructors must be the first functions in a file (before all methods), immediately after type definitions—even if non-public

### Project structure

* Binary is in `./cmd/NAME/main.go`
* Main file should be fairly small: argument/flags parsing and calling functions from the internal package only
* Internal code is in `./internal`
* Version of the app is a constant in `./internal/version.go`; a `-version` flag in main.go prints it out

### Module path (own projects)

* The module path of the user's own projects is the vanity path
  `git.buetow.org/NAME` (sub-directory modules: `git.buetow.org/NAME/SUBDIR`),
  never `github.com/snonux/NAME` or `codeberg.org/snonux/NAME`. Imports,
  Magefile `-ldflags -X` paths and `go install …@latest` lines in docs use it too.
* Exception: dtail keeps `github.com/mimecast/dtail`.
* git.buetow.org answers `?go-get=1` with a `go-import` page pointing at
  `https://github.com/snonux/NAME`. Only names listed in `goModules` in
  `~/git/conf/gonf/frontends/govanity.go` resolve. For a **new project**, run
  `go mod init git.buetow.org/NAME`, add NAME to `goModules`, and deploy
  (`./gonf.sh cluster frontends frontends_httpd` in `~/git/conf`) before the
  first push or tag that others or `go install` will fetch.
* **Moving an existing project**: list it in `goModules` and deploy, run
  `go mod edit -module git.buetow.org/NAME`, and rewrite the old path in every
  file except real URLs (`https://github.com/snonux/NAME`, `git@github.com:…`),
  which still name where the repository lives. Then gofmt, `go mod tidy`,
  build, test, minor version bump, tag and push. Update consumers (other
  modules' go.mod files, `update::tools` in `~/git/dotfiles/fish/conf.d/update.fish`),
  because `go install github.com/snonux/NAME/...@latest` fails once the
  new tag is the latest.

### Dependencies and I/O

* Avoid package-level variables unless absolutely necessary; prefer dependency injection
* Use `context.Context` as the first parameter for functions that may block, perform I/O, or be canceled
* Use `defer` to close resources (files, connections) as soon as they are opened

### Errors and interfaces

* Use error wrapping (`fmt.Errorf` with `%w`) to provide context for errors
* Never silently ignore returned errors—check them, or discard them explicitly with `_ =`. Run `errcheck ./...` to catch silently ignored errors (install and usage: `references/errcheck.md`)
* Prefer explicit interface satisfaction for public types: `var _ MyInterface = (*MyType)(nil)`
* Keep interfaces small and focused; accept interfaces, return concrete types

### Formatting and documentation

* Use `gofmt` and `goimports` to enforce formatting and import order
* Document all exported identifiers with comments starting with the identifier's name
* Avoid stutter in package and type names (e.g. `foo.FooType` → `foo.Type`)

### Naming and constants

* Short variable names for short-lived variables, longer names for longer-lived ones
* Use `iota` for related constant values

### Testing and robustness

* Use table-driven tests for unit testing
* Aim for unit test coverage of 60%
* Avoid `panic` except for truly unrecoverable errors (e.g. programmer errors)
* Avoid large functions; split into smaller, focused helpers (max ~50 lines per function)
* Avoid code duplication where reasonable

### AI-assisted tools and guardrails

When writing or modifying Go code (especially with an AI agent), run static-analysis guardrails as part of verification, not just `go build`/`go test`.

* **errcheck:** Run `errcheck ./...` to detect silently ignored errors. When fixing a diagnostic, check the error (wrap with `%w` where useful) or intentionally discard it with `_ =` when safe. During audits, establish the failure mode before calling it a bug; otherwise assess it as a convention finding under the shared rules. Do not silence it by deleting the check. See `references/errcheck.md` for installation, flags, exclusions, and automation.
* Be honest about what actually ran: if errcheck (or any tool) is not installed or could not run, say so rather than implying the code was checked.

### Verification honesty (Go specifics)

The general discipline — preflight the toolchain, run the smallest verifying
subset that works, annotate blockers with `ask annotate`, never claim full
verification that did not run, and the long-running-suite subset rule — lives in
the [`agent-task-management` skill](../agent-task-management/references/verification-honesty.md).
Follow it for any Go verification. The Go-specific concrete actions:

* **Preflight:** `go build ./...`; confirm CGO headers are present (e.g.
  `bpf/bpf.h` for eBPF code) and external tools are on `PATH` (e.g.
  `flutter`/`dart` for a companion app).
* **Smallest verifying subset when part of the toolchain is missing:**
  `go vet ./...`, `gofmt -l .`, `go build` on the packages that do not need the
  missing headers, and the unit tests that do not require the missing tool.
  Use build tags or explicit package paths to skip the unbuildable parts.
* **Slow suite within timeout:** `go test ./internal/foo/... -run <Pattern>
  -short`. Prefer `-short` (have slow tests honor `testing.Short()`), build
  tags, or `-run` to exclude expensive integration/E2E tests. Example: `mage
  integrationTest` runs > 30m; scope to the changed package and skip that
  target.

### Build system

Use Mage (Magefile.go) for build, install and test targets (and deinstall/uninstall when needed).

#### Magefile.go structure

* **Build tag and package:** `//go:build mage` at top; `package main`. Brief comment describing the project and that targets follow the same style as other projects (e.g. hexai) if applicable.
* **Imports:** `github.com/magefile/mage/mg`, `github.com/magefile/mage/sh`; plus stdlib as needed (`fmt`, `os`, `path/filepath`).
* **Constants:** Define `binaryName` (or equivalent) for the built binary.
* **Default target:** `Default()` calls `mg.Deps(Build)` so `mage` with no args builds.
* **Build:** `Build()` runs `go build -o <binaryName> ./cmd/<name>` via `sh.RunV`.
* **Test:** `Test()` runs `go test ./...` via `sh.RunV`.
* **Install:** `Install()` depends on `Build` via `mg.Deps(Build)`; resolves GOPATH (default `~/go` when unset); ensures `GOPATH/bin` exists with `os.MkdirAll`; copies the binary there with `cp -v`. Use `fmt.Errorf` with `%w` for errors (e.g. resolving home).
* **Other targets:** Add Uninstall/Deinstall or custom targets as needed; keep the same style (mg.Deps for ordering, sh.RunV for external commands).
