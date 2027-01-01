"! Remembers what would be recorded. Without it the tests would write into a real request.
CLASS ltd_recorder DEFINITION FOR TESTING FINAL.
  PUBLIC SECTION.
    INTERFACES zif_aib_recorder.
    DATA is_editable TYPE abap_bool VALUE abap_true.
    "! TABLE:number of rows; for every table with rows
    DATA log TYPE string.
ENDCLASS.
CLASS ltd_recorder IMPLEMENTATION.
  METHOD zif_aib_recorder~is_editable.
    result = is_editable.
  ENDMETHOD.
  METHOD zif_aib_recorder~get_request.
    result = 'TEST'.
  ENDMETHOD.
  METHOD zif_aib_recorder~record.
    IF rows IS NOT INITIAL.
      log = |{ log }{ table }:{ lines( rows ) };|.
    ENDIF.
  ENDMETHOD.
ENDCLASS.

"! The table ZAIB_TOOL stands in for a CDS view here, only its columns matter.
"! The configuration tables are doubles, so nothing here touches the real configuration.
CLASS ltcl_maintain DEFINITION FOR TESTING RISK LEVEL HARMLESS DURATION SHORT FINAL.
  PRIVATE SECTION.
    CLASS-DATA environment TYPE REF TO if_osql_test_environment.
    DATA recorder TYPE REF TO ltd_recorder.
    DATA cut TYPE REF TO zcl_aib_maintain.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS tool RETURNING VALUE(result) TYPE zcl_aib_maintain=>ty_tool.
    METHODS access
      IMPORTING kind          TYPE zaib_access-kind
      RETURNING VALUE(result) TYPE zcl_aib_maintain=>ty_access.
    METHODS release_tool RAISING zcx_aib_tool.
    "! Empty if it was saved
    METHODS message_of_access
      IMPORTING access        TYPE zcl_aib_maintain=>ty_access
      RETURNING VALUE(result) TYPE string.
    METHODS new_tool_is_draft FOR TESTING RAISING zcx_aib_tool.
    METHODS release_needs_confirmation FOR TESTING RAISING zcx_aib_tool.
    METHODS release_needs_mandatory_filter FOR TESTING RAISING zcx_aib_tool.
    METHODS released_tool_is_checked FOR TESTING RAISING zcx_aib_tool.
    METHODS draft_cannot_be_withdrawn FOR TESTING RAISING zcx_aib_tool.
    METHODS released_tool_is_not_deleted FOR TESTING RAISING zcx_aib_tool.
    METHODS deletes_draft_with_fields FOR TESTING RAISING zcx_aib_tool.
    METHODS used_tool_is_not_deleted FOR TESTING RAISING zcx_aib_tool.
    METHODS records_deleted_fields FOR TESTING RAISING zcx_aib_tool.
    METHODS somebody_was_faster FOR TESTING RAISING zcx_aib_tool.
    METHODS name_is_taken FOR TESTING RAISING zcx_aib_tool.
    METHODS closed_client FOR TESTING.
    METHODS unknown_toolset FOR TESTING.
    METHODS server_has_toolsets FOR TESTING RAISING zcx_aib_tool.
    METHODS process_has_tools FOR TESTING RAISING zcx_aib_tool.
    METHODS process_only_reads FOR TESTING.
    METHODS log_levels FOR TESTING RAISING zcx_aib_tool.
    METHODS data_protection FOR TESTING RAISING zcx_aib_tool.
    METHODS confirmation FOR TESTING RAISING zcx_aib_tool.
    METHODS skill_lifecycle FOR TESTING RAISING zcx_aib_tool.
    METHODS skill_is_checked FOR TESTING RAISING zcx_aib_tool.
    METHODS view_fields_only_once FOR TESTING RAISING zcx_aib_tool.
    METHODS locks_with_exact_name FOR TESTING RAISING zcx_aib_tool.
    METHODS locks_only_existing FOR TESTING.
ENDCLASS.
CLASS ltcl_maintain IMPLEMENTATION.
  METHOD class_setup.
    environment = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZAIB_ACCESS' ) ( 'ZAIB_ACC_TOOLSET' ) ( 'ZAIB_ACC_TOOL' ) ( 'ZAIB_TOOLSET' )
      ( 'ZAIB_TOOL' ) ( 'ZAIB_TOOL_FIELD' ) ( 'ZAIB_TOOL_TEXT' ) ( 'ZAIB_LOCK' )
      ( 'ZAIB_SKILL' ) ) ).
  ENDMETHOD.
  METHOD class_teardown.
    environment->destroy( ).
  ENDMETHOD.
  METHOD setup.
    DATA toolset TYPE zaib_toolset.
    environment->clear_doubles( ).
    toolset-toolset = 'TEST'.
    toolset-status = 'R'.
    toolset-description = 'Test'.
    INSERT zaib_toolset FROM @toolset.
    recorder = NEW ltd_recorder( ).
    cut = NEW zcl_aib_maintain( recorder ).
  ENDMETHOD.
  METHOD tool.
    result-row = VALUE #( tool_name = 'test_search' toolset = 'TEST' source = 'zaib_tool' description = 'Test' ).
    result-fields = VALUE #( ( field_name = 'toolset' json_name = 'toolset' role = 'R' )
                             ( field_name = 'STATUS' json_name = 'status' ) ).
  ENDMETHOD.
  METHOD access.
    result-row = VALUE #( access_id = 'TEST' kind = kind description = 'Test' ).
  ENDMETHOD.
  METHOD release_tool.
    cut->save_tool( tool = tool( ) is_new = abap_true ).
    cut->set_status( kind = zif_aib_catalog=>lock_kind-tool name = 'test_search' status = 'R' access_is_checked = abap_true ).
  ENDMETHOD.
  METHOD message_of_access.
    TRY.
        cut->save_access( access = access is_new = abap_true ).
      CATCH zcx_aib_tool INTO DATA(error).
        result = error->get_text( ).
    ENDTRY.
  ENDMETHOD.

  METHOD new_tool_is_draft.
    cut->save_tool( tool = tool( ) is_new = abap_true ).
    DATA(saved) = cut->read_tool( 'test_search' ).
    cl_abap_unit_assert=>assert_equals( act = saved-row-status exp = 'D' ).
    cl_abap_unit_assert=>assert_equals( act = saved-row-class_name exp = 'ZCL_AIB_TOOL_VIEW' ).
    cl_abap_unit_assert=>assert_equals( act = saved-row-source exp = 'ZAIB_TOOL' ).
    cl_abap_unit_assert=>assert_equals( act = saved-row-max_rows exp = 50 ).
    cl_abap_unit_assert=>assert_equals( act = lines( saved-fields ) exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = recorder->log exp = `ZAIB_TOOL:1;ZAIB_TOOL_FIELD:2;` ).
  ENDMETHOD.
  METHOD release_needs_confirmation.
    cut->save_tool( tool = tool( ) is_new = abap_true ).
    TRY.
        cut->set_status( kind = zif_aib_catalog=>lock_kind-tool name = 'test_search' status = 'R' ).
        cl_abap_unit_assert=>fail( ).
      CATCH zcx_aib_tool INTO DATA(error).
        cl_abap_unit_assert=>assert_char_cp( act = error->get_text( ) exp = `*access control*` ).
    ENDTRY.
    cut->set_status( kind = zif_aib_catalog=>lock_kind-tool name = 'test_search' status = 'R' access_is_checked = abap_true ).
    DATA(saved) = cut->read_tool( 'test_search' ).
    cl_abap_unit_assert=>assert_equals( act = saved-row-status exp = 'R' ).
  ENDMETHOD.
  METHOD release_needs_mandatory_filter.
    DATA(open) = tool( ).
    CLEAR open-fields[ 1 ]-role.
    cut->save_tool( tool = open is_new = abap_true ).
    TRY.
        cut->set_status( kind = zif_aib_catalog=>lock_kind-tool name = 'test_search' status = 'R' access_is_checked = abap_true ).
      CATCH zcx_aib_tool INTO DATA(error).
        cl_abap_unit_assert=>assert_char_cp( act = error->get_text( ) exp = `*mandatory filter*` ).
        RETURN.
    ENDTRY.
    cl_abap_unit_assert=>fail( ).
  ENDMETHOD.
  METHOD released_tool_is_checked.
    release_tool( ).
    DATA(changed) = cut->read_tool( 'test_search' ).
    changed-row-status = 'D'. " must not help
    DELETE changed-fields WHERE field_name = 'TOOLSET'.
    TRY.
        cut->save_tool( tool = changed is_new = abap_false access_is_checked = abap_true ).
      CATCH zcx_aib_tool.
        RETURN.
    ENDTRY.
    cl_abap_unit_assert=>fail( ).
  ENDMETHOD.
  METHOD draft_cannot_be_withdrawn.
    cut->save_tool( tool = tool( ) is_new = abap_true ).
    TRY.
        cut->set_status( kind = zif_aib_catalog=>lock_kind-tool name = 'test_search' status = 'X' ).
      CATCH zcx_aib_tool.
        RETURN.
    ENDTRY.
    cl_abap_unit_assert=>fail( ).
  ENDMETHOD.
  METHOD released_tool_is_not_deleted.
    release_tool( ).
    TRY.
        cut->delete( kind = zif_aib_catalog=>lock_kind-tool name = 'test_search' ).
      CATCH zcx_aib_tool.
        RETURN.
    ENDTRY.
    cl_abap_unit_assert=>fail( ).
  ENDMETHOD.
  METHOD deletes_draft_with_fields.
    cut->save_tool( tool = tool( ) is_new = abap_true ).
    CLEAR recorder->log.
    cut->delete( kind = zif_aib_catalog=>lock_kind-tool name = 'test_search' ).
    cl_abap_unit_assert=>assert_initial( cut->list( zif_aib_catalog=>lock_kind-tool ) ).
    SELECT COUNT(*) FROM zaib_tool_field WHERE tool_name = 'test_search' INTO @DATA(count).
    cl_abap_unit_assert=>assert_equals( act = count exp = 0 ).
    cl_abap_unit_assert=>assert_equals( act = recorder->log exp = `ZAIB_TOOL:1;ZAIB_TOOL_FIELD:2;` ).
  ENDMETHOD.
  METHOD used_tool_is_not_deleted.
    cut->save_tool( tool = tool( ) is_new = abap_true ).
    DATA(process) = access( 'P' ).
    process-tools = VALUE #( ( tool_name = 'test_search' enabled = abap_true ) ).
    cut->save_access( access = process is_new = abap_true ).
    TRY.
        cut->delete( kind = zif_aib_catalog=>lock_kind-tool name = 'test_search' ).
      CATCH zcx_aib_tool INTO DATA(error).
        cl_abap_unit_assert=>assert_char_cp( act = error->get_text( ) exp = `*used by access point TEST*` ).
        RETURN.
    ENDTRY.
    cl_abap_unit_assert=>fail( ).
  ENDMETHOD.
  METHOD records_deleted_fields.
    cut->save_tool( tool = tool( ) is_new = abap_true ).
    DATA(changed) = cut->read_tool( 'test_search' ).
    DELETE changed-fields WHERE field_name = 'STATUS'.
    CLEAR recorder->log.
    cut->save_tool( tool = changed is_new = abap_false ).
    cl_abap_unit_assert=>assert_equals( act = recorder->log exp = `ZAIB_TOOL:1;ZAIB_TOOL_FIELD:2;` ).
    DATA(saved) = cut->read_tool( 'test_search' ).
    cl_abap_unit_assert=>assert_equals( act = lines( saved-fields ) exp = 1 ).
  ENDMETHOD.
  METHOD somebody_was_faster.
    cut->save_tool( tool = tool( ) is_new = abap_true ).
    DATA(old) = cut->read_tool( 'test_search' ).
    old-row-last_changed_at = old-row-last_changed_at - 1.
    TRY.
        cut->save_tool( tool = old is_new = abap_false ).
      CATCH zcx_aib_tool INTO DATA(error).
        cl_abap_unit_assert=>assert_char_cp( act = error->get_text( ) exp = `*somebody else*` ).
        RETURN.
    ENDTRY.
    cl_abap_unit_assert=>fail( ).
  ENDMETHOD.
  METHOD name_is_taken.
    cut->save_tool( tool = tool( ) is_new = abap_true ).
    TRY.
        cut->save_tool( tool = tool( ) is_new = abap_true ).
      CATCH zcx_aib_tool.
        RETURN.
    ENDTRY.
    cl_abap_unit_assert=>fail( ).
  ENDMETHOD.
  METHOD closed_client.
    recorder->is_editable = abap_false.
    cl_abap_unit_assert=>assert_char_cp( act = message_of_access( access( ' ' ) ) exp = `*closed*` ).
  ENDMETHOD.
  METHOD unknown_toolset.
    DATA(server) = access( ' ' ).
    server-toolsets = VALUE #( ( toolset = 'OTHER' ) ).
    cl_abap_unit_assert=>assert_char_cp( act = message_of_access( server ) exp = `*OTHER does not exist*` ).
  ENDMETHOD.
  METHOD server_has_toolsets.
    DATA(server) = access( ' ' ).
    server-toolsets = VALUE #( ( toolset = 'TEST' ) ).
    cl_abap_unit_assert=>assert_initial( message_of_access( server ) ).
    DATA(saved) = cut->read_access( 'TEST' ).
    cl_abap_unit_assert=>assert_equals( act = lines( saved-toolsets ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = saved-row-status exp = 'D' ).
    cl_abap_unit_assert=>assert_equals( act = saved-row-langu exp = 'E' ).
  ENDMETHOD.
  METHOD process_has_tools.
    DATA(process) = access( 'P' ).
    process-toolsets = VALUE #( ( toolset = 'TEST' ) ).
    cl_abap_unit_assert=>assert_char_cp( act = message_of_access( process ) exp = `*not toolsets*` ).
  ENDMETHOD.
  METHOD process_only_reads.
    DATA(process) = access( 'P' ).
    process-row-may_write = abap_true.
    cl_abap_unit_assert=>assert_char_cp( act = message_of_access( process ) exp = `*only reads*` ).
  ENDMETHOD.
  METHOD log_levels.
    DATA(server) = access( ' ' ).
    server-row-log_sap = 'X'.
    cl_abap_unit_assert=>assert_char_cp( act = message_of_access( server ) exp = `*log must be*` ).
    server-row-log_sap = zif_aib_catalog=>log_level-none.
    server-row-log_edge = zif_aib_catalog=>log_level-full.
    cl_abap_unit_assert=>assert_initial( message_of_access( server ) ).
    DATA(access) = cut->read_access( 'TEST' ).
    cl_abap_unit_assert=>assert_equals( act = access-row-log_sap exp = 'N' ).
    cl_abap_unit_assert=>assert_equals( act = access-row-log_edge exp = 'F' ).
    DATA(toolset) = cut->read_toolset( 'TEST' ).
    toolset-log_sap = zif_aib_catalog=>log_level-short.
    cut->save_toolset( toolset = toolset is_new = abap_false ).
    toolset = cut->read_toolset( 'TEST' ).
    cl_abap_unit_assert=>assert_equals( act = toolset-log_sap exp = 'S' ).
    toolset-log_edge = 'X'.
    TRY.
        cut->save_toolset( toolset = toolset is_new = abap_false ).
        cl_abap_unit_assert=>fail( ).
      CATCH zcx_aib_tool INTO DATA(error).
        cl_abap_unit_assert=>assert_char_cp( act = error->get_text( ) exp = `*log must be*` ).
    ENDTRY.
  ENDMETHOD.
  METHOD confirmation.
    DATA(new) = tool( ).
    new-row-confirmation = zif_aib_catalog=>confirmation-mandatory.
    cut->save_tool( tool = new is_new = abap_true ).
    DATA(saved) = cut->read_tool( 'test_search' ).
    cl_abap_unit_assert=>assert_equals( act = saved-row-confirmation exp = zif_aib_catalog=>confirmation-mandatory ).
    saved-row-confirmation = 'X'.
    TRY.
        cut->save_tool( tool = saved is_new = abap_false ).
        cl_abap_unit_assert=>fail( ).
      CATCH zcx_aib_tool INTO DATA(error).
        cl_abap_unit_assert=>assert_char_cp( act = error->get_text( ) exp = `The confirmation*` ).
    ENDTRY.
  ENDMETHOD.
  METHOD skill_lifecycle.
    DATA(skill) = VALUE zaib_skill( skill_name = 'check-orders' toolset = 'TEST' description = 'Test' status = 'R'
                                    body = `# Steps` ).
    cut->save_skill( skill = skill is_new = abap_true ).
    cl_abap_unit_assert=>assert_equals( act = cut->read_skill( 'check-orders' )-status exp = 'D' ).
    cl_abap_unit_assert=>assert_equals( act = recorder->log exp = `ZAIB_SKILL:1;` ).
    DATA(entries) = cut->list( zcl_aib_maintain=>kind_skill ).
    cl_abap_unit_assert=>assert_equals( act = entries[ 1 ]-name exp = 'check-orders' ).
    cut->set_status( kind = zcl_aib_maintain=>kind_skill name = 'check-orders' status = 'R' ).
    cl_abap_unit_assert=>assert_equals( act = cut->read_skill( 'check-orders' )-status exp = 'R' ).
    TRY.
        cut->delete( kind = zcl_aib_maintain=>kind_skill name = 'check-orders' ).
        cl_abap_unit_assert=>fail( ).
      CATCH zcx_aib_tool INTO DATA(error).
        cl_abap_unit_assert=>assert_char_cp( act = error->get_text( ) exp = `*not a draft*` ).
    ENDTRY.
    cut->set_status( kind = zcl_aib_maintain=>kind_skill name = 'check-orders' status = 'D' ).
    cut->set_status( kind = zif_aib_catalog=>lock_kind-toolset name = 'TEST' status = 'D' ).
    TRY.
        cut->delete( kind = zif_aib_catalog=>lock_kind-toolset name = 'TEST' ).
        cl_abap_unit_assert=>fail( ).
      CATCH zcx_aib_tool INTO error.
        cl_abap_unit_assert=>assert_char_cp( act = error->get_text( ) exp = `*skill check-orders*` ).
    ENDTRY.
    cut->delete( kind = zcl_aib_maintain=>kind_skill name = 'check-orders' ).
    cl_abap_unit_assert=>assert_initial( cut->list( zcl_aib_maintain=>kind_skill ) ).
  ENDMETHOD.
  METHOD skill_is_checked.
    DATA(skill) = VALUE zaib_skill( skill_name = 'Check_Orders' toolset = 'TEST' description = 'Test' ).
    TRY.
        cut->save_skill( skill = skill is_new = abap_true ).
        cl_abap_unit_assert=>fail( ).
      CATCH zcx_aib_tool INTO DATA(error).
        cl_abap_unit_assert=>assert_char_cp( act = error->get_text( ) exp = `*name*` ).
    ENDTRY.
    skill-skill_name = 'check-orders'.
    cut->save_skill( skill = skill is_new = abap_true ).
    TRY.
        cut->set_status( kind = zcl_aib_maintain=>kind_skill name = 'check-orders' status = 'R' ).
        cl_abap_unit_assert=>fail( ).
      CATCH zcx_aib_tool INTO error.
        cl_abap_unit_assert=>assert_char_cp( act = error->get_text( ) exp = `*text*` ).
    ENDTRY.
  ENDMETHOD.
  METHOD data_protection.
    release_tool( ).
    DATA(toolset) = cut->read_toolset( 'TEST' ).
    toolset-is_protected = abap_true.
    TRY.
        cut->save_toolset( toolset = toolset is_new = abap_false ).
        cl_abap_unit_assert=>fail( ).
      CATCH zcx_aib_tool INTO DATA(error).
        cl_abap_unit_assert=>assert_char_cp( act = error->get_text( ) exp = `Data protection*test_search*` ).
    ENDTRY.
    DATA(complete) = cut->read_tool( 'test_search' ).
    complete-fields[ field_name = 'TOOLSET' ]-protection = 'P'.
    complete-fields[ field_name = 'TOOLSET' ]-protection_type = 'TOOLSET'.
    complete-fields[ field_name = 'STATUS' ]-protection = 'C'.
    cut->save_tool( tool = complete is_new = abap_false access_is_checked = abap_true ).
    cut->save_toolset( toolset = toolset is_new = abap_false ).
    toolset = cut->read_toolset( 'TEST' ).
    cl_abap_unit_assert=>assert_equals( act = toolset-is_protected exp = abap_true ).
    " From now on no field may be left open
    complete = cut->read_tool( 'test_search' ).
    CLEAR complete-fields[ field_name = 'STATUS' ]-protection.
    TRY.
        cut->save_tool( tool = complete is_new = abap_false access_is_checked = abap_true ).
        cl_abap_unit_assert=>fail( ).
      CATCH zcx_aib_tool INTO error.
        cl_abap_unit_assert=>assert_char_cp( act = error->get_text( ) exp = `Field STATUS: decide*` ).
    ENDTRY.
  ENDMETHOD.
  METHOD view_fields_only_once.
    DATA(extended) = tool( ).
    extended-fields[ 1 ]-field_name = 'TOOLSET'.
    cut->add_view_fields( CHANGING tool = extended ).
    DATA(count) = lines( extended-fields ).
    cl_abap_unit_assert=>assert_true( xsdbool( count > 2 ) ).
    cut->add_view_fields( CHANGING tool = extended ).
    cl_abap_unit_assert=>assert_equals( act = lines( extended-fields ) exp = count ).
  ENDMETHOD.
  METHOD locks_with_exact_name.
    cut->lock( kind = zif_aib_catalog=>lock_kind-toolset name = 'test' reason = 'Test' ).
    DATA(locks) = cut->list_locks( ).
    cl_abap_unit_assert=>assert_equals( act = locks[ 1 ]-object_name exp = 'TEST' ).
    cut->unlock( kind = zif_aib_catalog=>lock_kind-toolset name = 'TEST' ).
    cl_abap_unit_assert=>assert_initial( cut->list_locks( ) ).
  ENDMETHOD.
  METHOD locks_only_existing.
    TRY.
        cut->lock( kind = zif_aib_catalog=>lock_kind-tool name = 'nothing' reason = 'Test' ).
      CATCH zcx_aib_tool.
        RETURN.
    ENDTRY.
    cl_abap_unit_assert=>fail( ).
  ENDMETHOD.
ENDCLASS.
