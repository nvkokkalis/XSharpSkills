# X# language references

These guides use **modern X# 3.x** (Core dialect, .NET 8+, `AZ=true`) unless a section explicitly notes another dialect. If you know C#/.NET and are new to X#, start with [csharp-to-xsharp.md](csharp-to-xsharp.md), then read [basics.md](basics.md) and [types-and-members.md](types-and-members.md). For real-world .NET 8/9/10+ applications (ASP.NET Core, DI, JSON, xUnit, C# interop), see [modern-dotnet-patterns.md](modern-dotnet-patterns.md).

Before editing an **existing** project, inspect its `.xsproj` and nearby source for its `<Dialect>`, target framework, compiler options, and coding conventions. See [dialects.md](dialects.md) for the 7-dialect matrix and [projects-and-builds.md](projects-and-builds.md) for SDK-style `dotnet` CLI workflows.

## Grammar coverage

The rule names below correspond to `XSharp.g4` in the X# compiler source (when available) and map every language area to the self-contained guide in this skill:

| Rule family / syntax feature | Where to look |
|---|---|
| Dialect and option effects on grammar, binding and generated members | [Compiler options](compiler-options.md), [behavior examples](compiler-option-examples.md), [SDK profiles](compiler-option-profiles.md) |
| C# ↔ X# Rosetta, top 16 pitfalls, `@@` keyword escaping, pure-X# Roslyn capability matrix | [X# for C# developers](csharp-to-xsharp.md) |
| `source`, `entity`, `using_` (`GLOBAL USING`, `STATIC UNSAFE`, aliases, `GLOBAL::`), `namespace_` (file-scoped & `BEGIN NAMESPACE`), `funcproc`, native types, literals and interpolation (`::`, `AllowDot`), `localdecl`, arrays/`Span<T>`, control flow (`IF`, `SWITCH`, `DO CASE`, `FOR` with `TO`/`UPTO`/`DOWNTO`, typed `FOREACH`, `WHILE`, `REPEAT`, `TRY`) | [Basics](basics.md) |
| `class_`, `structure_`, `RECORD` / `RECORD CLASS` / `RECORD STRUCTURE`, primary constructors, `LOCAL CLASS`, `classModifiers`, `memberModifiers`, `accessorModifiers` (`PRIVATE PROTECTED`, `PROTECTED INTERNAL`) | [Types and members](types-and-members.md), [visibility](types-and-members.md#visibility-and-hierarchy-modifiers) |
| `interface_` (default methods, explicit implementations, `STATIC ABSTRACT`/`VIRTUAL`), `enum_`, `property` (`AUTO`, `INIT`, indexers, `=>`), methods, extensions (`SELF`), `event_`, `operator_`, `attributes` (`;` rule, caller information), XML doc comments | [Types and members](types-and-members.md) |
| `expression`, precedence (`~` XOR vs `^` exponentiation, `$`, `??`/`DEFAULT`, `??=`), `IS [NOT]` capture, `ASTYPE`, `IIF`, `NAMEOF`/`TYPEOF`/`SIZEOF`, ranges and indices, nullable types, `bindArrayAccess` (`?[i]`), `parameter` (`REF`/`OUT`/`IN`/`PARAMS`), named arguments vs assignments (`NamedArgs`), discards (`OUT VAR _`/`OUT NULL`), `localfuncproc`, tuples and deconstruction, `anonType` | [Expressions and calls](expressions-and-calls.md) |
| Generics & `WHERE ... IS`, `delegate_`, `lambdaParameterList` (`REF`/`OUT`), expression trees, `codeblock`, `ASYNC`/`AWAIT`, `FOREACH AWAIT`, `linqQuery` (typed `FROM`/`JOIN`, multiple sort keys), `YIELD`, `USING VAR`, `BEGIN USING` (`LOCAL`/`AWAIT`), `LOCK`, `CHECKED`, `SCOPE`, `WITH`, `script` (`xsi`/`XSharpScript`/`ExecScript`) | [Advanced features](advanced.md) |
| Modern pure-X# `.xsproj` profile, ASP.NET Core, Hosted Services/DI/Logging/`HttpClient`, EF Core, `System.Text.Json`, xUnit `dotnet test`, WinForms/WPF on `net8.0-windows`, C# ↔ X# `ProjectReference` interop | [Modern .NET patterns](modern-dotnet-patterns.md) |
| Legacy-to-modern `.xsproj`/TFM/NuGet upgrade, incremental switch hardening (`AZ` audit), before→after refactorings | [Modernizing legacy code](modernizing-legacy-code.md) |
| `XBaseNet`, VO, Vulcan, FoxPro (`foxclass`, `foxlparameters`, `/fox2` arrays, `/fox3` member binding and `.:`, `CATCH TO`, `EXIT` inside `TRY`, `foxCastExpression`), XPP (`xppclass`, `xppmethod`, `xppinlineMethod`), Harbour, memory variables, work area aliases, runtime types (`USUAL`, `ARRAY`, `DATE`, `SYMBOL`, `CODEBLOCK`) | [Dialects](dialects.md), [VO](vo.md), [FoxPro/VFP](foxpro-vfp.md), [XPP and Harbour](xpp-and-harbour.md) |
| Preprocessor directives, predefined macros (`__XSHARP3__`, `__DIALECT_*__`, `__ARRAYBASE__`), macro presence vs value, FoxPro dot and bracket expansion, `#pragma`, `#nullable`, `#command`/`#translate` UDCs | [Preprocessor and commands](preprocessor-and-commands.md), [Compiler options](compiler-options.md) |
| `[DllImport]`, `EXTERN`, `BEGIN UNSAFE`/`FIXED`, `STACKALLOC`, `PTR`, VO `vodll`/`VOSTRUCT`/`UNION`, FoxPro `foxdll` | [Unsafe and native interop](interop-and-unsafe.md) |
| `.editorconfig` X# formatting rules, Roslyn analyzers, SDK builds, NuGet/TFM targeting, macro scripting & error recovery | [Projects and builds](projects-and-builds.md), [Deployment and debugging](deployment-and-debugging.md), [Source evidence index](source-evidence-index.md) |
| Performance, compiler/runtime bottlenecks (`/lb`, `USUAL`, `CLIPPER`, `/fox2`), zero-alloc .NET patterns, RDD/SQL tuning & profiling | [Performance and optimization](performance-and-optimization.md) |
