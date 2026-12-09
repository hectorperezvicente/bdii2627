# E3 BDII · Estructuras de almacenamiento (P3) — IES

Objective: deliver P3 for BDII (team BDII5, temática IES): one re-runnable SQL script with 4 B+ indexes, 1 index cluster over 2 tables, 2 materialized views, 8 Anexo-B analysis sheets, and the memoria PDF.
Branch: `trabajo`. Delivery strategy: `ask-on-risk` (line forecast way above 400; ask once for chain strategy only when publishing is requested).
Environment: Oracle 26ai container `oracle-26ai`, PDB `BDII`, schema `ALUMNO`; run SQL through `docker exec ... sqlplus`.

## Specs

Source: `entregas/E3/P3_Estructuras_de_almacenamiento.pdf` (V4.16 · 10/11/2026).

- S1 (minimum structures): "se deben desarrollar, como mínimo, 8 estructuras de almacenamiento" grouped as: "Cuatro índices B+ ... simple, compuesto, basado en funciones SQL/Oracle, y un escenario de consulta sólo-índice"; "Un clúster indexado que implique al menos a dos tablas, y analizado desde dos consultas distintas"; "Dos vistas materializadas (VM) COMPLETE ON DEMAND: una asociada una tabla únicamente, mientras que otra debe incluir al menos un JOIN y una función de agregación".
- S2 (8 sheets): "F-IND-01" simple index few-vs-many; "F-IND-02" composite, justify column order, test variant without first column; "F-IND-03" function-based index (UPPER/TRUNC), plans before/after for indexed expression vs direct column; "F-IND-04" index-only access, analyze ORDER BY and NULLs; "F-CLU-01" JOIN benefiting from clustering; "F-CLU-02" less favourable operation on same cluster; "F-VM-01" single-table aggregation vs ordinary view + full refresh; "F-VM-02" JOIN aggregation + GROUP BY + full refresh. Use Anexo B template.
- S3 (data): "Al menos una tabla de detalle utilizada en el análisis tendrá 10.000 filas." Preparation must be "repetible", respect P1 constraints, allow contrasts (few/many filter matches with percentages), keep cluster copies equivalent, and update statistics.
- S4 (mandatory evidence): Volumen, Distribución, Equivalencia (both directions), Repetición (same counts/aggregates after rebuild).
- S5 (indexes): 4 indexes excluding PK-supporting and cluster indexes; before/after plan, USER_INDEXES + USER_IND_COLUMNS, same results, maintenance/space assessment.
- S6 (cluster): "Conservar las tablas originales, almacenadas de forma convencional (heap), y copiar sus datos a las tablas del clúster"; cluster index before load; equivalent constraints; equivalence checks both directions; verify USER_CLUSTERS/USER_TABLES/USER_INDEXES/USER_CONSTRAINTS; repeat one valid P1 operation and one rejected by a constraint; restore data.
- S7 (materialized views): both "BUILD IMMEDIATE, REFRESH COMPLETE ON DEMAND y DISABLE QUERY REWRITE"; 5-step staleness/refresh test with COMMIT and restore; F-VM-01 also queries the ordinary view each step; F-VM-02 repeats with one change in each JOIN table; check USER_MVIEWS; justify workload saved, space, refresh cost/frequency, acceptable delay.
- S8 (script): "El script resultante de la práctica ... deberá reconstruir las tablas de P1 utilizadas y sus dependencias, cargar los datos y crear las nuevas estructuras de la P3. Deberá poder ejecutarse dos veces consecutivas, sin limpieza manual intermedia." Blocks: Preparación, Datos, Índices, Clúster, Vistas materializadas, Cierre.
- S9 (deliverables): "P3_CODEQUIPO_TEMATICA.pdf", "P3_CODEQUIPO_TEMATICA.sql", "P3_CODEQUIPO_TEMATICA.zip" with memoria, script, logs of both runs and expected-error tests. Team: BDII5, temática IES → `P3_BDII5_IES.*`.
- S10 (error tests): "las pruebas que deban fallar, a propósito, deberán ejecutarse fuera del recorrido principal", record expected/obtained error and restore data.
- S11 (limits): no artificial columns to force improvement; script limited to practice objects, no passwords, no user creation, no admin grants, no global config changes, no deleting foreign objects.
- S12 (memoria): P1 format, 4 members, EER fragment + schema, operations/data, 8 sheets, final decisions, execution instructions.
- S13 (workload realism): operations on P1 with need, expected result, SQL, parameters, tables, frequency and peak; include inserts/updates/deletes affecting structures and VM refreshes.

## Tasks

- T1 · S3/S8/S11 · P1 rebuild + repeatable expanded load (EVALUA >= 10k) + distribution evidence + stats · route: inline · status: done · commit: 17be163
- T2 · S2/S5 · F-IND-01 simple index (few vs many parameter) · route: inline · status: done
- T3 · S2/S5 · F-IND-02 composite index + no-first-column variant · route: inline · status: done
- T4 · S2/S5 · F-IND-03 UPPER function index, before/after both queries · route: inline · status: done
- T5 · S2/S5 · F-IND-04 index-only query, ORDER BY, NULLs · route: inline · status: done
- T6 · S2/S6 · Cluster over 2 tables, heap copies, equivalence, F-CLU-01 + F-CLU-02, constraint tests · route: inline · status: done
- T7 · S2/S7 · MV1 (1 table + ordinary view) and MV2 (JOIN + GROUP BY), 5-step tests, USER_MVIEWS · route: inline · status: done
- T8 · S8/S10 · Closure checks, double run, logs, separate expected-error script · route: inline · status: done
- T9 · S1/S2/S9/S12 · Memoria PDF (8 Anexo-B sheets) + ZIP · route: inline · status: done · PDF: entregas/E3/P3_BDII5_IES.pdf (18 pp), ZIP: P3_BDII5_IES.zip

## Log

- L1 (2026-12-08, user, verbatim): "continuemos con la entrega 3 de bdii que se nos habia cortado por un error"
- L2 (session recovery): previous session only reached analysis (Engram obs #4, topic `course/bdii-e3-scope`); no feature document, no SQL, no P3 objects in ALUMNO (22 P1 tables, EVALUA=15000 rows already present from earlier work). Oracle container `oracle-26ai` healthy; `ORACLE_PASSWORD` is in the container env and sqlplus lives in the image.
- L3 (design decisions, assumptions): reuse P1 `IES.sql` DDL; author a fresh deterministic load in the P3 script (the lost session's generator is unrecoverable); structures: simple index EVALUA(ID_GRUPO), composite EVALUA(COD_ASIGNATURA, NOTA_FINAL), function index ALUMNO(UPPER(APELLIDOS)), covering EVALUA(ID_GRUPO, NOTA_FINAL); cluster key DNI_ALUMNO over MATRICULA + EVALUA copies (both PKs already lead with DNI_ALUMNO); MV1 = EVALUA aggregation by group/assignment, MV2 = ALUMNO JOIN EVALUA aggregation. Assumption: no new columns anywhere.
- L4 (implementation, 2026-12-08): full script built and run twice consecutively as ALUMNO in the oracle-26ai container. Final counts: ALUMNO 1503, MATRICULA 3004, IMPARTE 1204, EVALUA 30003. Plans: IND-01 few rows uses the simple index (cost 68 -> 1); IND-02 equality+range uses the composite (68 -> 2); IND-03 function index not used for the table access (small table) but used for the covered expression query (cost 1); IND-04 covering index removes table access and sort (69 -> 2); cluster join 26 -> 4, cluster by-group query 5 -> 28; MV1 diffs 0-2-0-2-0, MV2 changes detected and refreshed. Both run logs identical except SYS_C constraint names. Expected-error script shows all 7 captured errors.
- L5 (delivery): P3_BDII5_IES.pdf (memoria, 18 pp), P3_BDII5_IES.sql, two run logs and P3_BDII5_IES_pruebas_error.sql committed in 17be163; ZIP assembled. Risk: none (new files only; the script rebuilds the disposable course schema).
- Next step: none pending for E3; publishing (push/PR) remains a user decision.
- L6 (corrección de L3): el índice simple final es EVALUA(NSS_PROFESOR) (no ID_GRUPO); el contraste pocas/muchas usa un profesor semilla (2 filas) frente a uno masivo (1.500).
- L7 (2026-12-09, re-ejecución del script revisado según `entregas/E3/Cosasquehacer.txt`): dos pasadas seguidas de `P3_BDII5_IES.sql` + `P3_BDII5_IES_pruebas_error.sql` como ALUMNO en oracle-26ai/BDII; logs en `entregas/E3/P3_BDII5_IES_ejecucion_{1,2}.log` y `P3_BDII5_IES_pruebas_error.log`. Todas las comprobaciones «Esperado: …» numéricas coinciden (conteos 1503/3004/30003…, huellas, medias VM 4,96/5, sumas 14736,66/14737,66) y ejec1≡ejec2 salvo SYS_C, horas y 2 líneas (cuota BYTES de ALUMNO_DATA y bloques PK_MATRICULA 32→24). Dos defectos a corregir por el autor del script: (1) ORA-00937 en ambas pasadas principales en la estimación `bytes_por_clave` (script ~L1216: SUM con subquery escalar divisor en consulta de grupo único; variante cross-join de subconsultas derivadas verificada en caliente: 966); (2) prueba 4 de errores sin línea esperado/obtenido: ORA-06502 porque `v_error VARCHAR2(300)` no admite el SQLERRM con detalle ORA-03301 (el error ORA-00001/PK_EVALUA subyacente sí es el esperado). Pruebas 1,2,3,5,6,7,8 OK y datos finales intactos (30003/30003/3004/123, nota 0,21). Pendiente humano: cabecera del borrador «2025-2026» con FECHA 09/12/2026 frente a «Curso 2026/2027» de la memoria anterior.
