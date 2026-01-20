
VAR b_fecha_proceso VARCHAR2(10);
EXEC :b_fecha_proceso := TO_CHAR(SYSDATE,'YYYY-MM-DD');

SET SERVEROUTPUT ON;

DECLARE
  v_fecha_proceso DATE := TO_DATE(:b_fecha_proceso,'YYYY-MM-DD');
  v_mmyyyy        VARCHAR2(6) := TO_CHAR(TO_DATE(:b_fecha_proceso,'YYYY-MM-DD'), 'MMYYYY');

  v_total      NUMBER := 0;
  v_procesados NUMBER := 0;

  v_id_emp     EMPLEADO.ID_EMP%TYPE;
  v_run_num    EMPLEADO.NUMRUN_EMP%TYPE;
  v_dv_run     EMPLEADO.DVRUN_EMP%TYPE;
  v_pnombre    EMPLEADO.PNOMBRE_EMP%TYPE;
  v_ap_pat     EMPLEADO.APPATERNO_EMP%TYPE;
  v_ap_mat     EMPLEADO.APMATERNO_EMP%TYPE;
  v_sueldo     EMPLEADO.SUELDO_BASE%TYPE;
  v_fec_nac    EMPLEADO.FECHA_NAC%TYPE;
  v_fec_cont   EMPLEADO.FECHA_CONTRATO%TYPE;

  v_estado_txt ESTADO_CIVIL.NOMBRE_ESTADO_CIVIL%TYPE;

  v_nombre_empleado USUARIO_CLAVE.NOMBRE_EMPLEADO%TYPE;
  v_usuario         USUARIO_CLAVE.NOMBRE_USUARIO%TYPE;
  v_clave           USUARIO_CLAVE.CLAVE_USUARIO%TYPE;

  v_anios_trab   NUMBER;
  v_largo_nom    NUMBER;
  v_run_txt      VARCHAR2(20);
  v_3er_dig_run  VARCHAR2(1);
  v_ult_dig_sueldo  VARCHAR2(1);
  v_ult3_sueldo_m1  VARCHAR2(3);
  v_anio_nac_mas2   VARCHAR2(4);
  v_letras_ap       VARCHAR2(2);

BEGIN

  EXECUTE IMMEDIATE 'TRUNCATE TABLE USUARIO_CLAVE';

  SELECT COUNT(*)
    INTO v_total
    FROM EMPLEADO
   WHERE ID_EMP BETWEEN 100 AND 320;

  FOR i IN 100..320 LOOP
    BEGIN
      SELECT e.id_emp, e.numrun_emp, e.dvrun_emp,
             e.pnombre_emp, e.appaterno_emp, e.apmaterno_emp,
             e.sueldo_base, e.fecha_nac, e.fecha_contrato,
             ec.nombre_estado_civil
        INTO v_id_emp, v_run_num, v_dv_run,
             v_pnombre, v_ap_pat, v_ap_mat,
             v_sueldo, v_fec_nac, v_fec_cont,
             v_estado_txt
        FROM EMPLEADO e
        JOIN ESTADO_CIVIL ec ON ec.id_estado_civil = e.id_estado_civil
       WHERE e.id_emp = i;

      v_nombre_empleado := TRIM(v_pnombre) || ' ' || TRIM(v_ap_pat) || ' ' || TRIM(v_ap_mat);

      v_anios_trab := TRUNC(MONTHS_BETWEEN(v_fecha_proceso, v_fec_cont) / 12);

      v_largo_nom := LENGTH(TRIM(v_pnombre));

      v_run_txt := LPAD(TO_CHAR(TRUNC(v_run_num)), 8, '0');
      v_3er_dig_run := SUBSTR(v_run_txt, 3, 1);

      v_ult_dig_sueldo := TO_CHAR(MOD(ROUND(v_sueldo), 10));

      v_ult3_sueldo_m1 := LPAD(TO_CHAR(MOD(ROUND(v_sueldo), 1000) - 1), 3, '0');

      v_anio_nac_mas2 := TO_CHAR(TO_NUMBER(TO_CHAR(v_fec_nac,'YYYY')) + 2);

      CASE UPPER(TRIM(v_estado_txt))
        WHEN 'CASADO' THEN
          v_letras_ap := LOWER(SUBSTR(v_ap_pat, 1, 2));
        WHEN 'ACUERDO DE UNION CIVIL' THEN
          v_letras_ap := LOWER(SUBSTR(v_ap_pat, 1, 2));
        WHEN 'DIVORCIADO' THEN
          v_letras_ap := LOWER(SUBSTR(v_ap_pat, 1, 1) || SUBSTR(v_ap_pat, -1, 1));
        WHEN 'SOLTERO' THEN
          v_letras_ap := LOWER(SUBSTR(v_ap_pat, 1, 1) || SUBSTR(v_ap_pat, -1, 1));
        WHEN 'VIUDO' THEN
          v_letras_ap := LOWER(SUBSTR(v_ap_pat, -3, 1) || SUBSTR(v_ap_pat, -2, 1));
        WHEN 'SEPARADO' THEN
          v_letras_ap := LOWER(SUBSTR(v_ap_pat, -2, 2));
        ELSE
          v_letras_ap := LOWER(SUBSTR(v_ap_pat, 1, 2));
      END CASE;

      v_usuario :=
        SUBSTR(
          LOWER(SUBSTR(TRIM(v_estado_txt), 1, 1))
          || LOWER(SUBSTR(TRIM(v_pnombre), 1, 3))
          || TO_CHAR(v_largo_nom)
          || '*'
          || v_ult_dig_sueldo
          || v_dv_run
          || TO_CHAR(v_anios_trab)
          || CASE WHEN v_anios_trab < 10 THEN 'X' ELSE '' END
        , 1, 20);

      v_clave :=
        SUBSTR(
          v_3er_dig_run
          || v_anio_nac_mas2
          || v_ult3_sueldo_m1
          || v_letras_ap
          || TO_CHAR(v_id_emp)
          || v_mmyyyy
        , 1, 20);

      INSERT INTO USUARIO_CLAVE
        (id_emp, numrun_emp, dvrun_emp, nombre_empleado, nombre_usuario, clave_usuario)
      VALUES
        (v_id_emp, v_run_num, v_dv_run, v_nombre_empleado, v_usuario, v_clave);

      v_procesados := v_procesados + 1;

    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        NULL; 
    END;
  END LOOP;

  IF v_procesados = v_total THEN
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('OK: '||v_procesados||' procesados. COMMIT.');
  ELSE
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('ERROR: '||v_procesados||' de '||v_total||'. ROLLBACK.');
  END IF;
  
  SELECT * FROM usuario_clave ORDER BY id_emp;

END;
/

