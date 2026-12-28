# X# compiler options and directives

X# compilation behavior is controlled by `.xsproj` MSBuild properties, CLI switches passed to `xsc`, `#pragma` directives in source files, `<Dialect>`, and included header files. Always check the effective value in the active build configuration (including `Directory.Build.props` and conditional property groups) before diagnosing a syntax or behavior mismatch.

## Modern and core language options

Boolean MSBuild properties accept `true`/`false` in `.xsproj` or via `-p:Prop=true` on `dotnet build`.

In the X# 3.1.1 build task, an unset `AllowDot`, `NamedArgs`, `AZ` or `ModernSyntax` produces the corresponding minus switch. Selecting Core alone leaves all four off. The [modern project profile](modern-dotnet-patterns.md) explicitly enables them. Check imports, templates and the generated `.rsp` before assuming a value.

| MSBuild property | `xsc` switch | Effect |
|---|---|---|
| `Dialect` | `/dialect:<name>` | Selects language dialect: `Core`, `XBaseNet`, `VO`, `FoxPro`, `XPP`, `Harbour`, or `Vulcan`. |
| `AZ` | `/az+`, `/az-` | Zero-based (`true`) vs one-based (`false`) array subscripting. Recommended `true` for modern Core projects. |
| `AllowDot` | `/allowdot+`, `/allowdot-` | Enables `.` for instance members alongside `:`. Also changes how an unpaired colon in interpolation is parsed. |
| `NamedArgs` | `/namedarguments+`, `/namedarguments-` | Enables named arguments. With it off, `F(x := 1)` can [assign to a local](expressions-and-calls.md#parameters-arguments-and-local-functions) and pass the result positionally. |
| `ModernSyntax` | `/modernsyntax+`, `/modernsyntax-` | Disables 4 legacy forms: `&&` line comments, `*` whole-line comments, `[...]` bracketed strings, and parenthesized comma expression lists `(a(), b(), c())`. Recommended `true` for new projects. |
| `EnforceOverride` | `/enforceoverride+`, `/enforceoverride-` | Requires `VIRTUAL` on overridable base members and `OVERRIDE` on derived overrides. Recommended `true` for new projects. |
| `EnforceSelf` | `/enforceself+`, `/enforceself-` | Requires `SELF:` (or `SUPER:`) prefix when accessing instance members inside a class. |
| `CS` | `/cs+`, `/cs-` | Enables case-sensitive symbol/type matching (default `false` — case-insensitive). |
| `Nullable` | `/nullable:<mode>` | Enables C#-style nullable reference type analysis (`enable`, `disable`, `warnings`, `annotations`). |
| `AllowOldStyleAssignments` | `/allowoldstyleassignments+`, `-` | Allows single `=` for assignment (otherwise `:=` is required). Keep `false` in modern code. |
| `OVF` / `CheckForOverflowUnderflow` | `/ovf+`, `/checked+` | Throws `OverflowException` on integer arithmetic overflow (equivalent to `BEGIN CHECKED`). |
| `Unsafe` | `/unsafe+`, `/unsafe-` | Enables unsafe code. The X# targets pass `$(Unsafe)` to the task parameter `AllowUnsafeBlocks`. Set `<Unsafe>true</Unsafe>` in the project. |
| `InitLocals` | `/initlocals+`, `/initlocals-` | Automatically zero-/default-initializes uninitialized local variables. |
| `NS` + `RootNamespace` | `/ns:<Namespace>` | Prefixes types that have no explicit namespace with `RootNamespace`. |
| `INS` | `/ins+`, `/ins-` | Implicit namespace lookup for referenced assemblies carrying `[ImplicitNamespace]` (e.g., VOSDK). |

## Diagnostics, documentation, and build inspection options

| MSBuild property | `xsc` switch | Effect |
|---|---|---|
| `PPO` | `/ppo+` | Emits `.ppo` preprocessor-expanded output files—essential for debugging `#define`/`#command`/`#translate` expansions. |
| `NoWarn` / `DisabledWarnings` | `/nowarn:<list>` | Suppresses comma/semicolon-separated warning codes (e.g., `XS0168;XS9043`). |
| `TreatWarningsAsErrors` | `/warnaserror+` | Treats all warnings as errors (CLI alias `/wx`). |
| `WarningsAsErrors` / `WarningsNotAsErrors` | `/warnaserror+:<list>`, `/warnaserror-:<list>` | Promotes or exempts specific warning codes. |
| `WarningLevel` | `/warn:<0..4>` | Sets compiler warning level (default `4`). |
| `DocumentationFile` | `/doc:<file>` | Generates XML documentation from `///` comments. |
| `CommandLineOption` | *(verbatim)* | Passes additional raw `xsc` switches such as `/ast`, `/parseonly`, `/lexonly`, `/showincludes`, or `/showdefs`. |
| `UseSharedCompilation` | `/shared` | Controls the background `XSCompiler` server process (default `true`). Set `-p:UseSharedCompilation=false` if isolating stale compiler-server state. |

**Inspecting effective compiler switches**: Every X# 3 build writes the exact response file passed to `xsc` into the intermediate output folder as `<OutputFileName>.rsp` (and copies the most recent build's response file to `%TEMP%\LastXSharpResponseFile.Rsp`). Read that `.rsp` file when uncertain which switches MSBuild actually passed.

## Dialect compatibility options

Use these only when maintaining or porting legacy codebases; do not enable them in greenfield modern Core projects.

| Option | Switch | Summary |
|---|---|---|
| `LB` | `/lb` | Enables late binding on `OBJECT` and `USUAL` expressions. |
| `MemVar` / `Undeclared` | `/memvar`, `/undeclared` | Enables dynamic memory variables (`MEMVAR`/`PUBLIC`/`PRIVATE`/`PARAMETERS`) and resolving undeclared names as memvars (not valid in Core, Vulcan, or XBaseNet). |
| `NoStandardDefs` / `StandardDefs` | `/nostddefs`, `/stddefs:<file>` | Suppresses or replaces the automatic standard header file (`XSharpDefs.xh`). |
| `IncludePaths` | `/i:<dir>` | Additional `#include` search directories. |
| `NoInit` | `/noinit` | Suppresses generation of empty `$Init1()` / `$Exit()` module hooks. |
| `VO1` | `/vo1` | Allows `Init()` and `Axit()` as aliases for `CONSTRUCTOR` / `DESTRUCTOR`. |
| `VO2` | `/vo2` | Initializes `STRING` variables/fields/arrays to `String.Empty` (and turns `NULL_STRING` into `String.Empty`). |
| `VO3` | `/vo3` | Treats all instance methods as `VIRTUAL` by default. |
| `VO4` | `/vo4` | Allows implicit signed/unsigned integer conversions. |
| `VO5` | `/vo5` | Treats zero-parameter methods without calling convention as `CLIPPER`. |
| `VO6` | `/vo6` | Implicitly converts typed function pointers to `PTR`. |
| `VO7` | `/vo7` | Enables VO-compatible conversions and `@` for `REF` in supported runtime dialects. Core rejects `/vo7+` with `XS9019`. |
| `VO8` | `/vo8` | Case-insensitive preprocessor and VO-compatible `#ifdef` evaluation. |
| `VO9` | `/vo9` | Tolerates missing or mismatched `RETURN` statements. |
| `VO10` | `/vo10` | Allows mixed result types in `IIF()` expressions. |
| `VO11` | `/vo11` | VO-compatible arithmetic conversions. |
| `VO12` | `/vo12` | Clipper-compatible integer division (may return `FLOAT`). |
| `VO13` | `/vo13` | Compatible string comparisons honoring `SetExact()` and `SetCollation()`. |
| `VO14` | `/vo14` | Stores unsuffixed floating-point literals as xBase `FLOAT` instead of `REAL8`. |
| `VO15` | `/vo15` | Treats omitted types on locals/fields/parameters as `USUAL`. |
| `VO16` | `/vo16` | Auto-generates `CLIPPER` constructors when inheriting a class with one. |
| `VO17` | `/vo17` | Full VO-compatible `BEGIN SEQUENCE ... END SEQUENCE` (`_SequenceError`/`_SequenceRecover`). |
| `FOX1` | `/fox1` | Obsolete in the checked 3.1.1 compiler. Both settings require an explicit base for `DEFINE CLASS` (`XS9231`). |
| `FOX2` | `/fox2` | Enables FoxPro array syntax and fill semantics. Even `LOCAL a[3] AS STRING` can declare a FoxPro array. Use `LOCAL DIM` for a CLR array. |
| `FOX3` | `/fox3` | Enables [FoxPro cursor and member resolution](foxpro-vfp.md#resolving-names-and-casts), including `.:` for static access. |
| `XPP1` | `/xpp1` | Xbase++: classes without a base class inherit from XPP `Abstract`. |

## Source-level `#pragma` directives

Individual source files can override options or warnings with `#pragma`:

```xsharp
#pragma options("az", on)            // also accepts enable/disable, true/false, on/off
#pragma options("allowdot", off)
#pragma options("enforceself", on)
#pragma options(pop)                 // restore options

#pragma warnings(165, disable)       // suppress XS0165 (also: #pragma warning disable 165, 168)
#pragma warnings(165, default)       // restore default severity (or #pragma warnings(pop))
```

## Investigation procedure

1. Record `<Dialect>`, `<TargetFramework>`, `<Configuration>`, imported `.props`/`.targets`, and `DefineConstants`.
2. Inspect the generated `<OutputName>.rsp` to see the exact switches passed to `xsc`.
3. Search source files and included `.xh`/`.vh` headers for `#pragma options`, `#pragma warnings`, and `#nullable`.
4. Confirm behavior with a minimal reproducible `.xsproj` using the same switches; never infer runtime compatibility from compilation alone.
