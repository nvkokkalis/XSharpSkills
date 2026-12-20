# X# source evidence index

Use the target application's `.xsproj`, [official X# documentation](https://www.xsharp.eu/help), and the paths below when a local X# checkout is available. Check the lexer, grammar and compiler transformation together. Compile with the target project's settings and run assertions for behavior. Record the compiler build (`__VERSION__`) when comparing an installed compiler with a source build.

| Skill topic | First evidence to inspect |
|---|---|
| Core grammar & syntax rules | `src/Compiler/src/Compiler/XSharpCodeAnalysis/Parser/XSharp.g4`, `XSharpLexer.g4`, `XSharpLexerCode.cs` |
| Roslyn syntax lowering (records, primary ctors, ranges, patterns, async) | `src/Compiler/src/Compiler/XSharpCodeAnalysis/Parser/XSharpTreeTransformationCore.cs` |
| Dialects & default flags (`Core`, `XBaseNet`, `VO`, `FoxPro`, `XPP`, `Harbour`, `Vulcan`) | `src/Compiler/src/Compiler/XSharpCodeAnalysis/CommandLine/Dialect.cs`, `XSharpParseOptions.cs`, `XSharpCommandLineParser.cs` |
| MSBuild properties, SDK targets & global usings | `src/Compiler/src/Compiler/XSharpBuildTask/Xsc.cs`, `XSharp.Core.targets`, `XSharp.CurrentVersion.targets`, `XSharp.GenerateGlobalUsings.targets` |
| Preprocessor & built-in macros | `src/Compiler/src/Compiler/XSharpCodeAnalysis/Preprocessor/XSharpPreprocessor.cs` |
| Compiler regression & feature tests | `src/CompilerTests/Applications/` (`C*`, `D*`, `R*`), settings in `src/CompilerTests/xSharp Tests30.viproj`, and `src/Compiler/src/Compiler/XSTestCodeAnalysis/Tests` |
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

Repository paths and project settings evolve across releases. Keep skill guides self-contained and re-search by symbol if a cited path moves.
