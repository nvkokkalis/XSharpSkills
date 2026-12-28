# X# source evidence index

Use the target application's `.xsproj`, [official X# documentation](https://www.xsharp.eu/help), and the paths below when a local X# checkout is available. Check the lexer, grammar and compiler transformation together. Compile with the target project's settings and run assertions for behavior. Record the compiler build (`__VERSION__`) when comparing an installed compiler with a source build.

| Skill topic | First evidence to inspect |
|---|---|
| Core grammar & syntax rules | `src/Compiler/src/Compiler/XSharpCodeAnalysis/Parser/XSharp.g4`, `XSharpLexer.g4`, `XSharpLexerCode.cs` |
| Roslyn syntax lowering (records, primary ctors, ranges, patterns, async) | `src/Compiler/src/Compiler/XSharpCodeAnalysis/Parser/XSharpTreeTransformationCore.cs` |
| Dialects & default flags (`Core`, `XBaseNet`, `VO`, `FoxPro`, `XPP`, `Harbour`, `Vulcan`) | `src/Compiler/src/Compiler/XSharpCodeAnalysis/CommandLine/Dialect.cs`, `XSharpSpecificCompilationOptions.cs`, `XSharpParseOptions.cs`, `XSharpCommandLineParser.cs` |
| MSBuild properties, SDK targets & global usings | `src/Compiler/src/Compiler/XSharpBuildTask/Xsc.cs`, `XSharpCommandLineBuilder.cs`, `XSharp.Core.targets`, `XSharp.CurrentVersion.targets`, `XSharp.GenerateGlobalUsings.targets` |
| Preprocessor & built-in macros | `src/Compiler/src/Compiler/XSharpCodeAnalysis/Preprocessor/XSharpPreprocessor.cs`, `XSharpPPExpressionEvaluator.cs` and `XSharpPPRule.cs` |
| Compiler regression & feature tests | `src/CompilerTests/Applications/` (`C*`, `D*`, `F*`, `H*`, `R*`), settings in `src/CompilerTests/xSharp Tests30.viproj`, and `src/Compiler/src/Compiler/XSTestCodeAnalysis/Tests` |
| Modern SDK project templates | `src/Templates/working/content/p_*` (e.g., `p_consoleapplication`, `p_classlibrarycore`, `p_webmap`, `p_webroute`, `p_xunitclasslibrary`, `p_wpfapplication`, `p_windowsformsapplication`, `p_xppconsole`, `p_harbourconsole`) |
| Language samples | `src/Samples/*/*.xsproj` and `.prg` files |
| Common runtime behavior | `src/Runtime/XSharp.RT/Functions` and `src/Runtime/XSharp.RT.Tests` |
| Dialect runtimes | Matching `XSharp.VO`, `XSharp.VFP`, `XSharp.VFP.UI`, `XSharp.XPP`, or `XSharp.Harbour` source and tests |
| DBF/RDD, workarea events, `XSharp.Data`, & SQL RDD | `src/Runtime/XSharp.Rdd`, `src/Runtime/XSharp.Rdd.Tests`, `src/Runtime/XSharp.Data`, `src/Runtime/XSharp.SQLRdd`, `src/Runtime/XSharp.SQLRdd.Tests` |
| VO frameworks & porting | `src/Runtime/VOSDK`, `src/Runtime/VOSdkTyped`, `src/Samples/VOExporterExamples`, `docs/Porting/` |
| Official Help manual & version history | `docs/Help/Maps/table_of_contents.xml`, `docs/Help/Topics/VersionHistory.xml`, `Nuget-Packages.xml`, `PropPage-Language.xml`, `PropPage-Dialect.xml`, `_EditorConfig-files.xml`, `X-Scripting.xml`, `Runtime-Scripting.xml`, `Workarea-Events.xml`, `new-feat-XBase-class-declarations.xml`, `XSharp_Data.xml`, `Special-classes-generated-by-t.xml`, `Compiler-magic-in-the-startup-code.xml`, `Subsystems-of-the-X-Runtime.xml`, `Known-Issues.xml`, `docs/Compiler/DifferencesBetweenC#andX#.md`, `DifferencesBetweenDialects.md` |

## Modern syntax checks

Find each application by ID under `src/CompilerTests/Applications/` and inspect its `Prg` files. Some folder names include a descriptive suffix. Check `Dialect`, `Runtime`, `ZeroArrays` (`AZ`), `AllowDotOption` and `ModernSyntax` in the matching project entry before adapting a fixture.

| Question | Evidence and checks |
|---|---|
| Which class and member modifiers work? | Compare `XSharpLexerCode.cs`, `XSharpTokenExtensions.cs` and `XSharpTreeTransformationCore.cs` in the parser directory. For `LOCAL CLASS`, compile two files with the same helper name and test cross-file lookup. For both compound access modifiers, inspect `src/Runtime/XSharp.Rdd/Dbf/DBF.prg` (Core) and check derived and unrelated callers across assemblies. |
| Which constructors and interface members are supported? | `D001` covers primary constructors and `SELF(...)` delegation. `D004` covers static interface initialization. Both use Core and NetCore. `R900` exercises explicit interface indexers in Core. Check default instance methods separately on a modern target. |
| How are expressions and arguments lowered? | `C017` covers `UPTO` and `C126` covers typed `BEGIN USING` in Core. `C948` tests negated pattern capture and `C992` tests caller location in VO. Recheck those forms under Core. For `OUT VAR _`, see `src/Runtime/XSharp.Rdd.Tests/TestDBF.prg`. |
| Does `x?[i]` preserve its indices? | Compare `ExitBindArrayAccess` with `D007` (Core, CLR4, `ZeroArrays=0`, `ModernSyntax=0`). Its CLR array examples start at 1 and string/list indexers at 0. With `AZ=true`, test the first array element at 0. |
| Is a feature specific to FoxPro or a compiler build? | `R936` and `C970` exercise `.:` under `/fox3`. Compare `ExitFoxCastExpression` in `XSharpTreeTransformationFox.cs` with `src/Runtime/XSharp.VFP.Tests/CastTests.prg`. Check with standard headers disabled to distinguish native parsing from command translations. |

## Compiler build and dialect checks

Record the executable path, `xsc -version`, runtime file versions and, for development sources, the revision. The same version string can cover different fixes. The checks below compare a 3.1.1.0 Release installation with the compiler sources and fixtures at `b2676fbe6e`. Recheck the target build before assigning a release cutoff.

| Question | Evidence and checks |
|---|---|
| Which settings actually apply? | Compare `XSharpSpecificCompilationOptions`, `Xsc.cs` and `AppendPlusOrMinusSwitchAlways` with the generated `.rsp`. Check the targets' mapping from `Unsafe` to `AllowUnsafeBlocks`. See `TryParseDialect` and the `PUBLIC` build symbol for VO and Vulcan. |
| Is an argument an assignment? | Compare `namedArgument` in the grammar with the [Core example](expressions-and-calls.md#parameters-arguments-and-local-functions). Run with `NamedArgs` omitted, false and true. Check the return value and both locals. |
| Which preprocessor fixes are present? | Core `R938` covers empty list and repeat matches. `R939` covers direct built-ins, undefined macros, unary minus and unsigned constants. See revision `36f2ea045d`. Probe `__ARRAYBASE__` separately under both `AZ` settings. FoxPro `F020` covers dot adjacency and bracket strings with `ModernSyntax=0` and `VO8=0`. |
| Does the compiler report invalid source? | Core `D008` expects `XS0257` for misplaced ellipses. `H002` checks interpolation errors without preprocessing (revision `84e4e40e11`). Keep `/nostddefs+` and avoid directives or symbols that trigger preprocessing. |
| Do local types and native widths survive conversion? | `R937` uses VO with `MemVar=1` and the FoxPro runtime. Check typed array identity, nulls and generic parameters after evaluation. `F017` uses **Core, x86** for native integer round trips. |
| How do FoxPro classes and calls bind? | Compare `XSharpParseErrorAnalysis.ExitFoxclass` with `C929` under both `/fox1` settings. `F026` and `F027` cover initial and inherited values. `F018` and `F019` cover copy-back and `PARAMETERS()`. |
| Which member wins? | See `Binder_Expressions.cs` and `Binder_Invocation.cs`. `F021` and `F022` cover memory-variable declarations and `VAR` versus `LOCAL`. `F012`, `F024` and `F028` distinguish FoxPro arrays, bracket calls and member indexing. |
| Where does control resume? | See `XSharpTreeTransformationFox.cs`. `F010` and `F023` cover catch scope and filters. Check `XSharp.VFP/Classes/Exception.prg` and `XSharp.VFP.Tests/ExceptionTests.prg` for the wrapper. `F011` and `F025` cover `FINALLY`, nested loops and `XS9221`. |

The cited FoxPro fixtures (`F010`–`F012`, `F018`–`F028`) target CLR4 with `FOX2=1`, `FOX3=0`, `AllowDotOption=1`, `ZeroArrays=0`, `LateBound=1`, `MemVar=1` and `ModernSyntax=0`. Check source pragmas too. `F021`, `F022` and `F023` enable `fox3` in source, and `F024` enables it for part of the test.

For the .NET 8 cross-checks, the FoxPro examples used 3.1.1.0 assemblies from `src/CompilerTests/RuntimeNet8` with matching compiler switches. `F028` used `net8.0-windows` and WinForms. Treat these runs separately from the original CLR4 harness and from VFP9 comparisons.

## Compiler option verification

Use this sequence when updating the [catalog](compiler-options.md), [comparisons](compiler-option-examples.md) and [project profiles](compiler-option-profiles.md).

1. Compare every switch and alias in `ParseXSharpArgument` with the catalog. Check `TryParseDialect`, `ValidateXSharpSettings` and `ErrorCode.cs` separately. The overflow conflict check exists in source, but opposing `/ovf` and `/fovf` switches did not produce `XS9022` in the tested release.
2. Follow `XSharp.props`, `XSharp.Core.targets`, `Xsc.AddVOCompatibilityCommands` and `XSharpCommandLineBuilder` to the actual response file. Compare the console projects under `src/Templates/working/content/p_*console*`. Check the generated project again after template substitution.
3. For pragmas compare `CompilerOptionDecoder.Decode` and `NeedsRuntime` in `XSharpSpecificCompilationOptions.cs` with the allowed cases in `XSharpPreprocessor.cs` and the `CheckOption` implementations. Inspect `C108` for `allowdot`, `R915` for restoring `LB`, `R913` for `vo7`, `R936` for `fox3`, `R857` for `vo4` with `vo11`, `C639` for integer division and `R888b` for `vo16`. Confirm that directives are active and check the matching project settings.
4. Distinguish lexical feature checks in `Dialect.cs` and `XSharpLexerCode.cs` from SDK switch emission and runtime lookup. Test a `PRIVATE` read from another routine declaring `MEMVAR`. Repeat with the declaration removed to isolate `Undeclared`.

The 3.1.1.0 Release comparison checked command-line and pragma diagnostics for 36 switches in each of seven dialects. This checks acceptance only. In separate .NET 8 projects, run all seven dialects with `AZ`, `AllowDot`, `NamedArgs` and `ModernSyntax` together omitted, false and true. The 21 builds used the 3.1.1.0 test assemblies where needed. Check the response file, first array element, named call result and both local variables. Use single-switch probes for individual effects.

The VO comparison fragments used direct compilation against .NET Framework and matching runtime assemblies. The SDK profiles used .NET 8 and 3.1.0 runtime packages where needed. Keep compiler diagnostics, reflected signatures and executed results distinct when repeating these checks.

Repository paths and project settings evolve across releases. Keep skill guides self-contained and re-search by symbol if a cited path moves.
