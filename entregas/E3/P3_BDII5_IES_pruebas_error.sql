-- ============================================================================
-- BDII · Práctica 3 · Pruebas de error esperado (fuera del recorrido principal)
-- Ejecutar DESPUÉS de P3_BDII5_IES.sql, como ALUMNO, guardando la salida:
--   SPOOL P3_BDII5_IES_pruebas_error.log  ->  este script  ->  SPOOL OFF
--
-- Cada bloque provoca a propósito una violación de restricción, captura el
-- error y muestra el esperado frente al obtenido. No se confirma ningún
-- cambio: toda transacción abierta se deshace con ROLLBACK.
-- Las pruebas 6 y 7 son las operaciones sobre las copias del clúster que deben
-- rechazarse (apartado 5 del enunciado); la 8 comprueba que ROLLBACK deshace
-- también un cambio válido previo. Al final se comprueba que los datos siguen igual.
-- ============================================================================

SET SERVEROUTPUT ON;
SET AUTOCOMMIT OFF;
SET DEFINE OFF;
SET FEEDBACK OFF;

PROMPT ==================== PRUEBAS DE ERROR ESPERADO ====================

-- 1. FK EVALUA -> MATRICULA: alumno inexistente
DECLARE
    v_error VARCHAR2(4000);   -- SQLERRM puede incluir varias líneas de detalle
BEGIN
    INSERT INTO EVALUA (DNI_ALUMNO, COD_ASIGNATURA, NSS_PROFESOR, ID_GRUPO,
                        CONVOCATORIA, NOTA_FINAL)
    VALUES ('99999999Z', 'AS01', '900000000001', 'G01', 'ORDINARIA', 5.00);
    DBMS_OUTPUT.PUT_LINE('1. INESPERADO: la inserción fue aceptada');
    ROLLBACK;
EXCEPTION
    WHEN OTHERS THEN
        v_error := SQLERRM;
        DBMS_OUTPUT.PUT_LINE('1. Esperado ORA-02291 (FK_EVALUA_MATRICULA) · obtenido: ' || v_error);
        ROLLBACK;
END;
/

-- 2. CHECK de nota: NOTA_FINAL fuera de 0..10 (modificación de una fila)
DECLARE
    v_error VARCHAR2(4000);   -- SQLERRM puede incluir varias líneas de detalle
BEGIN
    UPDATE EVALUA SET NOTA_FINAL = 11
    WHERE DNI_ALUMNO = '80000001Q' AND COD_ASIGNATURA = 'AS01' AND ID_GRUPO = 'G01';
    DBMS_OUTPUT.PUT_LINE('2. INESPERADO: la modificación fue aceptada');
    ROLLBACK;
EXCEPTION
    WHEN OTHERS THEN
        v_error := SQLERRM;
        DBMS_OUTPUT.PUT_LINE('2. Esperado ORA-02290 (CK_EVALUA_NOTA) · obtenido: ' || v_error);
        ROLLBACK;
END;
/

-- 3. CHECK de convocatoria: valor no permitido (modificación de una fila)
DECLARE
    v_error VARCHAR2(4000);   -- SQLERRM puede incluir varias líneas de detalle
BEGIN
    UPDATE EVALUA SET CONVOCATORIA = 'DICIEMBRE'
    WHERE DNI_ALUMNO = '80000001Q' AND COD_ASIGNATURA = 'AS01' AND ID_GRUPO = 'G01';
    DBMS_OUTPUT.PUT_LINE('3. INESPERADO: la modificación fue aceptada');
    ROLLBACK;
EXCEPTION
    WHEN OTHERS THEN
        v_error := SQLERRM;
        DBMS_OUTPUT.PUT_LINE('3. Esperado ORA-02290 (CK_EVALUA_CONVOCATORIA) · obtenido: ' || v_error);
        ROLLBACK;
END;
/

-- 4. PK duplicada en EVALUA
DECLARE
    v_error VARCHAR2(4000);   -- SQLERRM puede incluir varias líneas de detalle
BEGIN
    INSERT INTO EVALUA (DNI_ALUMNO, COD_ASIGNATURA, NSS_PROFESOR, ID_GRUPO,
                        CONVOCATORIA, NOTA_FINAL)
    SELECT DNI_ALUMNO, COD_ASIGNATURA, NSS_PROFESOR, ID_GRUPO,
           'ORDINARIA', NOTA_FINAL
    FROM EVALUA
    WHERE ROWNUM = 1;
    DBMS_OUTPUT.PUT_LINE('4. INESPERADO: la inserción fue aceptada');
    ROLLBACK;
EXCEPTION
    WHEN OTHERS THEN
        v_error := SQLERRM;
        DBMS_OUTPUT.PUT_LINE('4. Esperado ORA-00001 (PK_EVALUA) · obtenido: ' || v_error);
        ROLLBACK;
END;
/

-- 5. CHECK de formato de curso en GRUPO
DECLARE
    v_error VARCHAR2(4000);   -- SQLERRM puede incluir varias líneas de detalle
BEGIN
    INSERT INTO GRUPO (ID_GRUPO, CURSO_ACADEMICO) VALUES ('X01', '2025-2026');
    DBMS_OUTPUT.PUT_LINE('5. INESPERADO: la inserción fue aceptada');
    ROLLBACK;
EXCEPTION
    WHEN OTHERS THEN
        v_error := SQLERRM;
        DBMS_OUTPUT.PUT_LINE('5. Esperado ORA-02290 (CK_GRUPO_CURSO) · obtenido: ' || v_error);
        ROLLBACK;
END;
/

-- 6. FK entre las tablas copiadas del clúster (si existe la copia)
DECLARE
    v_error VARCHAR2(4000);   -- SQLERRM puede incluir varias líneas de detalle
    v_existe NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_existe FROM USER_TABLES WHERE TABLE_NAME = 'EVALUA_CLU';
    IF v_existe = 0 THEN
        DBMS_OUTPUT.PUT_LINE('6. OMITIDA: no existe EVALUA_CLU (ejecutar antes el script principal)');
    ELSE
        EXECUTE IMMEDIATE 'INSERT INTO EVALUA_CLU VALUES (''99999999Z'', ''AS01'', ''900000000001'', ''G01'', ''ORDINARIA'', 5.00)';
        DBMS_OUTPUT.PUT_LINE('6. INESPERADO: la inserción fue aceptada');
        ROLLBACK;
    END IF;
EXCEPTION
    WHEN OTHERS THEN
        v_error := SQLERRM;
        DBMS_OUTPUT.PUT_LINE('6. Esperado ORA-02291 (FK_EVALUA_CLU_MATRICULA) · obtenido: ' || v_error);
        ROLLBACK;
END;
/

-- 7. UNIQUE en la copia MATRICULA_CLU: segundo grupo para el mismo alumno y curso
--    (80000001Q ya está en G01 en 2025/2026; G02 es del mismo curso)
DECLARE
    v_error VARCHAR2(4000);   -- SQLERRM puede incluir varias líneas de detalle
    v_existe NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_existe FROM USER_TABLES WHERE TABLE_NAME = 'MATRICULA_CLU';
    IF v_existe = 0 THEN
        DBMS_OUTPUT.PUT_LINE('7. OMITIDA: no existe MATRICULA_CLU (ejecutar antes el script principal)');
    ELSE
        EXECUTE IMMEDIATE 'INSERT INTO MATRICULA_CLU VALUES (''80000001Q'', ''G02'', ''2025/2026'')';
        DBMS_OUTPUT.PUT_LINE('7. INESPERADO: la inserción fue aceptada');
        ROLLBACK;
    END IF;
EXCEPTION
    WHEN OTHERS THEN
        v_error := SQLERRM;
        DBMS_OUTPUT.PUT_LINE('7. Esperado ORA-00001 (UQ_MATRICULA_CLU_ALUMNO_CURSO) · obtenido: ' || v_error);
        ROLLBACK;
END;
/

-- 8. Cambio válido seguido de un cambio inválido: se restaura con ROLLBACK
DECLARE
    v_error VARCHAR2(4000);   -- SQLERRM puede incluir varias líneas de detalle
    v_antes NUMBER;
    v_despues NUMBER;
BEGIN
    SELECT NOTA_FINAL INTO v_antes FROM EVALUA
    WHERE DNI_ALUMNO = '80000001Q' AND COD_ASIGNATURA = 'AS01' AND ID_GRUPO = 'G01';
    UPDATE EVALUA SET NOTA_FINAL = NOTA_FINAL + 1
    WHERE DNI_ALUMNO = '80000001Q' AND COD_ASIGNATURA = 'AS01' AND ID_GRUPO = 'G01';
    UPDATE EVALUA SET NOTA_FINAL = 20
    WHERE DNI_ALUMNO = '80000001Q' AND COD_ASIGNATURA = 'AS01' AND ID_GRUPO = 'G01';
    DBMS_OUTPUT.PUT_LINE('8. INESPERADO: el cambio inválido fue aceptado');
    ROLLBACK;
EXCEPTION
    WHEN OTHERS THEN
        v_error := SQLERRM;
        ROLLBACK;
        SELECT NOTA_FINAL INTO v_despues FROM EVALUA
        WHERE DNI_ALUMNO = '80000001Q' AND COD_ASIGNATURA = 'AS01' AND ID_GRUPO = 'G01';
        DBMS_OUTPUT.PUT_LINE('8. Esperado ORA-02290 (CK_EVALUA_NOTA) · obtenido: ' || v_error);
        DBMS_OUTPUT.PUT_LINE('   nota antes = ' || v_antes || ' · nota tras ROLLBACK = ' || v_despues);
END;
/

PROMPT --- datos sin cambios tras las pruebas
PROMPT Esperado: EVALUA 30003, EVALUA_CLU 30003, MATRICULA_CLU 3004, GRUPO 123 y nota de control 0,21
SELECT (SELECT COUNT(*) FROM EVALUA) evalua,
       (SELECT COUNT(*) FROM EVALUA_CLU) evalua_clu,
       (SELECT COUNT(*) FROM MATRICULA_CLU) matricula_clu,
       (SELECT COUNT(*) FROM GRUPO) grupo,
       (SELECT NOTA_FINAL FROM EVALUA
        WHERE DNI_ALUMNO = '80000001Q' AND COD_ASIGNATURA = 'AS01' AND ID_GRUPO = 'G01') nota_control
FROM DUAL;

PROMPT ==================== FIN DE LAS PRUEBAS DE ERROR ====================
