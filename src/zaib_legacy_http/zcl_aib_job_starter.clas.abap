"! Starts calls as background jobs of the same user, who needs the authorization S_BTCH_JOB to release own jobs (RELE).
"! Without it the call runs while the client waits.
CLASS zcl_aib_job_starter DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES zif_aib_task_starter.
ENDCLASS.
CLASS zcl_aib_job_starter IMPLEMENTATION.
  METHOD zif_aib_task_starter~start.
    DATA job_name TYPE btcjob VALUE 'ZAIB_TASK'.
    DATA job_count TYPE btcjobcnt.
    DATA is_released TYPE c LENGTH 1.
    DATA task TYPE zaib_task-task_id.
    task = task_id.
    CALL FUNCTION 'JOB_OPEN'
      EXPORTING
        jobname  = job_name
      IMPORTING
        jobcount = job_count
      EXCEPTIONS
        OTHERS   = 1.
    IF sy-subrc = 0.
      SUBMIT zaib_run_task WITH p_task = task VIA JOB job_name NUMBER job_count AND RETURN.
    ENDIF.
    IF sy-subrc = 0.
      CALL FUNCTION 'JOB_CLOSE'
        EXPORTING
          jobname          = job_name
          jobcount         = job_count
          strtimmed        = abap_true
        IMPORTING
          job_was_released = is_released
        EXCEPTIONS
          OTHERS           = 1.
    ENDIF.
    IF sy-subrc <> 0 OR is_released = abap_false.
      RAISE EXCEPTION TYPE zcx_aib_tool EXPORTING message = `The background job could not be started.`.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
