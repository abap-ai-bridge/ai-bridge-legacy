*&---------------------------------------------------------------------*
*& One call of a tool in the background, for ZCL_AIB_JOB_STARTER.
*& Runs only a call that the same user has started and that has not run yet.
*&---------------------------------------------------------------------*
REPORT zaib_run_task.

PARAMETERS p_task TYPE zaib_task-task_id OBLIGATORY.

START-OF-SELECTION.
  zcl_aib_http_sicf=>create_invoker( )->run_task( |{ p_task }| ).
