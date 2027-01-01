*&---------------------------------------------------------------------*
*& Maintains connections, models and settings of processes in SAP GUI.
*& Only lists and input windows, all rules are in ZCL_AIB_MAINTAIN_AGENT.
*&---------------------------------------------------------------------*
REPORT zaib_maintain_agent LINE-SIZE 132 NO STANDARD PAGE HEADING.

* Connection
SELECTION-SCREEN BEGIN OF SCREEN 1100 AS WINDOW TITLE t_1100.
PARAMETERS pc_name TYPE zaib_llm_conn-conn_id MODIF ID key.
PARAMETERS pc_desc TYPE zaib_llm_conn-description LOWER CASE.
PARAMETERS pc_dest TYPE zaib_llm_conn-dest_name LOWER CASE.
PARAMETERS pc_path TYPE zaib_llm_conn-url_path LOWER CASE VISIBLE LENGTH 80.
PARAMETERS pc_time TYPE zaib_llm_conn-timeout_sec.
SELECTION-SCREEN SKIP.
PARAMETERS pc_anth RADIOBUTTON GROUP fmt DEFAULT 'X'.
PARAMETERS pc_open RADIOBUTTON GROUP fmt.
SELECTION-SCREEN SKIP.
PARAMETERS pc_key RADIOBUTTON GROUP auth DEFAULT 'X'.
PARAMETERS pc_sm59 RADIOBUTTON GROUP auth.
SELECTION-SCREEN END OF SCREEN 1100.

* Model
SELECTION-SCREEN BEGIN OF SCREEN 1200 AS WINDOW TITLE t_1200.
PARAMETERS pm_name TYPE zaib_llm_model-model_alias MODIF ID key.
PARAMETERS pm_desc TYPE zaib_llm_model-description LOWER CASE.
PARAMETERS pm_conn TYPE zaib_llm_model-conn_id.
PARAMETERS pm_id TYPE zaib_llm_model-model_id LOWER CASE.
PARAMETERS pm_outp TYPE zaib_llm_model-max_output.
PARAMETERS pm_effo TYPE zaib_llm_model-effort LOWER CASE.
SELECTION-SCREEN END OF SCREEN 1200.

* Settings of a process
SELECTION-SCREEN BEGIN OF SCREEN 1300 AS WINDOW TITLE t_1300.
PARAMETERS pp_name TYPE zaib_process-access_id MODIF ID key.
PARAMETERS pp_mode TYPE zaib_process-model_alias.
PARAMETERS pp_step TYPE zaib_process-max_steps.
PARAMETERS pp_toke TYPE zaib_process-max_tokens.
SELECTION-SCREEN END OF SCREEN 1300.

DATA is_new TYPE abap_bool.
DATA list TYPE REF TO zcl_aib_list.
DATA maintain TYPE REF TO zcl_aib_maintain_agent.
DATA recorder TYPE REF TO zif_aib_recorder.
DATA failure TYPE REF TO zcx_aib_tool.

AT SELECTION-SCREEN OUTPUT.
  LOOP AT SCREEN INTO DATA(field).
    IF field-group1 = 'KEY' AND is_new = abap_false.
      field-input = '0'.
      MODIFY SCREEN FROM field.
    ENDIF.
  ENDLOOP.

START-OF-SELECTION.
  list = NEW zcl_aib_list( ).
  PERFORM start_step.
  PERFORM write_list.

AT LINE-SELECTION.
  DATA(clicked) = list->clicked( ).
  IF clicked-action IS NOT INITIAL.
    PERFORM run_action USING clicked-action clicked-value.
  ENDIF.

*&---------------------------------------------------------------------*
*& Actions
*&---------------------------------------------------------------------*
* A new recorder asks for the transport request again
FORM start_step.
  recorder = NEW zcl_aib_recorder( ).
  maintain = NEW zcl_aib_maintain_agent( recorder ).
ENDFORM.

FORM run_action USING iv_action TYPE string iv_name TYPE string.
  PERFORM start_step.
  is_new = xsdbool( iv_action = 'NEWCONN' OR iv_action = 'NEWMODEL' ).
  TRY.
      CASE iv_action.
        WHEN 'CONN' OR 'NEWCONN'.
          PERFORM edit_connection USING iv_name.
        WHEN 'RELEASE'.
          PERFORM change_status USING iv_name zif_aib_catalog=>status-released.
        WHEN 'WITHDRAW'.
          PERFORM change_status USING iv_name zif_aib_catalog=>status-removed.
        WHEN 'DRAFT'.
          PERFORM change_status USING iv_name zif_aib_catalog=>status-draft.
        WHEN 'DELCONN'.
          maintain->delete_connection( CONV #( iv_name ) ).
          PERFORM commit.
        WHEN 'MODEL' OR 'NEWMODEL'.
          PERFORM edit_model USING iv_name.
        WHEN 'DELMODEL'.
          maintain->delete_model( CONV #( iv_name ) ).
          PERFORM commit.
        WHEN 'PROCESS'.
          PERFORM edit_process USING iv_name.
      ENDCASE.
    CATCH zcx_aib_tool INTO failure.
      PERFORM show_failure.
  ENDTRY.
  " The new list replaces the old one, so Back always leaves the report
  sy-lsind = 0.
  PERFORM write_list.
ENDFORM.

FORM show_failure.
  ROLLBACK WORK.
  DATA(text) = failure->get_text( ).
  MESSAGE text TYPE 'I' DISPLAY LIKE 'E'.
  PERFORM start_step.
ENDFORM.

FORM commit.
  COMMIT WORK.
  DATA(request) = recorder->get_request( ).
  IF request IS INITIAL.
    MESSAGE 'Saved' TYPE 'S'.
  ELSE.
    DATA(text) = |Saved and recorded in { request }|.
    MESSAGE text TYPE 'S'.
  ENDIF.
ENDFORM.

FORM edit_connection USING iv_name TYPE string.
  DATA row TYPE zaib_llm_conn.
  t_1100 = 'Connection'.
  DATA(rows) = maintain->list_connections( ).
  READ TABLE rows INTO row WITH KEY conn_id = iv_name.
  pc_name = row-conn_id.
  pc_desc = row-description.
  pc_dest = row-dest_name.
  pc_path = row-url_path.
  pc_time = row-timeout_sec.
  pc_open = xsdbool( row-api_format = zif_aib_llm_factory=>api_format-openai ).
  pc_anth = xsdbool( pc_open = abap_false ).
  pc_sm59 = xsdbool( row-auth_mode = zif_aib_llm_transport=>auth_mode-destination ).
  pc_key = xsdbool( pc_sm59 = abap_false ).
  DO.
    CALL SELECTION-SCREEN 1100 STARTING AT 5 3.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    row-conn_id = pc_name.
    row-description = pc_desc.
    row-dest_name = pc_dest.
    row-url_path = pc_path.
    row-timeout_sec = pc_time.
    row-api_format = COND #( WHEN pc_open = abap_true THEN zif_aib_llm_factory=>api_format-openai
                             ELSE zif_aib_llm_factory=>api_format-anthropic ).
    row-auth_mode = COND #( WHEN pc_sm59 = abap_true THEN zif_aib_llm_transport=>auth_mode-destination
                            ELSE zif_aib_llm_transport=>auth_mode-own_key ).
    TRY.
        maintain->save_connection( connection = row is_new = is_new ).
        PERFORM commit.
        RETURN.
      CATCH zcx_aib_tool INTO failure.
        PERFORM show_failure.
    ENDTRY.
  ENDDO.
ENDFORM.

FORM change_status USING iv_name TYPE string iv_status TYPE c RAISING zcx_aib_tool.
  DATA(rows) = maintain->list_connections( ).
  READ TABLE rows INTO DATA(row) WITH KEY conn_id = iv_name.
  IF sy-subrc <> 0.
    RETURN.
  ENDIF.
  row-status = iv_status.
  maintain->save_connection( connection = row is_new = abap_false ).
  PERFORM commit.
ENDFORM.

FORM edit_model USING iv_name TYPE string.
  DATA row TYPE zaib_llm_model.
  t_1200 = 'Model'.
  DATA(rows) = maintain->list_models( ).
  READ TABLE rows INTO row WITH KEY model_alias = iv_name.
  pm_name = row-model_alias.
  pm_desc = row-description.
  pm_conn = row-conn_id.
  pm_id = row-model_id.
  pm_outp = row-max_output.
  pm_effo = row-effort.
  DO.
    CALL SELECTION-SCREEN 1200 STARTING AT 5 3.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    row-model_alias = pm_name.
    row-description = pm_desc.
    row-conn_id = pm_conn.
    row-model_id = pm_id.
    row-max_output = pm_outp.
    row-effort = pm_effo.
    TRY.
        maintain->save_model( model = row is_new = is_new ).
        PERFORM commit.
        RETURN.
      CATCH zcx_aib_tool INTO failure.
        PERFORM show_failure.
    ENDTRY.
  ENDDO.
ENDFORM.

FORM edit_process USING iv_name TYPE string.
  t_1300 = 'Model and Limits of a Process'.
  DATA(rows) = maintain->list_processes( ).
  READ TABLE rows INTO DATA(row) WITH KEY access_id = iv_name.
  IF sy-subrc <> 0.
    RETURN.
  ENDIF.
  pp_name = row-access_id.
  pp_mode = row-model_alias.
  pp_step = row-max_steps.
  pp_toke = row-max_tokens.
  DO.
    CALL SELECTION-SCREEN 1300 STARTING AT 5 3.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    row-model_alias = pp_mode.
    row-max_steps = pp_step.
    row-max_tokens = pp_toke.
    TRY.
        maintain->save_process( row ).
        PERFORM commit.
        RETURN.
      CATCH zcx_aib_tool INTO failure.
        PERFORM show_failure.
    ENDTRY.
  ENDDO.
ENDFORM.

*&---------------------------------------------------------------------*
*& List
*&---------------------------------------------------------------------*
FORM write_list.
  list->clear( ).
  list->title( 'AI Bridge: Connections, Models and Processes' ).

  list->heading( 'Connections' ).
  list->link( text = 'New connection' action = 'NEWCONN' ).
  LOOP AT maintain->list_connections( ) INTO DATA(connection).
    NEW-LINE.
    list->link( text = connection-conn_id action = 'CONN' value = connection-conn_id ).
    DATA(status) = SWITCH string( connection-status
      WHEN zif_aib_catalog=>status-draft    THEN `Draft`
      WHEN zif_aib_catalog=>status-released THEN `Released`
      ELSE `Withdrawn` ).
    WRITE: 33 status, 44 connection-dest_name, 78 connection-description(20).
    POSITION 100.
    IF connection-status = zif_aib_catalog=>status-released.
      list->link( text = 'Withdraw' action = 'WITHDRAW' value = connection-conn_id ).
    ELSE.
      list->link( text = 'Release' action = 'RELEASE' value = connection-conn_id ).
    ENDIF.
    IF connection-status = zif_aib_catalog=>status-draft.
      list->link( text = 'Delete' action = 'DELCONN' value = connection-conn_id ).
    ELSE.
      list->link( text = 'Back to draft' action = 'DRAFT' value = connection-conn_id ).
    ENDIF.
  ENDLOOP.

  list->heading( 'Models' ).
  list->link( text = 'New model' action = 'NEWMODEL' ).
  LOOP AT maintain->list_models( ) INTO DATA(model).
    NEW-LINE.
    list->link( text = model-model_alias action = 'MODEL' value = model-model_alias ).
    WRITE: 33 model-conn_id, 65 model-model_id(34).
    POSITION 100.
    list->link( text = 'Delete' action = 'DELMODEL' value = model-model_alias ).
  ENDLOOP.

  list->heading( 'Processes' ).
  LOOP AT maintain->list_processes( ) INTO DATA(process).
    NEW-LINE.
    list->link( text = process-access_id action = 'PROCESS' value = process-access_id ).
    IF process-model_alias IS INITIAL.
      WRITE 33 'No model yet'.
    ELSE.
      DATA(limits) = |Steps { process-max_steps }, tokens { process-max_tokens }|.
      WRITE: 33 process-model_alias, 65 limits.
    ENDIF.
  ENDLOOP.
  SKIP.
  WRITE / 'API keys: report ZAIB_LLM_KEY_SET. Access points and tools: report ZAIB_MAINTAIN.'.
ENDFORM.
