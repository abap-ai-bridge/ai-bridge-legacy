"! Maintains connections, models and settings of processes without Fiori. The same rules as in the maintenance app
"! of ai-bridge-fiori. Does not commit: after an exception the caller rolls back.
"! Connections and models belong to one system and are not recorded.
CLASS zcl_aib_maintain_agent DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES:
      tt_connection TYPE STANDARD TABLE OF zaib_llm_conn WITH EMPTY KEY,
      tt_model      TYPE STANDARD TABLE OF zaib_llm_model WITH EMPTY KEY,
      tt_process    TYPE STANDARD TABLE OF zaib_process WITH EMPTY KEY.
    METHODS constructor
      IMPORTING recorder TYPE REF TO zif_aib_recorder.
    "! The lists contain only what the user may maintain
    METHODS list_connections
      RETURNING VALUE(result) TYPE tt_connection.
    METHODS list_models
      RETURNING VALUE(result) TYPE tt_model.
    "! All access points of kind process, also those without settings
    METHODS list_processes
      RETURNING VALUE(result) TYPE tt_process.
    "! A changed entry must have the LAST_CHANGED_AT it was read with. Takes the status too, a new one is a draft.
    METHODS save_connection
      IMPORTING connection TYPE zaib_llm_conn
                is_new     TYPE abap_bool
      RAISING   zcx_aib_tool.
    METHODS delete_connection
      IMPORTING conn_id TYPE zaib_llm_conn-conn_id
      RAISING   zcx_aib_tool.
    METHODS save_model
      IMPORTING model  TYPE zaib_llm_model
                is_new TYPE abap_bool
      RAISING   zcx_aib_tool.
    METHODS delete_model
      IMPORTING model_alias TYPE zaib_llm_model-model_alias
      RAISING   zcx_aib_tool.
    "! Creates the settings if they are missing
    METHODS save_process
      IMPORTING process TYPE zaib_process
      RAISING   zcx_aib_tool.
  PRIVATE SECTION.
    DATA recorder TYPE REF TO zif_aib_recorder.
    METHODS may_connection
      IMPORTING conn_id       TYPE zaib_llm_conn-conn_id
      RETURNING VALUE(result) TYPE abap_bool.
    METHODS may_process
      IMPORTING access_id     TYPE zaib_process-access_id
      RETURNING VALUE(result) TYPE abap_bool.
    METHODS check_authority
      IMPORTING conn_id TYPE zaib_llm_conn-conn_id
      RAISING   zcx_aib_tool.
    METHODS check_connection
      IMPORTING connection TYPE zaib_llm_conn
      RAISING   zcx_aib_tool.
    METHODS check_unchanged
      IMPORTING name     TYPE csequence
                is_new   TYPE abap_bool
                is_found TYPE abap_bool
                expected TYPE zaib_llm_conn-last_changed_at
                actual   TYPE zaib_llm_conn-last_changed_at
      RAISING   zcx_aib_tool.
    METHODS is_id
      IMPORTING id            TYPE csequence
      RETURNING VALUE(result) TYPE abap_bool.
    METHODS fail
      IMPORTING message TYPE string
      RAISING   zcx_aib_tool.
ENDCLASS.
CLASS zcl_aib_maintain_agent IMPLEMENTATION.
  METHOD constructor.
    me->recorder = recorder.
  ENDMETHOD.

  METHOD list_connections.
    SELECT * FROM zaib_llm_conn ORDER BY conn_id INTO TABLE @DATA(rows).
    LOOP AT rows INTO DATA(row).
      IF may_connection( row-conn_id ) = abap_true.
        APPEND row TO result.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD list_models.
    SELECT * FROM zaib_llm_model ORDER BY model_alias INTO TABLE @DATA(rows).
    LOOP AT rows INTO DATA(row).
      IF may_connection( row-conn_id ) = abap_true.
        APPEND row TO result.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD list_processes.
    SELECT access_id FROM zaib_access WHERE kind = @zif_aib_catalog=>kind-process ORDER BY access_id
      INTO TABLE @DATA(accesses).
    LOOP AT accesses INTO DATA(access).
      IF may_process( access-access_id ) = abap_false.
        CONTINUE.
      ENDIF.
      SELECT SINGLE * FROM zaib_process WHERE access_id = @access-access_id INTO @DATA(row).
      IF sy-subrc <> 0.
        row = VALUE #( access_id = access-access_id ).
      ENDIF.
      APPEND row TO result.
    ENDLOOP.
  ENDMETHOD.

  METHOD save_connection.
    DATA(row) = connection.
    check_authority( row-conn_id ).
    SELECT SINGLE last_changed_at FROM zaib_llm_conn WHERE conn_id = @row-conn_id INTO @DATA(changed_at).
    check_unchanged( name = row-conn_id is_new = is_new is_found = xsdbool( sy-subrc = 0 )
                     expected = row-last_changed_at actual = changed_at ).
    IF is_new = abap_true.
      row-status = zif_aib_catalog=>status-draft.
    ENDIF.
    check_connection( row ).
    row-last_changed_by = sy-uname.
    GET TIME STAMP FIELD row-last_changed_at.
    row-local_last_changed_at = row-last_changed_at.
    MODIFY zaib_llm_conn FROM @row.
  ENDMETHOD.

  METHOD delete_connection.
    check_authority( conn_id ).
    SELECT SINGLE status FROM zaib_llm_conn WHERE conn_id = @conn_id INTO @DATA(status).
    IF sy-subrc <> 0 OR status <> zif_aib_catalog=>status-draft.
      fail( |{ conn_id } is not a draft. Withdraw it instead.| ).
    ENDIF.
    SELECT SINGLE model_alias FROM zaib_llm_model WHERE conn_id = @conn_id INTO @DATA(model_alias).
    IF sy-subrc = 0.
      fail( |{ conn_id } is still used by model { model_alias }.| ).
    ENDIF.
    DELETE FROM zaib_llm_conn WHERE conn_id = @conn_id.
  ENDMETHOD.

  METHOD check_connection.
    IF is_id( connection-conn_id ) = abap_false.
      fail( `Connection: only A to Z, 0 to 9 and _ are allowed.` ).
    ENDIF.
    IF connection-timeout_sec < 0.
      fail( `The timeout must not be negative.` ).
    ENDIF.
    IF connection-url_path IS NOT INITIAL AND connection-url_path(1) <> '/'.
      fail( `The path must start with /.` ).
    ENDIF.
    IF connection-status <> zif_aib_catalog=>status-released.
      RETURN. " only a released connection is used, a draft may have gaps
    ENDIF.
    IF connection-dest_name IS INITIAL.
      fail( `Destination is mandatory.` ).
    ENDIF.
    IF connection-api_format <> zif_aib_llm_factory=>api_format-anthropic
        AND connection-api_format <> zif_aib_llm_factory=>api_format-openai.
      fail( |Format { connection-api_format } does not exist.| ).
    ENDIF.
    IF connection-auth_mode <> zif_aib_llm_transport=>auth_mode-own_key
        AND connection-auth_mode <> zif_aib_llm_transport=>auth_mode-destination.
      fail( |Sign-in { connection-auth_mode } does not exist.| ).
    ENDIF.
  ENDMETHOD.

  METHOD save_model.
    DATA(row) = model.
    SELECT SINGLE conn_id, last_changed_at FROM zaib_llm_model WHERE model_alias = @row-model_alias INTO @DATA(saved).
    DATA(is_found) = xsdbool( sy-subrc = 0 ).
    check_unchanged( name = row-model_alias is_new = is_new is_found = is_found
                     expected = row-last_changed_at actual = saved-last_changed_at ).
    " Another connection means that the data of the processes goes somewhere else
    IF is_found = abap_true.
      check_authority( saved-conn_id ).
    ENDIF.
    check_authority( row-conn_id ).
    IF is_id( row-model_alias ) = abap_false.
      fail( `Model alias: only A to Z, 0 to 9 and _ are allowed.` ).
    ENDIF.
    IF row-model_id IS INITIAL.
      fail( `The model ID of the provider is mandatory.` ).
    ENDIF.
    IF row-max_output < 0.
      fail( `Maximum output must not be negative.` ).
    ENDIF.
    SELECT SINGLE conn_id FROM zaib_llm_conn WHERE conn_id = @row-conn_id INTO @DATA(conn_id).
    IF sy-subrc <> 0.
      fail( |Connection { row-conn_id } does not exist.| ).
    ENDIF.
    row-conn_id = conn_id.
    row-last_changed_by = sy-uname.
    GET TIME STAMP FIELD row-last_changed_at.
    row-local_last_changed_at = row-last_changed_at.
    MODIFY zaib_llm_model FROM @row.
  ENDMETHOD.

  METHOD delete_model.
    SELECT SINGLE conn_id FROM zaib_llm_model WHERE model_alias = @model_alias INTO @DATA(conn_id).
    IF sy-subrc <> 0.
      fail( |{ model_alias } does not exist any more.| ).
    ENDIF.
    check_authority( conn_id ).
    SELECT SINGLE access_id FROM zaib_process WHERE model_alias = @model_alias INTO @DATA(access_id).
    IF sy-subrc = 0.
      fail( |{ model_alias } is still used by process { access_id }.| ).
    ENDIF.
    DELETE FROM zaib_llm_model WHERE model_alias = @model_alias.
  ENDMETHOD.

  METHOD save_process.
    DATA rows TYPE STANDARD TABLE OF zaib_process WITH EMPTY KEY.
    DATA(row) = process.
    IF recorder->is_editable( ) = abap_false.
      fail( `This client is closed for customizing.` ).
    ENDIF.
    IF may_process( row-access_id ) = abap_false.
      fail( |You may not maintain { row-access_id }.| ).
    ENDIF.
    SELECT SINGLE last_changed_at FROM zaib_process WHERE access_id = @row-access_id INTO @DATA(changed_at).
    IF sy-subrc = 0.
      check_unchanged( name = row-access_id is_new = abap_false is_found = abap_true
                       expected = row-last_changed_at actual = changed_at ).
    ENDIF.
    IF row-max_steps < 0 OR row-max_tokens < 0.
      fail( `Limits must not be negative.` ).
    ENDIF.
    SELECT SINGLE access_id FROM zaib_access
      WHERE access_id = @row-access_id AND kind = @zif_aib_catalog=>kind-process INTO @DATA(access_id).
    IF sy-subrc <> 0.
      fail( |{ row-access_id } is not an access point of kind process.| ).
    ENDIF.
    SELECT SINGLE model_alias FROM zaib_llm_model WHERE model_alias = @row-model_alias INTO @DATA(model_alias).
    IF sy-subrc <> 0.
      fail( |Model alias { row-model_alias } does not exist.| ).
    ENDIF.
    row-access_id = access_id.
    row-model_alias = model_alias.
    row-last_changed_by = sy-uname.
    GET TIME STAMP FIELD row-last_changed_at.
    row-local_last_changed_at = row-last_changed_at.
    APPEND row TO rows.
    recorder->record( table = 'ZAIB_PROCESS' rows = rows ).
    MODIFY zaib_process FROM @row.
  ENDMETHOD.

  METHOD may_connection.
    AUTHORITY-CHECK OBJECT 'ZAIB_CONN'
      ID 'ZAIB_CNAM' FIELD conn_id
      ID 'ACTVT'     FIELD '02'.
    result = xsdbool( sy-subrc = 0 ).
  ENDMETHOD.

  METHOD may_process.
    AUTHORITY-CHECK OBJECT 'ZAIB_ACC'
      ID 'ZAIB_ANAM' FIELD access_id
      ID 'ACTVT'     FIELD '02'.
    result = xsdbool( sy-subrc = 0 ).
  ENDMETHOD.

  METHOD check_authority.
    IF conn_id IS INITIAL.
      fail( `Connection is mandatory.` ).
    ENDIF.
    IF may_connection( conn_id ) = abap_false.
      fail( |You may not maintain { conn_id }.| ).
    ENDIF.
  ENDMETHOD.

  METHOD check_unchanged.
    IF is_new = abap_true.
      IF is_found = abap_true.
        fail( |{ name } already exists.| ).
      ENDIF.
    ELSEIF is_found = abap_false.
      fail( |{ name } does not exist any more.| ).
    ELSEIF expected <> actual.
      fail( |{ name } was changed by somebody else in the meantime. Open it again.| ).
    ENDIF.
  ENDMETHOD.

  METHOD is_id.
    DATA(text) = CONV string( id ).
    result = xsdbool( text IS NOT INITIAL AND text CO `ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_` ).
  ENDMETHOD.

  METHOD fail.
    RAISE EXCEPTION TYPE zcx_aib_tool EXPORTING message = message.
  ENDMETHOD.
ENDCLASS.
