"! Customizing requests with the function modules of the transport system. Shows the usual dialog for the request.
CLASS zcl_aib_recorder DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES zif_aib_recorder.
    TYPES tt_key TYPE STANDARD TABLE OF string WITH EMPTY KEY.
    "! Keys as the transport system expects them: client and key fields, each in its full length
    CLASS-METHODS table_keys
      IMPORTING table         TYPE tabname
                rows          TYPE ANY TABLE
      RETURNING VALUE(result) TYPE tt_key.
  PRIVATE SECTION.
    CONSTANTS:
      BEGIN OF client_setting, " T000-CCCORACTIV
        records   TYPE c LENGTH 1 VALUE '1',
        no_change TYPE c LENGTH 1 VALUE '2',
      END OF client_setting.
    DATA request TYPE trkorr.
    METHODS read_client_setting
      RETURNING VALUE(result) TYPE string.
    METHODS fail
      IMPORTING table TYPE tabname
      RAISING   zcx_aib_tool.
ENDCLASS.
CLASS zcl_aib_recorder IMPLEMENTATION.
  METHOD zif_aib_recorder~is_editable.
    result = xsdbool( read_client_setting( ) <> client_setting-no_change ).
  ENDMETHOD.

  METHOD zif_aib_recorder~get_request.
    result = request.
  ENDMETHOD.

  METHOD zif_aib_recorder~record.
    DATA objects TYPE STANDARD TABLE OF ko200.
    DATA keys TYPE STANDARD TABLE OF e071k.
    IF rows IS INITIAL OR read_client_setting( ) <> client_setting-records.
      RETURN.
    ENDIF.
    DATA(object) = VALUE ko200( pgmid = 'R3TR' object = 'TABU' obj_name = table objfunc = 'K' ).
    APPEND object TO objects.
    LOOP AT table_keys( table = table rows = rows ) INTO DATA(table_key).
      APPEND VALUE #( pgmid = 'R3TR' object = 'TABU' objname = table mastertype = 'TABU' mastername = table
                      objfunc = 'K' tabkey = table_key ) TO keys.
    ENDLOOP.
    CALL FUNCTION 'TR_OBJECTS_CHECK'
      TABLES
        wt_ko200                = objects
        wt_e071k                = keys
      EXCEPTIONS
        cancel_edit_other_error = 1
        show_only_other_error   = 2
        OTHERS                  = 3.
    IF sy-subrc <> 0.
      fail( table ).
    ENDIF.
    CALL FUNCTION 'TR_OBJECT_INSERT'
      EXPORTING
        wi_order                = request
        wi_ko200                = object
        iv_no_show_option       = abap_true
      IMPORTING
        we_order                = request
      TABLES
        wt_e071k                = keys
      EXCEPTIONS
        cancel_edit_other_error = 1
        show_only_other_error   = 2
        OTHERS                  = 3.
    IF sy-subrc <> 0.
      fail( table ).
    ENDIF.
  ENDMETHOD.

  METHOD table_keys.
    DATA key TYPE c LENGTH 120.
    FIELD-SYMBOLS <value> TYPE any.
    DATA(fields) = CAST cl_abap_structdescr( cl_abap_typedescr=>describe_by_name( table ) )->get_ddic_field_list( ).
    LOOP AT rows ASSIGNING FIELD-SYMBOL(<row>).
      CLEAR key.
      DATA(offset) = 0.
      LOOP AT fields INTO DATA(field) WHERE keyflag = abap_true.
        IF field-datatype = 'CLNT'.
          key+offset(3) = sy-mandt.
        ELSE.
          ASSIGN COMPONENT field-fieldname OF STRUCTURE <row> TO <value>.
          key+offset = <value>.
        ENDIF.
        offset = offset + field-leng.
      ENDLOOP.
      APPEND CONV string( key ) TO result.
    ENDLOOP.
  ENDMETHOD.

  METHOD read_client_setting.
    SELECT SINGLE cccoractiv FROM t000 WHERE mandt = @sy-mandt INTO @DATA(setting).
    result = setting.
  ENDMETHOD.

  METHOD fail.
    DATA text TYPE string.
    CLEAR request.
    IF sy-msgid IS NOT INITIAL.
      MESSAGE ID sy-msgid TYPE 'S' NUMBER sy-msgno WITH sy-msgv1 sy-msgv2 sy-msgv3 sy-msgv4 INTO text.
    ENDIF.
    RAISE EXCEPTION TYPE zcx_aib_tool EXPORTING message = |Not saved, { table } was not recorded. { text }|.
  ENDMETHOD.
ENDCLASS.
