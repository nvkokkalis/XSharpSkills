# X# compiler options by example

Look up project properties, permitted dialects and source overrides in the [option catalog](compiler-options.md). To reproduce a comparison, hold the framework, dialect, references and all other switches fixed. Change just the indicated switch. Check both the diagnostics and the result.

The VO comparisons below use X# 3.1.1.0 Release on Windows with .NET Framework 4.x and the 3.1.1.0 runtime assemblies, standard headers, `AZ=false` and other compatibility switches off unless noted. Table cells contain independent fragments. Use a typed `FUNCTION Start() AS VOID` for statements and place declarations outside it. See [verification notes](source-evidence-index.md#compiler-option-verification) for the other test configurations.

## Calls, indexing and lookup

- **NamedArgs** — With locals `a` and `b` initialized to zero, `Encode(b := 2, a := 1)` for `Encode(a,b)` returning `10*a+b` produced `21` and changed both locals with the switch off. With it on, the result was `12`, both locals stayed zero and `XS9054` flagged the ambiguity. See the [complete call example](expressions-and-calls.md#parameters-arguments-and-local-functions).
- **AZ** — For `VAR items := <INT>{99,77}`, `items[1]` reads `99` with `AZ=false` and `77` with `AZ=true`. `items[__ARRAYBASE__]` reads `99` either way. Check string, list and xBase API indexing separately.
- **AllowDot** — In Core with `VAR s := "abc"`, `s.Length` gave `XS0118` with dots off and `3` with dots on. The unformatted interpolation `i"{s:Length}"` produced `3` with dots off but `abc` with dots on. Use a local or an [explicit format](basics.md).
- **ModernSyntax** — In VO, `LOCAL s := [abc] AS STRING` yields `"abc"` with the switch off and `XS9002` with it on. Use double quotes for portable literals. Review `&&` and whole-line `*` comments before changing modes.
- **AllowOldStyleAssignments** — After `LOCAL n := 1 AS INT`, a separate statement `n = 2` gave `XS9065` with the switch off and assigned `2` with it on. Use `:=` for assignment.
- **CS** — Given `LOCAL Count := 1 AS INT`, reading `count` worked with `/cs-` and gave `XS0103` with `/cs+`. The case rules for defines belong to `VO8`.
- **InitLocals** — In VO, reading `LOCAL n AS INT` before assignment produced `XS0165` with the switch off and no warning with it on. Both runs printed zero. Initialize explicitly when the value matters.

### Virtual dispatch

With VO, `VO3=false` and an unmarked derived method, `EnforceOverride` changed which method a base-typed variable called.

```xsharp
FUNCTION Start() AS VOID
    LOCAL b := Child{} AS Parent
    Console.WriteLine(b:Ping())
    RETURN

CLASS Parent
    VIRTUAL METHOD Ping() AS INT
        RETURN 1
END CLASS

CLASS Child INHERIT Parent
    METHOD Ping() AS INT
        RETURN 2
END CLASS
```

`/enforceoverride-` printed `2`. `/enforceoverride+` reported `XS0114` and printed `1`. Declare `OVERRIDE` for polymorphism or `NEW` for intentional hiding. Test through the base type when migrating.

## VO declarations and dispatch

| Switch | Minimal comparison | Off | On |
|---|---|---|---|
| `VO1` | Class `Box` with just `METHOD Init(n AS INT) AS VOID` and a bare `RETURN` | Implicit parameterless constructor | One-argument constructor. Also review `Axit` finalization. |
| `VO2` | `Object.ReferenceEquals(NULL_STRING, String.Empty)` | False | True |
| `VO3` | Ordinary `METHOD Ping() AS VOID` in `Box`. Inspect `TYPEOF(Box):GetMethod("Ping"):IsVirtual` | False | True |
| `VO5` | `FUNCTION CountIt() AS INT` returning `PCount()`, called as `CountIt(5)` | `XS9010` on `PCount()` | Returns 1. The implicit convention excludes the entry point and explicit `STRICT` routines. |
| `VO6` | `PUBLIC p AS DataItem PTR` in a class, with `STRUCTURE DataItem` and `/unsafe+`. Inspect the field type. | `DataItem*` | `System.IntPtr`. Check field metadata before assuming typed pointer operations. |
| `VO7` | `Bump(@n)` where `Bump(x REF INT)` increments its argument and `n` starts at 1 | `XS0214` and `XS1620` | `n` becomes 2. Prefer `Bump(REF n)` for explicit intent. |
| `VO9` | `FUNCTION Missing() AS INT` with only `NOP` in its body | `XS0161` | `XS9025` and result 0. Check each return path. |
| `VO15` | `LOCAL u` followed by `u := 12` | `XS1031` | A `USUAL` local accepts 12. Untyped parameter lists can also affect the calling convention. |
| `VO16` | A parent with `CONSTRUCTOR(x) CLIPPER` storing `(INT)x` in a public field. Child has no constructor. Call `Child{42}`. | `XS1729` | Generated constructor forwards the argument. Child field reads 42. |

### VO8 and conditional compilation

Test name matching and truth separately. With `#define LEVEL 42`, `#ifdef level` selects the false branch under `/vo8-` and the true branch under `/vo8+`. With `#define LEVEL 0`, `#ifdef LEVEL` selects the true branch under `/vo8-` and the false branch under `/vo8+`. Do not extrapolate to [built-in option macros](preprocessor-and-commands.md#critical-preprocessor-syntax-traps).

## VO arithmetic, comparisons and recovery

| Switch | Inputs | Off | On |
|---|---|---|---|
| `VO4` | `LOCAL n := 42 AS INT` then `LOCAL u := n AS DWORD` | `XS0266` | `42` with `XS9021`. Test negative inputs separately. |
| `VO10` | `LOCAL ok := TRUE AS LOGIC` then `VAR v := IIF(ok, 42, "no")` | `XS0173` | `v:ToString()` returns `"42"`. Also test the other branch. |
| `VO11` | With **`VO4=true`**, assign `LOCAL n := 3.75 AS REAL8` to `LOCAL i := n AS INT` | `3` with `XS9020` | `4` with `XS9020`. With `VO4=false` the implicit assignment failed with `XS0266` in both modes. |
| `VO12` | `a` and `b` are `INT` locals holding 5 and 2. Read `LOCAL r := a / b AS REAL8`. | `2` | `2.5` |
| `VO13` | Set invariant current culture and `SetCollation("Ordinal")`. Compare string locals containing `"Z"` and `"a"` using `<`. | False, using .NET culture ordering | True, using runtime ordinal collation |
| `VO14` | `VAR v := 1.25` then inspect `v:GetType():FullName` | `System.Double` | `XSharp.__Float` |

**VO13 and equality.** In a separate VO test, `SetExact(FALSE)` made `"ABC" = "A"` true under **both** settings. Use `==` for exact string equality. Save and restore culture and runtime settings when testing within a larger process.

**VO17 and recovery.** Run this fragment in a VO routine with the runtime referenced.

```xsharp
LOCAL v AS USUAL
BEGIN SEQUENCE
    BREAK 42
RECOVER USING v
    Console.WriteLine(v:ToString())
END SEQUENCE
```

Both settings printed `42`. The difference is visible on the exception path. With `/vo17+` the generated recovery code can call `_SequenceError` for an ordinary exception, which invokes the runtime error block. With `/vo17-` it can supply the exception directly. Test the application's actual error block before changing this setting.

## Dynamic variables and late binding

- **LB** — In VO, `LOCAL s := "abc" AS OBJECT` followed by `s:Length:ToString()` gave `XS1061` with `/lb-` and `"3"` with `/lb+`. Test missing members at runtime as well. A concrete `STRING` declaration avoids this lookup.
- **MemVar** — In VO, `PRIVATE tempN` followed by `tempN := 42` gave `XS9002` with `/memvar-` and worked with `/memvar+`. Read it in a called routine declaring `MEMVAR tempN` to test dynamic scope.
- **Undeclared** — Keep `/memvar+` and remove the declaration. Assigning to `tempN` gave `XS0103` with `/undeclared-`. With `/undeclared+` the program printed `42` with warning `XS9073`. Check for misspellings before enabling this fallback.

## FoxPro and Xbase++ comparisons

| Option | Test and observation |
|---|---|
| `FOX1` | `DEFINE CLASS Demo` without a base produces `XS9231` with either switch on the checked compiler. Use `DEFINE CLASS Demo AS Custom` with `USING XSharp.VFP`. |
| `FOX2` | In FoxPro, `LOCAL nums[2] AS INT` reported `System.Int32` for `nums:GetType():FullName` with `/fox2-` and `XSharp.__FoxArray` with `/fox2+`. `LOCAL DIM ids[2] AS INT` produced `System.Int32[]` in both runs. |
| `FOX3` | With dots, late binding and memory variables enabled, a typed `LOCAL curDemo AS Thing` and an open `curDemo` cursor both supplied `cInfo`. `curDemo.cInfo` gave the property with `/fox3-` and the field with `/fox3+`. A `VAR` local with a known property gave the property in both runs. See [name resolution](foxpro-vfp.md#resolving-names-and-casts). |
| `XPP1` | For XPP `CLASS Person` with an `EXPORTED:` field and no explicit base, `TYPEOF(Person):BaseType:FullName` changed from `System.Object` to `XSharp.XPP.Abstract`. Review inherited members before enabling it. |

The FoxPro array and cursor comparisons used .NET 8 with 3.1.1.0 runtime assemblies. The base-clause check and XPP reflection test used the .NET Framework compiler. These are X# results, independent of the behavior of legacy products.
