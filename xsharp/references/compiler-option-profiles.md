# X# project option profiles

Use these as **starting points for a new project or a disposable comparison**. For an existing application, first reproduce its current configuration, references, headers and source pragmas. Compare the effective [compiler options](compiler-options.md) before changing any setting.

Each example is a complete SDK-style console project. Put its `.xsproj` and `Program.prg` together in an empty scratch directory. Check `dotnet --list-sdks` and availability of X# build targets. For runtime projects, pass a concrete version available from your feeds or cache with `dotnet build -p:XSharpRuntimeVersion=3.1.0`, then `dotnet run --no-build`. Replace the example version with the project's compatible pin. Keep it in the project or shared props for repeatable builds. Check the restored dependencies in `obj/project.assets.json` and the switches in the project's `.rsp`.

## Modern Core

Use the [modern .NET settings](modern-dotnet-patterns.md#recommended-greenfield-xsproj-profile) for a pure .NET application. No X# runtime package is required.

```xml
<Project Sdk="Microsoft.NET.Sdk">
  <PropertyGroup>
    <OutputType>Exe</OutputType>
    <TargetFramework>net8.0</TargetFramework>
    <Dialect>Core</Dialect>
    <AZ>true</AZ>
    <AllowDot>true</AllowDot>
    <NamedArgs>true</NamedArgs>
    <ModernSyntax>true</ModernSyntax>
    <EnforceOverride>true</EnforceOverride>
    <Nullable>enable</Nullable>
    <ImplicitUsings>enable</ImplicitUsings>
    <RootNamespace>MyApp</RootNamespace>
  </PropertyGroup>
</Project>
```

`AZ` aligns CLR arrays with zero-based .NET APIs. `AllowDot` enables instance dots, `NamedArgs` enables binding by parameter name and `ModernSyntax` restricts legacy syntax. `EnforceOverride` checks inheritance intent. `Nullable` enables null analysis and `ImplicitUsings` requests SDK imports. `RootNamespace` supplies project naming metadata. Use explicit namespaces in source.

```xsharp
FUNCTION Start() AS VOID
    VAR words := <STRING>{"abc"}
    Console.WriteLine(words[0].Length)
    RETURN
```

Expect `3`. Test interpolation and inline assignments before enabling these settings in older code.

## Modern XBaseNet

Use when code needs runtime types with modern language settings. The example uses `XSharp.RT` and its dependencies. Check the actual driver requirements separately for DBF applications.

```xml
<Project Sdk="Microsoft.NET.Sdk">
  <PropertyGroup>
    <OutputType>Exe</OutputType>
    <TargetFramework>net8.0</TargetFramework>
    <Dialect>XBaseNet</Dialect>
    <AZ>true</AZ>
    <AllowDot>true</AllowDot>
    <NamedArgs>true</NamedArgs>
    <ModernSyntax>true</ModernSyntax>
    <EnforceOverride>true</EnforceOverride>
    <Nullable>enable</Nullable>
  </PropertyGroup>
  <ItemGroup>
    <PackageReference Include="XSharp.RT" Version="$(XSharpRuntimeVersion)" />
  </ItemGroup>
</Project>
```

The six language and analysis settings have the same intent as in Core. Keep explicit types and avoid memory variables. Distinguish CLR array subscripts from one-based positions used by xBase functions.

```xsharp
FUNCTION Start() AS VOID
    LOCAL valueToPrint := 42 AS USUAL
    System.Console.WriteLine(valueToPrint:ToString())
    RETURN
```

Expect `42`. Check conversions and late binding on real callers before adopting this dialect.

## VO migration

This small baseline follows the VO console template's `INS` and `VO15` choices. Preserve the exporter's or original application's additional `VO*` switches. In particular, check [constructor and dispatch behavior](compiler-option-examples.md#vo-declarations-and-dispatch) before selecting `VO1`, `VO3`, `VO5` or `VO16`.

```xml
<Project Sdk="Microsoft.NET.Sdk">
  <PropertyGroup>
    <OutputType>Exe</OutputType>
    <TargetFramework>net8.0</TargetFramework>
    <Dialect>VO</Dialect>
    <AZ>false</AZ>
    <AllowDot>false</AllowDot>
    <NamedArgs>false</NamedArgs>
    <ModernSyntax>false</ModernSyntax>
    <INS>true</INS>
    <VO15>true</VO15>
  </PropertyGroup>
  <ItemGroup>
    <PackageReference Include="XSharp.VO" Version="$(XSharpRuntimeVersion)" />
  </ItemGroup>
</Project>
```

Keep one-based CLR array subscripts, colon access, positional assignment expressions and legacy comments. `INS` enables implicit namespace lookup and `VO15` permits omitted types. Check the compiler distribution for VO support and add actual framework dependencies separately.

```xsharp
FUNCTION Start() AS VOID
    LOCAL result
    VAR items := <INT>{42}
    result := items[1]
    System.Console.WriteLine(result:ToString())
    RETURN
```

Expect `42`. Test omitted arguments, numeric narrowing, division, string collation and DBF work areas separately. See [VO migration](vo.md).

## FoxPro migration

For a port that needs memory variables and cursor-aware member access, start from the required features. This example explicitly opts into `FOX3`. It uses fewer VO switches than the stock console template.

```xml
<Project Sdk="Microsoft.NET.Sdk">
  <PropertyGroup>
    <OutputType>Exe</OutputType>
    <TargetFramework>net8.0</TargetFramework>
    <Dialect>FoxPro</Dialect>
    <AZ>false</AZ>
    <ModernSyntax>false</ModernSyntax>
    <AllowDot>true</AllowDot>
    <AllowOldStyleAssignments>true</AllowOldStyleAssignments>
    <NamedArgs>false</NamedArgs>
    <InitLocals>true</InitLocals>
    <VO15>true</VO15>
    <LB>true</LB>
    <MemVar>true</MemVar>
    <Undeclared>true</Undeclared>
    <FOX2>true</FOX2>
    <FOX3>true</FOX3>
  </PropertyGroup>
  <ItemGroup>
    <PackageReference Include="XSharp.VFP" Version="$(XSharpRuntimeVersion)" />
  </ItemGroup>
</Project>
```

`AZ=false` keeps one-based CLR indexing. `ModernSyntax=false` preserves legacy comments and bracket literals. `AllowDot` and `AllowOldStyleAssignments` accommodate instance dots and `=` assignments. `NamedArgs=false` preserves positional calls. `InitLocals` initializes locals and `VO15` allows omitted types. `LB` permits late binding. `MemVar` enables memory variables and `Undeclared` lets unresolved names fall back to them. Audit `XS9073` and `XS9092` for typos and missing runtime helpers. Keep `Undeclared` off if the source can declare all names.

```xsharp
FUNCTION Start() AS VOID
    LOCAL message
    message = "abc"
    System.Console.WriteLine(message:ToString())
    RETURN
```

Expect `abc`. `FOX2` changes array declarations and `FOX3` changes cursor resolution. Exercise those separately with the [FoxPro example](foxpro-vfp.md#language-classes-cursors-and-sql-example) and matching runtime helpers. Check the explicit base in `DEFINE CLASS`. Add UI dependencies only for applications that need them.

## Verification scope

The four examples built and ran with X# 3.1.1.0 Release targeting .NET 8. The three runtime projects used cached 3.1.0 packages. Check compiler, header and runtime versions together before relying on newer FoxPro helpers.

These smoke tests check startup and one language feature per profile. They do not validate an entire migration. For changes to an existing project, run its tests in both configurations and compare outputs and diagnostics. See [incremental modernization](modernizing-legacy-code.md).
