# Generate a fresh embedded SQL reference for review with the local VFP 9 oracle.
[CmdletBinding()]
param(
    [switch]$Dml,
    [string]$OutputPath = (Join-Path $env:TEMP ("VFP9-SQL-" + [guid]::NewGuid().ToString('N') + ".tsv"))
)
$ErrorActionPreference = 'Stop'

$header = @"
LPARAMETERS tcOutput
IF CPCURRENT() <> 1252
    ERROR "The reference data requires code page 1252."
ENDIF
SET SAFETY OFF
SET DELETED ON
SET EXACT OFF
SET ENGINEBEHAVIOR 90
"@

if ($Dml) {
    $expected = 57
    $program = @"
LOCAL scenario, action, stmt, resultText, n, src, dest, predicate, assignment
=STRTOFILE(VERSION()+CHR(13)+CHR(10),tcOutput)
LOCAL cases[28], j
=ALINES(cases,"duplicate,miss,emptySource,emptyTarget,deleted,indexed,alias,multi,self,bof,eof,residual,"+;
    "scan,scanMiss,scanEmpty,scanDeleted,scanFilter,scanBof,scanEof,scanExists,"+;
    "idxHit,idxMiss,idxBof,idxEof,idxResidual,idxReject,idxDeleted,idxKey",1,",")
FOR j = 1 TO ALEN(cases)
    scenario = cases[j]
    FOR action = 1 TO 2
        CREATE CURSOR destrows (id I, qty I)
        IF scenario <> "emptyTarget" AND scenario <> "scanEmpty"
            INSERT INTO destrows VALUES (1,0)
            INSERT INTO destrows VALUES (2,IIF(scenario=="idxResidual",5,0))
            INSERT INTO destrows VALUES (3,0)
            IF scenario == "idxDeleted"
                GO 2
            ENDIF
            IF INLIST(scenario,"deleted","scanDeleted","idxDeleted")
                DELETE
            ENDIF
            IF scenario == "idxBof"
                INDEX ON id TAG byid
            ELSE
                IF scenario == "indexed" OR LEFT(scenario,3) == "idx"
                    INDEX ON id TAG byid DESCENDING
                ENDIF
            ENDIF
            GO 1
            DO CASE
            CASE INLIST(scenario,"scanBof","idxBof")
                GO TOP
                SKIP -1
            CASE INLIST(scenario,"scanEof","idxEof")
                GO BOTTOM
                SKIP
            CASE scenario == "scanFilter"
                SET FILTER TO id = 1
            ENDCASE
        ENDIF
        CREATE CURSOR extras (id I)
        INSERT INTO extras VALUES (2)
        INSERT INTO extras VALUES (4)
        GO 2
        CREATE CURSOR srcrows (id I, delta I)
        IF scenario <> "emptySource"
            INSERT INTO srcrows VALUES (2,5)
            INSERT INTO srcrows VALUES (2,9)
            INSERT INTO srcrows VALUES (4,3)
            GO 2
            DO CASE
            CASE scenario == "bof"
                GO TOP
                SKIP -1
            CASE scenario == "eof"
                GO BOTTOM
                SKIP
            CASE scenario == "indexed"
                INDEX ON delta TAG bydelta DESCENDING
                GO 3
                SELECT destrows
            ENDCASE
        ENDIF
        dest = "destrows"
        src = "srcrows s"
        predicate = "destrows.id = s.id"
        assignment = "s.delta"
        DO CASE
        CASE scenario == "alias"
            dest = "d"
            src = "srcrows s, destrows d"
            predicate = "d.id = s.id"
        CASE scenario == "self"
            dest = "d"
            src = "destrows d, destrows s"
            predicate = "d.id = s.id + 1 AND d.id = 2"
            assignment = "s.id"
        CASE scenario == "multi"
            src = "srcrows s, extras e"
            predicate = predicate + " AND s.id = e.id"
        CASE scenario == "miss"
            predicate = predicate + " AND destrows.id = 8"
        CASE scenario == "residual"
            predicate = predicate + " AND s.delta > 5"
        ENDCASE
        stmt = IIF(action=1,"UPDATE "+dest+" SET qty = "+assignment,"DELETE "+dest)+" FROM "+src+" WHERE "+predicate
        IF LEFT(scenario,4) == "scan" OR LEFT(scenario,3) == "idx"
            predicate = "id = 2"
            assignment = "qty = qty + 10"
            DO CASE
            CASE INLIST(scenario,"scanMiss","idxMiss","idxBof","idxEof")
                predicate = "id = 9"
            CASE scenario == "scanExists"
                predicate = "EXISTS (SELECT id FROM extras e WHERE e.id = destrows.id)"
            CASE scenario == "idxResidual"
                predicate = "id <= 2 AND qty = 0"
            CASE scenario == "idxReject"
                predicate = "id <= 2 AND qty = 99"
            CASE scenario == "idxKey"
                predicate = "id <= 2"
                assignment = "id = id + 10"
            ENDCASE
            stmt = IIF(action=1,"UPDATE destrows SET "+assignment,"DELETE FROM destrows")+" WHERE "+predicate
        ENDIF
        &stmt
        resultText = TRANSFORM(_TALLY)+"|"+ALIAS()+"|"+areaState("destrows")+"|"+areaState("srcrows")+"|"+areaState("extras")
        SELECT destrows
        FOR n = 1 TO RECCOUNT()
            GO n
            resultText = resultText+"|"+TRANSFORM(IIF(scenario=="idxKey",destrows.id,destrows.qty))+IIF(DELETED(),"D","")
        ENDFOR
        =STRTOFILE(scenario+CHR(9)+stmt+CHR(9)+resultText+CHR(13)+CHR(10),tcOutput,1)
        USE IN destrows
        USE IN srcrows
        USE IN extras
    ENDFOR
ENDFOR
RETURN

FUNCTION areaState(tcAlias)
RETURN TRANSFORM(RECNO(tcAlias))+IIF(BOF(tcAlias),"B","")+IIF(EOF(tcAlias),"E","")
"@
} else {
    $expected = 104
    $queries = @(
        'select sum(cashval+cashval) as val from samples'
        'select avg(cashval+cashval) as val from samples'
        'select sum(cashval*id) as val from samples'
        'select sum(id+id) as val from samples'
        'select avg(id+id) as val from samples'
        'select sum(amount*id) as val from samples'
        'select sum(amount+amount) as val from samples'
        'select sum(1) as val from samples'
        'select avg(1) as val from samples'
        'select sum(amt) as val from precisionrows'
        'select avg(amt) as val from precisionrows'
        'select avg(price) as val from precisionrows where id<3'
        'select avg(price) as val from precisionrows where id>3'
        'select avg(id)+0.0 as val from precisionrows where id<3'
        'select avg(id) as val from precisionrows where id<3'
        'select sum(price) as val from precisionrows'
        'select avg(distinct price) as val from precisionrows'
        'select round(amount,0) as val from samples order by id'
        'select round(amount,2) as val from samples order by id'
        'select sum(amount+id) as val from samples'
        'select avg(amount+id) as val from samples'
        'select id from samples where txt = "AB" order by id'
        'select id from samples where txt == "AB" order by id'
        'select id from samples where txt = "ab" order by id'
        'select id from samples where txt = chr(233) order by id'
        'select id from samples where txt > "AB" order by id'
        'select distinct txt from samples order by txt'
        'select count(*) as val from samples group by txt order by val'
        'select a.id as val from samples a join samples b on a.txt=b.txt order by val'
        'select round(amount,1) as val from samples order by id'
        'select amount+id as val from samples order by id'
        'select cashval+cashval as val from samples order by id'
        'select cast(amount as i) as val from samples order by id'
        'select cast(amount as i not null) as val from samples order by id'
        'select id from samples where amount is null'
        'select avg(id) as val from samples where id<3'
        'select sum(distinct amount) as val from samples'
        'select 1/0 as val from samples where id=1'
        'select cast(2147483648 as i) as val from samples where id=1'
        'select cast(amount as b(4)) as val from samples order by id'
        'select cast(amount as f(10,2)) as val from samples order by id'
        'select sum(amount) as val from samples group by txt having count(*)>1'
        'select avg(amount) as val from samples where id>3'
        'select sum(whole) as val from samples'
        'select avg(whole) as val from samples where id<3'
        'select sum(realval) as val from samples'
        'select avg(realval) as val from samples'
        'select avg(dblval) as val from samples'
        'select sum(dblval) as val from samples'
        'select id from samples where txt <> "ABC" order by id'
        'select id from samples where txt <= "AB" order by id'
    )
    foreach ($expr in 'sum(amount)','avg(amount)','sum(cashval)','avg(cashval)','min(amount)','max(amount)','count(amount)','count(*)','sum(id)','avg(id)') {
        foreach ($filter in '', ' where id<0', ' where amount is null') {
            $queries += "select $expr as val from samples$filter"
        }
    }
    $program = @"
SET COLLATE TO "MACHINE"
CREATE CURSOR precisionrows (id I, amt N(20,4), price Y)
INSERT INTO precisionrows VALUES (1,90000000000000.0000,1.0000)
INSERT INTO precisionrows VALUES (2,0.0010,1.0001)
INSERT INTO precisionrows VALUES (3,-90000000000000.0000,0)
INSERT INTO precisionrows VALUES (4,0,-1.0000)
INSERT INTO precisionrows VALUES (5,0,-1.0001)
CREATE CURSOR samples (id I, txt C(4), amount N(10,2) NULL, cashval Y NULL, whole N(6), realval F(10,2), dblval B(4))
INSERT INTO samples VALUES (1,"AB",1.25,1.2345,1,1.25,1.125)
INSERT INTO samples VALUES (2,"ABC",-1.25,-1.2345,2,2.25,2.125)
INSERT INTO samples VALUES (3,"ab",.NULL.,.NULL.,3,3.25,3.125)
INSERT INTO samples VALUES (4,"AB ",2.55,0.0001,4,4.25,4.125)
INSERT INTO samples VALUES (5,CHR(233),0.01,0.0002,5,5.25,5.125)
=STRTOFILE("v2 "+VERSION()+" CP"+TRANSFORM(CPCURRENT())+" ENGINE90 EXACT OFF"+CHR(13)+CHR(10),tcOutput)
LOCAL ARRAY meta[1]
LOCAL stmt, resultText, valueType, cell, caught, tallyValue
"@
    foreach ($mode in 'OFF','ON','GENERAL') {
        $ansi = if ($mode -eq 'ON') {'ON'} else {'OFF'}
        $collation = if ($mode -eq 'GENERAL') {'GENERAL'} else {'MACHINE'}
        foreach ($query in $queries) {
            if ($mode -ne 'OFF' -and !$query.Contains('txt')) {continue}
            $program += @"

SET COLLATE TO "$collation"
SET ANSI $ansi
SELECT samples
GO TOP
stmt = '$query into cursor actual readwrite'
TRY
    &stmt
    tallyValue = _TALLY
    =AFIELDS(meta)
    resultText = TRANSFORM(tallyValue)+"|"+meta[1,2]+":"+TRANSFORM(meta[1,3])+":"+TRANSFORM(meta[1,4])
    SCAN
        cell = EVALUATE(FIELD(1))
        valueType = VARTYPE(cell)
        DO CASE
        CASE ISNULL(cell)
            resultText = resultText+"|NULL"
        CASE valueType = "C"
            resultText = resultText+"|"+STRCONV(cell,15)
        OTHERWISE
            resultText = resultText+"|"+ALLTRIM(STR(cell,30,12))
        ENDCASE
    ENDSCAN
CATCH TO caught
    resultText = "ERR"+TRANSFORM(caught.ErrorNo)
ENDTRY
IF USED("actual")
    USE IN actual
ENDIF
=STRTOFILE("$mode"+CHR(9)+stmt+CHR(9)+resultText+CHR(13)+CHR(10),tcOutput,1)

"@
        }
    }
    $program += "USE IN samples`r`nUSE IN precisionrows"
}

$source = $header + "`r`n" + $program
& (Join-Path $PSScriptRoot 'run-vfp9-oracle.ps1') -ProgramText $source -OutputPath $OutputPath | Out-Null
if ([IO.File]::ReadAllLines($OutputPath).Length -ne $expected) {
    throw "Incomplete VFP reference at $OutputPath"
}
