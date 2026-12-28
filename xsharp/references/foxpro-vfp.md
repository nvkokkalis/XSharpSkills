# FoxPro and Visual FoxPro in X#

Use this guide for projects with `<Dialect>FoxPro</Dialect>` or containing Visual FoxPro commands, `DEFINE CLASS` definitions, or `XSharp.VFP` / `XSharp.VFP.UI` references. Always inspect `<Dialect>`, `/fox2`, `/fox3`, `ModernSyntax`, `AllowDot`, `AllowOldStyleAssignments`, `MemVar`, `Undeclared`, `LB`, and nearby `.prg` files—syntax acceptance and full VFP9 runtime equivalence are separate questions.

## Project setup and compiler switches

- Set `<Dialect>FoxPro</Dialect>` and reference `XSharp.VFP` (matching the installed X# compiler version—header/runtime version skew can cause UDC-expanded helpers such as `__SqlResolveName` or `__Vfp*` to emit `warning XS9073` and fail at runtime under `Undeclared=true`).
- The inspected `p_vfpconsole` template sets `AllowDot`, `AllowOldStyleAssignments`, `MemVar`, `Undeclared`, `LB`, `InitLocals`, `VO15` and `FOX2` to true and `NamedArgs` to false. It leaves `FOX3` unset. Check both the generated response file and any `#pragma options` overrides. Compare the [migration profile](compiler-option-profiles.md#foxpro-migration) and [paired examples](compiler-option-examples.md#foxpro-and-xbase-comparisons).
  - **`FOX1` (`/fox1`)** is obsolete in the checked 3.1.1 compiler, even though the template still sets it. Write `DEFINE CLASS OrderReporter AS Custom`. Omitting the base gives `XS9231` under either setting. This rule concerns FoxPro `DEFINE CLASS`.
  - **`FOX2` (`/fox2`)**: FoxPro-compatible parenthesized arrays (`aItems(1)`) and single-value array fill (note: can carry runtime overhead).
  - **`FOX3` (`/fox3`)** enables cursor-aware dot resolution, including `Cursor.Field` in codeblocks. It can also be enabled locally with `#pragma options("fox3", on)`. `#ifdef __FOX3__` tests macro presence and can succeed with the switch off.

### Resolving names and casts

- With `/fox3`, use `Foo.:Bar` to select the static member on type `Foo` when a work area and a memory variable share its name. In that case `Foo.Bar` can resolve to the open cursor's field. Spell it `Foo->Bar` to select the field explicitly or `m.Foo.Bar` to read the memory variable's member.
- With `/fox3`, a known member of a `VAR` local binds to its inferred type. Given a cursor and variable both called `orders`, `VAR orders := OrderInfo{}` lets `orders.cInfo` read the declared property. With `LOCAL orders AS OrderInfo` or an untyped local, an open cursor's `cInfo` field can win. Unknown members such as dynamically added properties can still bind late. Avoid changing `LOCAL` to `VAR` mechanically.
- With `/fox3`, a later `PUBLIC`, `PRIVATE` or `PARAMETERS` declaration can follow `name.member` in the same routine. Older builds may report `XS9075` because the earlier use registered a possible alias.
- Check `/nothisform` when debugging `THISFORM`. The FoxPro transformation can generate a local initialized by `FindForm()` independently of `/fox3`.
- The X# 3.1.1 source build parses FoxPro expressions such as `VARTYPE(CAST("123" AS Integer))` and `CAST("12" AS C(width + 1) NOT NULL)` even with standard headers disabled. The tested 3.1.0 compiler rejected these forms without headers. Check the project's compiler, headers and `XSharp.VFP` version before relying on native parsing. Verify macro evaluation and SQL null behavior separately.

## Language, classes, cursors, and SQL example

FoxPro dialect supports `DEFINE CLASS ... ENDDEFINE`, `LPARAMETERS`, `DIMENSION` / `LOCAL ARRAY`, `WITH THIS ... ENDWITH`, `TEXT TO ... ENDTEXT`, `AND`/`OR`/`NOT`/`XOR` keywords, `ENDFOR`/`ENDFUNC`/`ENDPROC`/`ENDTRY`/`ENDWITH`, `SCAN ... ENDSCAN`, and VFP cursor/SQL commands:

```xsharp
// Dialect: FoxPro (FOX2, FOX3, AllowDot, AllowOldStyleAssignments, MemVar, Undeclared, LB, InitLocals, VO15 enabled)
// PackageReference: XSharp.VFP (version aligned with installed X# compiler)
USING System
USING XSharp.VFP

FUNCTION Start() AS VOID
    // Required on .NET 8+ before opening DBF/cursor files with ANSI/OEM codepages
    System.Text.Encoding.RegisterProvider(System.Text.CodePagesEncodingProvider.Instance)

    LOCAL loSvc, lcSummary, lcNote
    loSvc = CREATEOBJECT("OrderReporter")
    lcSummary = loSvc.RunReport()
    Console.WriteLine(lcSummary) // "Ada:300"

    TEXT TO lcNote NOSHOW
Line 1
Line 2
    ENDTEXT

    LOCAL loErr
    TRY
        THROW Exception{"Simulated error"}
    CATCH TO loErr
        NOP // Inspect the existing local after ENDTRY.
    ENDTRY
    Console.WriteLine(loErr:Message) // "Simulated error"
    RETURN
ENDFUNC

DEFINE CLASS OrderReporter AS Custom
    cPrefix = ""

    FUNCTION Init()
        WITH THIS
            .cPrefix = ""
        ENDWITH
        RETURN .T.
    ENDFUNC

    FUNCTION RunReport()
        LOCAL lcResult
        CREATE CURSOR Orders (Cust C(10), Amount N(8, 2))
        INSERT INTO Orders VALUES ("Ada", 100)
        INSERT INTO Orders VALUES ("Ada", 200)
        INSERT INTO Orders VALUES ("Grace", 50)

        SELECT Cust, SUM(Amount) AS Total ;
            FROM Orders ;
            WHERE Amount >= 100 ;
            GROUP BY Cust ;
            INTO CURSOR Summary

        lcResult = ""
        SCAN
            lcResult = ALLTRIM(Summary->Cust) + ":" + ALLTRIM(STR(Summary->Total, 10, 0))
        ENDSCAN

        // Pass the alias name (or parenthesize expressions: USE IN (SELECT("Summary")))
        USE IN Summary
        USE IN Orders
        RETURN lcResult
    ENDFUNC
ENDDEFINE
```

## Key VFP → X# semantics and traps to verify

- **Null and logical values**: In FoxPro dialect, `NIL` evaluates to `FALSE`, whereas `.NULL.` translates to `NULL` (`.T.` / `.F.` are logical literals).
- **Exception scope** — On the tested 3.1.1 build, `CATCH TO loErr` assigns an existing local, parameter or memory variable. The value survives `ENDTRY`. A fresh name normally declares a catch-local variable. If an older build reports `XS0136`, use a fresh catch name and explicitly copy its value to an outer variable.
- **Exception type** — `CATCH TO loErr WHEN loErr.ErrorNo == 12` assigns the FoxPro exception before evaluating the filter. Inspect `ErrorNo`, `Details` and `InnerException`. Use `CATCH ex AS System.Exception` for the .NET exception. Check for matching runtime helpers `__VfpException` and `__VfpCatchWhen`.
- **Control flow** — In FoxPro, `EXIT` directly inside a `TRY` or `CATCH` transfers control past `ENDTRY` after running `FINALLY`. An enclosing loop continues (`XS9221`). A nearer loop inside the `TRY` takes precedence. To leave an outer loop, set a flag and test it after `ENDTRY`.
- **`USE IN` alias expression**: Write `USE IN AliasName` (or parenthesize an expression: `USE IN (SELECT("AliasName"))` or call `DbCloseArea("AliasName")`). Unparenthesized `USE IN SELECT("AliasName")` can throw `Invalid alias specification` under X#'s UDC expansion.
- **Arrays & `[FoxArrayResultAttribute]`**: VFP array functions (`AMembers()`, `APrinters()`, `AUsed()`, `ATagInfo()`) and `SCATTER ARRAY` use FoxPro-compatible `__FoxArray` semantics; in X# 3.x, `[FoxArrayResultAttribute]` creates a private array variable when called with an undeclared variable.

### Array and member syntax

| FoxPro expression | What to check on 3.1.1 |
|---|---|
| `LOCAL names[3] AS STRING` or `LOCAL names(3)` | Under `/fox2+`, plain one- or two-dimensional declarations create `__FoxArray`. The type hint does not constrain elements. |
| `LOCAL DIM ids[3] AS INT` | Creates a CLR `INT[]` even with `/fox2+`. Check `AZ` for CLR subscripts. |
| `collection.Item[2]` | Can call `Item(2)` on a typed or late-bound receiver. Inspect the member before translating brackets to a CLR indexer. |
| `panel.Controls(1)` | With FoxPro member-array support, this selects the first WinForms control. Typed `panel:Controls[0]` uses the ordinary .NET index. A regular `List<T>` still starts at zero. |

### Parameters and class properties

- **Argument count** — In FoxPro, `PARAMETERS()` follows `PCOUNT()` for a `CLIPPER` routine. For a typed routine without that convention, the compiler supplies the declared parameter count.
- **Copy-back** — A change through `m.x`, `STORE ... TO m.x` or a nested `DO ... WITH x` can reach the original caller when the argument was passed by reference. Compare `DO UpdateValue WITH a` or `UpdateValue(@a)` with a by-value call `UpdateValue(a)`.
- **Initialization** — In `DEFINE CLASS`, a separate assignment following a declaration such as `PROTECTED Caption` supplies the initial value. Assigning an inherited property in a subclass updates the same property. Parent methods, including `Init`, see the new value.

### Runtime and SQL

The following behaviors depend on the referenced runtime and headers.

- `XSharp.VFP` includes `DBFVFP` (DBF/CDX/FPT), `DBC` database containers (`OPEN DATABASE`, `ADD TABLE`/`REMOVE TABLE`/`RENAME TABLE`, long field names), `CAST()`, `SCATTER`/`GATHER`, `CURSORTOXML()`/`XMLTOCURSOR()`, `KEYMATCH()`, `LOOKUP()`, `NEWOBJECT()`, `CPCONVERT()`/`GETCP()`, `_TALLY` (updated by `COUNT`, `REPLACE`, `DELETE`, `RECALL`, `SUM`, `AVERAGE`), and `XSharp.RDD.DataSession` isolation (`SELF:DataSession`).
- `SET EXACT ON` in VFP dialect ignores trailing blanks (X# 3.1); `DELETE FROM` without a `WHERE` clause deletes all rows; `SET PATH TO ... ADDITIVE` appends folders; `STRTOFILE(..., .T.)` handles missing target files.
- **VFP9 compatibility boundary**: Do not assume identical SQL/edge-case behavior without testing (for example, explicit `CROSS JOIN` is supported as an X# extension whereas VFP9 rejects it). When verifying subtle SQL or language quirks against Visual FoxPro 9, compare exact versions, error numbers, nulls, ordering, and optimizer states.

## Migrating from Visual FoxPro (VFP) to X#

### Realistic compatibility status and migration paths

100% drop-in VFP9 parity is not possible due to core VFP vs .NET runtime differences, and VFP compatibility layers in X# are at different maturity levels:
- **Mature**: X# FoxPro compiler syntax (`DEFINE CLASS`, `LPARAMETERS`, `FOR EACH`, `/fox2`, `/fox3`), `DBFVFP` RDD (DBF/CDX/FPT, VFP field types, auto-increment, NULLs, DBC commands), and core VFP commands/SQL.
- **Actively evolving**: Built-in VFP function edge cases, `XSharp.VFP.UI` (`Form`, `FormSet`, `Grid`, `PageFrame`, menus, `CursorAdapter`, `WAIT WINDOW`, `INPUTBOX`, `GETPRINTER`, `PUTFILE`, `LOCFILE`, `ON KEY LABEL`), and VFP FRX report rendering. Always test against the installed X# release.

Two pragmatic migration strategies (grounded in `VFP Port - Getting Started.md`):
1. **Incremental / hybrid bridge (recommended for large production VFP9 apps)**: Build new business logic, HTTP/JSON clients, cryptography, and services as X# `.NET` class libraries and call them from your existing VFP9 app via COM or .NET bridge tools (e.g., `wwDotNetBridge` / `FoxBridge`), migrating standalone utilities and WinForms tools first.
2. **Full project conversion via `VFPXporter`**: Converts PJX/VCX/SCX/MNX/FRX projects into X# solutions (X# 3.1 adds `KeepFolderStructure`, per-library projects, `WITH`/`ENDWITH` expansion, `=<`/`=>` operator normalization, and DBC metadata injection). Treat exporter output as a baseline—review UI assets (`XSharp.VFP.UI` is a separate dependency from `XSharp.VFP`) and test every form, query, and report.

### VFP9 → X# porting traps to audit

- **Bracketed strings and dots** — In the tested FoxPro build with `ModernSyntax=false`, `#define GREET Hello` changes `[GREET]` to `[Hello]` and `o.GREET` to `o.Hello`. Use `"GREET"` to preserve the literal name. Check [preprocessor rules](preprocessor-and-commands.md#critical-preprocessor-syntax-traps) before replacing legacy macros.
- **No Rushmore query optimization yet**: `XSharp.RDD` does not yet implement VFP9 Rushmore optimization—unindexed `SET FILTER` / `LOCATE` scans over large tables will be linear. Use active index tags (`SET ORDER`, `SEEK`, `KEYMATCH()`, `DbSetScope`) or move heavy queries to SQL Server/SQLite/`XSharp.SQLRdd` (see [performance-and-optimization.md](performance-and-optimization.md)).
- **32-bit FLLs, ActiveX, and OLE controls**: VFP FLL libraries cannot run natively in .NET, and 32-bit in-process ActiveX/COM controls require `<PlatformTarget>x86</PlatformTarget>` on Windows (or modern .NET replacements).
- **`XSharp.VFP` object & `Collection` runtime semantics**:
  - `XSharp.VFP.Empty` (base of `Abstract` → `Custom` and `Collection`) implements `IDynamicProperties` / `IDynamicProperties2` with `[AllowLateBinding]`, supporting runtime `AddProperty()` (including array property syntax like `AddProperty("Items(3)")`) and `RemoveProperty()`.
  - In X# 3.1, `Custom:NewObject(...)` returns `NULL_OBJECT` and `Custom:RemoveObject(...)` returns `FALSE`—use top-level `CREATEOBJECT()` / `NEWOBJECT()` or `Custom:AddObject()` instead. Designer methods (`ResetToDefault`, `ReadExpression`, `WriteExpression`, `ReadMethod`, `SaveAsClass`, `WriteMethod`, `ShowWhatsThis`) are `[Obsolete]` unsupported stubs.
  - `Custom:DESTRUCTOR()` invokes `SELF:Destroy()` on the GC finalizer thread—call `Destroy()` explicitly when cleanup touches UI controls or deterministic handles.
  - `XSharp.VFP.Collection` enforces **all-keyed or all-unkeyed** items based on the first `Add()` call (mixing keyed and unkeyed items throws an exception). Keyed collections store items in a `SortedList<STRING, OBJECT>`, so `oBefore`/`oAfter` positioning applies only to unkeyed collections.
- **Verifying VFP9 equivalence**: Never infer VFP9 runtime parity from compilation alone. When investigating subtle SQL, null, ordering, or command differences against Visual FoxPro 9, record exact versions (`VERSION(5)`), error numbers, inputs, and optimizer states (`SET OPTIMIZE`). When a local X# reference checkout is available, see `docs/Porting/VFP Port - Getting Started.md`.

The compiler examples target X# 3.1.1 with matching XSharp.VFP assemblies. The cast comparison above checks compilation only. See the [fixture settings and build notes](source-evidence-index.md#compiler-build-and-dialect-checks) before applying these rules to another release.
