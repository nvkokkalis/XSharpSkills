# X# compiler options and directives

Start with the [effective build](#inspect-the-effective-build) and [dialect matrix](#dialect-and-template-matrix). Use the [before and after examples](compiler-option-examples.md) to predict a code change or the [four SDK project profiles](compiler-option-profiles.md) to try it in isolation. This catalog covers the X# option parser in 3.1.1 and selected shared compiler switches. See the [verification notes](source-evidence-index.md#compiler-option-verification) for version and test details.

## Inspect the effective build

1. Record the compiler version, dialect, framework, configuration and runtime references. Check conditional property groups, `Directory.Build.props`, imported targets and command-line properties. To test a Boolean, use `<AZ>true</AZ>` in a property group or `dotnet build -p:AZ=true`.
2. Force a fresh compile, for example `dotnet build App.xsproj -c Debug -f net8.0 --no-incremental -v:diag` with the actual project and framework. Check the `Xsc` task in the log and look for `<OutputFileName>.rsp` in the intermediate directory, typically `obj/Debug/net8.0/`. Check its timestamp and read switches **in order**. The response file copy can be missing. A shared `%TEMP%\LastXSharpResponseFile.Rsp` may belong to another project or parallel build.
3. Search the file and included headers for [pragmas](#source-overrides), `#nullable` and conditional code. Check `DefineConstants` and inspect [preprocessed output](preprocessor-and-commands.md) for header-dependent behavior.
4. Rebuild and run a minimal comparison. Preserve references, headers and runtime state. Record warnings as well as output, especially when testing [named arguments](compiler-option-examples.md#calls-indexing-and-lookup) or virtual dispatch.

## Dialect and template matrix

**Direct compiler.** `/dialect:<name>` defaults to `Core`. X# Boolean language and compatibility switches below start off unless supplied. For toggles, `/az` and `/az+` enable the option and `/az-` disables it. The default is a full compilation with standard definitions. Dialect-specific lexical rules still apply. See [dialects](dialects.md) for comments, literals, abbreviations and runtime packages.

**SDK.** Use the canonical `Dialect` property values below. The checked task emits an explicit minus when unset for `AZ`, `AllowDot`, `NamedArgs`, `ModernSyntax`, `AllowOldStyleAssignments`, `CS`, `InitLocals`, `INS`, `LB`, `EnforceSelf`, `EnforceOverride`, `NoInit`, `OVF`, `PPO` and `VO1` through `VO17`. The conditional columns show where it also sends a plus or minus for each listed property. An omitted switch receives no value from that property.

**Templates.** The last column lists enabled X# settings from the checked console templates. Inspect the generated project for your installed template. The shared FoxPro and XPP group consists of `INS`, `Unsafe`, `LB`, `MemVar`, `Undeclared`, `InitLocals`, `VO2`–`VO7`, `VO9`, `VO10` and `VO13`–`VO16`.

| `Dialect` | Other direct `/dialect:` spellings | SDK sends `MemVar` and `Undeclared` | Other conditional switches | Console template enables |
|---|---|---|---|---|
| Core | — | No | — | None of these |
| XBaseNet | — | Yes | — | No dedicated console template found in the checked set |
| VO | — | Yes | — | `INS`, `VO15` |
| Vulcan | `vulcan.net` | No | — | `LB`, `INS`, `VO15` |
| FoxPro | `foxbase`, `fox`, `vfp` | Yes | `FOX1`–`FOX3` | Shared group plus `FOX1` (obsolete), `FOX2`, `AllowOldStyleAssignments`, `AllowDot`. Leaves `FOX3` off. |
| XPP | `xbase++`, `xbasepp` | Yes | `XPP1` | Shared group in the .NET Framework template. Leaves `XPP1` off. |
| Harbour | `xharbour` | Yes | — | `INS`, `VO15` |

The direct dialect parser ignores case. The SDK task compares specific names such as `FoxPro` and `XPP` when deciding which switches to emit. Using an alias in the project can bypass those checks. Builds compiled with `PUBLIC` reject VO and Vulcan (`XS9998`). Application projects in all six non-Core dialects need `XSharp.Core` and `XSharp.RT`. FoxPro also requires `XSharp.VFP`. Check resolved assemblies even when a package supplies dependencies transitively.

## Language and binding

| Project property | `xsc` switch | Effect when enabled |
|---|---|---|
| `AZ` | `/az` | Start CLR array subscripts at zero. With it off they start at one. Use `__ARRAYBASE__` for the first element. Check list, string and xBase API conventions separately. |
| `AllowDot` | `/allowdot` | Allow instance dots alongside `:`. An unpaired colon in interpolation can become a format separator. |
| `NamedArgs` | `/namedarguments`, `/namedargs` | Bind by parameter name. With it off, `F(x := 1)` can assign to a local and pass its value positionally. |
| `ModernSyntax` | `/modernsyntax` | Disable legacy `&&` and whole-line `*` comments, bracketed strings and parenthesized comma expression lists. |
| `AllowOldStyleAssignments` | `/allowoldstyleassignments` | Accept `=` for assignment in statement context. Prefer `:=`. |
| `CS` | `/cs` | Match identifiers case-sensitively. Check `VO8` separately for preprocessor symbols. |
| `EnforceOverride` | `/enforceoverride` | Require explicit override intent. An unmarked derived method can hide a virtual base method (`XS0114`). [Test a base-typed call](compiler-option-examples.md#virtual-dispatch). |
| `EnforceSelf` | `/enforceself` | Restrict implicit instance lookup. Qualify calls with `SELF:` or `SUPER:` as appropriate. An unqualified `Ping()` gave `XS0120` in Core. A VO field read compiled both ways. |
| `InitLocals` | `/initlocals` | Initialize locals to default values. Can hide use-before-assignment warnings. |
| `Unsafe` | `/unsafe` | Allow unsafe operations. The X# targets pass `$(Unsafe)` to the task parameter `AllowUnsafeBlocks`. |
| `NS` and `RootNamespace` | `/ns:<name>` | With `NS=true`, supply a default namespace for declarations outside explicit namespaces. Check emitted type names. |
| `INS` | `/ins` | Include implicit namespaces advertised by referenced assemblies with `[ImplicitNamespace]`. |
| `OVF` | `/ovf`, `/fovf` | Request checked integer arithmetic. Both spellings translate to `/checked`. |
| `CheckForOverflowUnderflow` | `/checked` | Set the shared overflow option. Check the later `/ovf` value in SDK builds. |
| `Nullable` | `/nullable:<mode>` | Select `enable`, `disable`, `warnings` or `annotations`. Also check source `#nullable` directives. |

### Overflow and switch order

Use `<OVF>true</OVF>` for checked integer arithmetic in the tested SDK. Inspect both `/checked` and `/ovf`. For `LOCAL n := Int32.MaxValue AS INT` followed by `n += 1`, the .NET 8 results were as follows.

| Project setting | Effective sequence | Result |
|---|---|---|
| Only `CheckForOverflowUnderflow=true` | `/checked+ /ovf-` | Wrapped to `-2147483648` |
| Only `OVF=true` | `/checked- /ovf+` | `OverflowException` |

Opposing direct `/ovf` and `/fovf` switches followed the last setting on the tested release. Remove conflicting values and check for `XS9022` on other builds. Use a checked block for a local requirement. Neither spelling requests floating-point exception traps.

## Runtime and dialect compatibility

`LB` (`/lb`) allows late-bound access on eligible `OBJECT` and `USUAL` expressions. Check the receiver type, runtime and dialect. Prefer typed members when possible.

`MemVar` (`/memvar` or `/memvars`) enables dynamic memory variables. `Undeclared` (`/undeclared`) additionally lets unresolved names fall back to memory variables and requires `MemVar`. Review `XS9073` before accepting that fallback. See [dynamic variable examples](compiler-option-examples.md#dynamic-variables-and-late-binding).

**Build-sensitive cases.** A `PRIVATE` variable read via `MEMVAR` in another routine worked in XBaseNet with the SDK and in Vulcan with direct `/memvar+`. The checked Vulcan SDK task omitted both switches even when requested, and that project failed with `XS9002` and `XS9091`. Test macro expansion and other memory-variable forms separately.

### VO switches

All six runtime dialects accepted the VO switches with suitable references. Test their effect in the actual dialect. **Core rejects** explicit `/vo5+` through `/vo7+`, `/vo11+` through `/vo16+` and `/memvar+` with `XS9019`. Some other switches pass option validation in Core even though the feature needs runtime support. For example, `/vo9+` still gave `XS0161` for a missing return and `/lb+` still gave `XS1061` for `Length` on `OBJECT`. `/vo10+` did allow a mixed-result `IIF`.

| Property | Switch | Behavior to verify |
|---|---|---|
| `VO1` | `/vo1` | Map eligible `Init` and `Axit` methods to constructor and destructor behavior. Check the public constructor list. |
| `VO2` | `/vo2` | Use empty strings for eligible string initialization and `NULL_STRING`. Check locals, fields and array elements separately. |
| `VO3` | `/vo3` | Make eligible instance methods virtual by default. Review `EnforceOverride` too. |
| `VO4` | `/vo4` | Relax implicit numeric conversions, including signed to unsigned. Review narrowing warnings. |
| `VO5` | `/vo5` | Infer `CLIPPER` for eligible routines with no declared parameters or calling convention. |
| `VO6` | `/vo6` | Resolve typed pointers as `PTR` in compatibility cases. A typed field can become `System.IntPtr`. |
| `VO7` | `/vo7` | Enable compatible implicit conversions and `@` for `REF` arguments. |
| `VO8` | `/vo8` | Use VO preprocessor name matching and `#ifdef` evaluation. A zero-valued definition can change branches. |
| `VO9` | `/vo9` | Tolerate some missing returns or return values. An implicit default can hide a missing branch. |
| `VO10` | `/vo10` | Allow dissimilar branch types in `IIF`. Inspect the resulting type. |
| `VO11` | `/vo11` | Apply VO arithmetic conversions, including rounding fractional values to integers. `VO4` can determine whether the assignment compiles. |
| `VO12` | `/vo12` | Use Clipper division rules for integer operands. `5 / 2` with integer locals can yield `2.5`. |
| `VO13` | `/vo13` | Use runtime collation for relational string operators. Single `=` can honor `SetExact()` under either setting. |
| `VO14` | `/vo14` | Represent unsuffixed real literals as xBase `FLOAT` instead of `REAL8`. |
| `VO15` | `/vo15` | Permit omitted types as `USUAL`. Check parameter lists for calling convention changes. |
| `VO16` | `/vo16` | Generate forwarding constructors for eligible derived classes with a `CLIPPER` base constructor. |
| `VO17` | `/vo17` | Use VO-compatible `BEGIN SEQUENCE` recovery. Test ordinary exceptions and the runtime error block as well as `BREAK`. |

Compare [declarations and dispatch](compiler-option-examples.md#vo-declarations-and-dispatch) and [arithmetic, comparisons and recovery](compiler-option-examples.md#vo-arithmetic-comparisons-and-recovery) with the option off and on.

### FoxPro and XPP switches

| Property | Switch | Scope and effect |
|---|---|---|
| `FOX1` | `/fox1` | Obsolete and ignored. FoxPro `DEFINE CLASS` still requires an explicit base (`XS9231`). |
| `FOX2` | `/fox2` | FoxPro array declarations and fill semantics. Use `LOCAL DIM` for a CLR array. |
| `FOX3` | `/fox3` | [FoxPro cursor and member resolution](foxpro-vfp.md#resolving-names-and-casts), including `.:` for static access. Check collisions with locals. |
| `XPP1` | `/xpp1` | In XPP, default eligible classes without an explicit base to `XSharp.XPP.Abstract`. Verify the XPP runtime reference. |

Use `FOX2` and `FOX3` only in FoxPro. Other runtime dialects reject the positive switches. Core can accept the switches without gaining FoxPro semantics. `XPP1` requires XPP. See [comparisons](compiler-option-examples.md#foxpro-and-xbase-comparisons).

## Headers, references and output

| SDK input | Switch | Purpose |
|---|---|---|
| `DefineConstants` | `/define:<symbols>`, `/d` | Supply conditional symbols. Preserve SDK framework symbols when adding your own. |
| `IncludePaths` | `/i:<paths>` | Add header search directories. Use semicolon-separated paths or repeat `/i`. |
| `NoStandardDefs` | `/nostddefs` | Suppress automatic standard definitions such as `XSharpDefs.xh`. The singular `/nostddef` gave `XS2007`. |
| `StandardDefs` | `/stddefs:<file>` | Replace the standard header. A nonempty override takes precedence over `NoStandardDefs`. |
| `PPO` | `/ppo` | Emit `.ppo` preprocessor output for inspecting expansions. |
| Resolved references | `/reference:<file>`, `/r` | Reference assemblies. Compiler runtime checks use these inputs. Check the actual paths and versions. |
| `NoCompilerStandardLib` | `/nostdlib` | The X# targets pass this to `NoStandardLib`. Disable the implicit standard library reference when the SDK supplies explicit references. This is separate from header selection. |
| `DisableSdkPath` | `/nosdkpath` | Exclude the default SDK path from compiler reference searches. Leave SDK reference resolution in place for ordinary projects. |
| `HighEntropyVA` | `/highentropyva` | Mark the output as supporting high-entropy address space layout randomization on compatible platforms. |
| Intermediate assembly | `/out:<file>` | Set the compiler output. The SDK derives it from project and build settings. |
| `NoInit` | `/noinit` | Suppress empty generated `$Init1()` and `$Exit()` hooks. User initialization can still run. |
| `UseNativeVersion` | `/usenativeversion` | Preserve an existing Win32 version resource when supplying native resources. Normally the compiler generates version information. |
| `VulcanCompatibleResources` | Changes `/resource:` arguments | Omit the namespace prefix for managed resource names. In a .NET 8 Core project with `RootNamespace=Demo`, an embedded `Sample.txt` appeared as `Demo.Sample.txt` with this off and `Sample.txt` with it on. Check `GetManifestResourceNames()` before changing lookups. |

## Diagnostics and build controls

| Project property | Switch | Use |
|---|---|---|
| `WarningLevel` | `/warn:<n>` | Nonnegative warning level. The checked X# props default to 4. |
| `GenerateFullPaths` | `/fullpaths` | Show full source paths in diagnostics. |
| `ErrorEndLocation` | `/errorendlocation` | Include the end of the source range in diagnostics. |
| `NoWarn` and `DisabledWarnings` | `/nowarn:<list>` | Combined warning exclusions, for example `XS0168;XS9043`. |
| `TreatWarningsAsErrors` | `/warnaserror+` or `/warnaserror-` | Promote all warnings or turn promotion off. `/wx` is the positive alias. Use `/warnaserror-` to disable. |
| `WarningsAsErrors` and `WarningsNotAsErrors` | `/warnaserror+:<list>` and `/warnaserror-:<list>` | Promote or exempt selected diagnostics. |
| `DocumentationFile` | `/doc:<file>` | Write XML documentation from `///` comments. |
| `UseSharedCompilation` | `/shared` | Enable the compiler server, on by default in the checked props. Try `-p:UseSharedCompilation=false` to isolate server state. |
| `CommandLineOption` | Raw switches | The checked task appends these after compatibility switches and before include paths. Check quoting and duplicates in the response file. |

### Inspection and special switches

Use a disposable source copy for inspection. Generated files may appear beside inputs and overwrite files with the same stem. For example, `<CommandLineOption>/showincludes /showdefs</CommandLineOption>` requests header and definition traces. Remove temporary options before a normal build.

| Direct switch | Status and purpose |
|---|---|
| `/showincludes` | Trace include files. |
| `/showdefs`, `/showdefines` | Display definitions. |
| `/verbose` | Request verbose output including include tracing. Omit to disable. |
| `/ast` | Write a syntax tree dump to `.ast`. |
| `/tocs` | Write a transformed `.cs` file for inspection. It can require manual changes to compile. |
| `/lexonly`, `/parseonly`, `/s` | Select lexing, parsing or syntax checking. These modes skip normal assembly emission and can miss later diagnostics. Omit them to restore a full build. |
| `/noclipcall` | Documentation generation only. Changes `CLIPPER` signatures and can replace bodies with throwing stubs. Keep it out of runnable builds. |
| `/nothisform` | Suppress the FoxPro `THISFORM` rewrite to a form lookup. An unresolved identifier can then give `XS0103`. |
| `/languageversion` | Consumed without setting a language version in the checked X# parser. Distinguish the shared `/langversion:` option from the X# compiler version. |
| `/cf`, `/clr`, `/norun` | Unimplemented legacy requests for Compact Framework, CLR selection or runtime suppression (`XS9029`). Configure the target framework, dialect and references explicitly. |

## Source overrides

Use `#pragma options` with a quoted switch name without the slash. The preprocessor accepts only a subset. Support for a pragma means the directive is recognized. Verify the effect at the affected statement or declaration.

| Scope | Recognized names |
|---|---|
| All dialects | `allowdot`, `allowoldstyleassignments`, `az`, `enforceoverride`, `enforceself`, `initlocals`, `lb`, `ovf`, `fovf`, `vo2`–`vo4`, `vo9`, `vo10` |
| Runtime dialects | `memvar`, `memvars`, `undeclared`, `vo5`–`vo7`, `vo11`–`vo17` |
| FoxPro only | `fox1` (obsolete), `fox2`, `fox3` |
| XPP only | `xpp1` |

Keep other settings such as `namedargs`, `namedarguments`, `modernsyntax`, `cs`, `ins`, `vo1` and `vo8` at build level. Directive and command-line validation can differ. For example, Core accepts `/vo17+` on the command line but reports `XS9019` for the pragma.

```xsharp
#pragma options("allowdot", on)
#pragma options("az", off)
// Place affected code here.
#pragma options("az", default)
#pragma options(pop)

#pragma warnings(165, disable)
// Place affected code here.
#pragma warnings(165, default)
#pragma warnings(pop)
```

Use `on`, `enable` or `true` to enable and `off`, `disable` or `false` to disable. `default` restores one option to its initial setting. `options(pop)` restores **all** options to the build settings, even after multiple changes to the same option. Do not rely on a nested stack. Use numeric diagnostic IDs for warnings, for example `165` for `XS0165`. `warnings(pop)` resets warning overrides. See [preprocessor examples](preprocessor-and-commands.md).

## Option diagnostics

| Code | First check |
|---|---|
| `XS9006` | Invalid combination. Pair `Undeclared` with `MemVar` and check the dialect for `FOX2`, `FOX3` and `XPP1`. |
| `XS9014` | Missing runtime references. Inspect resolved `/r` inputs for the selected dialect. |
| `XS9019` | Option unavailable for this dialect. Check runtime requirements and source overrides. |
| `XS9022` | Conflicting command-line options. Compare generated and raw switches, particularly overflow settings. |
| `XS9029` | Recognized, unimplemented option. Remove the obsolete request. |
| `XS9054` | Named argument also looks like an assignment. Check parameter and local names and move intended assignments outside the call. |
| `XS9096` | Unsupported pragma name or value. Check the source override table, spelling and dialect. |
| `XS9998` | Compiler distribution excludes the requested dialect. Confirm the build before changing a project's dialect. |

For broader build and runtime failures see [deployment and debugging](deployment-and-debugging.md).
