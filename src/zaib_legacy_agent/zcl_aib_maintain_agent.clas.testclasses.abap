CLASS ltd_recorder DEFINITION FOR TESTING FINAL.
  PUBLIC SECTION.
    INTERFACES zif_aib_recorder.
    DATA log TYPE string.
ENDCLASS.
CLASS ltd_recorder IMPLEMENTATION.
  METHOD zif_aib_recorder~is_editable.
    result = abap_true.
  ENDMETHOD.
  METHOD zif_aib_recorder~get_request.
    result = 'TEST'.
  ENDMETHOD.
  METHOD zif_aib_recorder~record.
    log = |{ log }{ table }:{ lines( rows ) };|.
  ENDMETHOD.
ENDCLASS.

"! The tables are doubles, so nothing here touches the real configuration
CLASS ltcl_agent DEFINITION FOR TESTING RISK LEVEL HARMLESS DURATION SHORT FINAL.
  PRIVATE SECTION.
    CLASS-DATA environment TYPE REF TO if_osql_test_environment.
    DATA recorder TYPE REF TO ltd_recorder.
    DATA cut TYPE REF TO zcl_aib_maintain_agent.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS create_connection RAISING zcx_aib_tool.
    METHODS create_model RAISING zcx_aib_tool.
    METHODS create_access
      IMPORTING kind TYPE zaib_access-kind.
    METHODS connection_starts_as_draft FOR TESTING RAISING zcx_aib_tool.
    METHODS release_needs_destination FOR TESTING RAISING zcx_aib_tool.
    METHODS lower_case_is_rejected FOR TESTING.
    METHODS model_needs_connection FOR TESTING.
    METHODS used_connection_is_not_deleted FOR TESTING RAISING zcx_aib_tool.
    METHODS used_model_is_not_deleted FOR TESTING RAISING zcx_aib_tool.
    METHODS process_without_settings FOR TESTING RAISING zcx_aib_tool.
    METHODS server_is_no_process FOR TESTING RAISING zcx_aib_tool.
ENDCLASS.
CLASS ltcl_agent IMPLEMENTATION.
  METHOD class_setup.
    environment = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZAIB_ACCESS' ) ( 'ZAIB_LLM_CONN' ) ( 'ZAIB_LLM_MODEL' ) ( 'ZAIB_PROCESS' ) ) ).
  ENDMETHOD.
  METHOD class_teardown.
    environment->destroy( ).
  ENDMETHOD.
  METHOD setup.
    environment->clear_doubles( ).
    recorder = NEW ltd_recorder( ).
    cut = NEW zcl_aib_maintain_agent( recorder ).
  ENDMETHOD.
  METHOD create_connection.
    cut->save_connection( connection = VALUE #( conn_id = 'TEST' status = 'R' ) is_new = abap_true ).
  ENDMETHOD.
  METHOD create_model.
    create_connection( ).
    cut->save_model( model = VALUE #( model_alias = 'MODEL' conn_id = 'TEST' model_id = 'any' ) is_new = abap_true ).
  ENDMETHOD.
  METHOD create_access.
    DATA access TYPE zaib_access.
    access-access_id = 'PROC'.
    access-kind = kind.
    INSERT zaib_access FROM @access.
  ENDMETHOD.

  METHOD connection_starts_as_draft.
    create_connection( ).
    DATA(connections) = cut->list_connections( ).
    cl_abap_unit_assert=>assert_equals( act = connections[ 1 ]-status exp = 'D' ).
    cl_abap_unit_assert=>assert_initial( recorder->log ).
  ENDMETHOD.
  METHOD release_needs_destination.
    create_connection( ).
    DATA(connections) = cut->list_connections( ).
    DATA(connection) = connections[ 1 ].
    connection-status = 'R'.
    TRY.
        cut->save_connection( connection = connection is_new = abap_false ).
      CATCH zcx_aib_tool INTO DATA(error).
        cl_abap_unit_assert=>assert_char_cp( act = error->get_text( ) exp = `Destination*` ).
        RETURN.
    ENDTRY.
    cl_abap_unit_assert=>fail( ).
  ENDMETHOD.
  METHOD lower_case_is_rejected.
    TRY.
        cut->save_connection( connection = VALUE #( conn_id = 'test' ) is_new = abap_true ).
      CATCH zcx_aib_tool.
        RETURN.
    ENDTRY.
    cl_abap_unit_assert=>fail( ).
  ENDMETHOD.
  METHOD model_needs_connection.
    TRY.
        cut->save_model( model  = VALUE #( model_alias = 'MODEL' conn_id = 'OTHER' model_id = 'any' )
                         is_new = abap_true ).
      CATCH zcx_aib_tool.
        RETURN.
    ENDTRY.
    cl_abap_unit_assert=>fail( ).
  ENDMETHOD.
  METHOD used_connection_is_not_deleted.
    create_model( ).
    TRY.
        cut->delete_connection( 'TEST' ).
      CATCH zcx_aib_tool.
        cut->delete_model( 'MODEL' ).
        cut->delete_connection( 'TEST' ).
        cl_abap_unit_assert=>assert_initial( cut->list_connections( ) ).
        RETURN.
    ENDTRY.
    cl_abap_unit_assert=>fail( ).
  ENDMETHOD.
  METHOD used_model_is_not_deleted.
    create_model( ).
    create_access( 'P' ).
    cut->save_process( VALUE #( access_id = 'PROC' model_alias = 'MODEL' ) ).
    cl_abap_unit_assert=>assert_equals( act = recorder->log exp = `ZAIB_PROCESS:1;` ).
    TRY.
        cut->delete_model( 'MODEL' ).
      CATCH zcx_aib_tool.
        RETURN.
    ENDTRY.
    cl_abap_unit_assert=>fail( ).
  ENDMETHOD.
  METHOD process_without_settings.
    create_access( 'P' ).
    DATA(processes) = cut->list_processes( ).
    cl_abap_unit_assert=>assert_equals( act = processes[ 1 ]-access_id exp = 'PROC' ).
    cl_abap_unit_assert=>assert_initial( processes[ 1 ]-model_alias ).
  ENDMETHOD.
  METHOD server_is_no_process.
    create_model( ).
    create_access( ' ' ).
    TRY.
        cut->save_process( VALUE #( access_id = 'PROC' model_alias = 'MODEL' ) ).
      CATCH zcx_aib_tool.
        RETURN.
    ENDTRY.
    cl_abap_unit_assert=>fail( ).
  ENDMETHOD.
ENDCLASS.
