*&---------------------------------------------------------------------*
*& Maintains toolsets, tools, skills, access points and locks in SAP GUI.
*& Only lists and input windows, all rules are in ZCL_AIB_MAINTAIN.
*&---------------------------------------------------------------------*
REPORT zaib_maintain LINE-SIZE 132 NO STANDARD PAGE HEADING.

PARAMETERS p_access RADIOBUTTON GROUP kind DEFAULT 'X'.
PARAMETERS p_tset RADIOBUTTON GROUP kind.
PARAMETERS p_tool RADIOBUTTON GROUP kind.
PARAMETERS p_skil RADIOBUTTON GROUP kind.
PARAMETERS p_lock RADIOBUTTON GROUP kind.

* Toolset
SELECTION-SCREEN BEGIN OF SCREEN 1100 AS WINDOW TITLE t_1100.
PARAMETERS ps_name TYPE zaib_toolset-toolset MODIF ID key.
PARAMETERS ps_desc TYPE zaib_toolset-description LOWER CASE.
PARAMETERS ps_resp TYPE zaib_toolset-responsible LOWER CASE.
PARAMETERS ps_lsap TYPE zaib_toolset-log_sap AS LISTBOX VISIBLE LENGTH 35.
PARAMETERS ps_ledg TYPE zaib_toolset-log_edge AS LISTBOX VISIBLE LENGTH 35.
PARAMETERS ps_prot TYPE zaib_toolset-is_protected AS CHECKBOX.
SELECTION-SCREEN END OF SCREEN 1100.

* Tool
SELECTION-SCREEN BEGIN OF SCREEN 1200 AS WINDOW TITLE t_1200.
PARAMETERS pt_name TYPE zaib_tool-tool_name LOWER CASE MODIF ID key.
PARAMETERS pt_tset TYPE zaib_tool-toolset.
PARAMETERS pt_sour TYPE zaib_tool-source.
PARAMETERS pt_clas TYPE zaib_tool-class_name.
PARAMETERS pt_rows TYPE zaib_tool-max_rows.
PARAMETERS pt_conf TYPE zaib_tool-confirmation AS LISTBOX VISIBLE LENGTH 35.
PARAMETERS pt_view TYPE zaib_tool-result_view AS LISTBOX VISIBLE LENGTH 35.
PARAMETERS pt_mode TYPE zaib_tool-run_mode AS LISTBOX VISIBLE LENGTH 35.
PARAMETERS pt_desc TYPE zaib_tool-description LOWER CASE VISIBLE LENGTH 80.
SELECTION-SCREEN END OF SCREEN 1200.

* Field of a tool
SELECTION-SCREEN BEGIN OF SCREEN 1300 AS WINDOW TITLE t_1300.
PARAMETERS pf_name TYPE zaib_tool_field-field_name MODIF ID key.
PARAMETERS pf_pos TYPE zaib_tool_field-pos.
PARAMETERS pf_json TYPE zaib_tool_field-json_name LOWER CASE.
PARAMETERS pf_text TYPE zaib_tool_field-text LOWER CASE VISIBLE LENGTH 80.
PARAMETERS pf_alph TYPE zaib_tool_field-is_alpha AS CHECKBOX.
PARAMETERS pf_prot TYPE zaib_tool_field-protection AS LISTBOX VISIBLE LENGTH 35.
PARAMETERS pf_ptyp TYPE zaib_tool_field-protection_type.
SELECTION-SCREEN SKIP.
PARAMETERS pf_out RADIOBUTTON GROUP role.
PARAMETERS pf_mand RADIOBUTTON GROUP role.
PARAMETERS pf_opt RADIOBUTTON GROUP role.
SELECTION-SCREEN SKIP.
PARAMETERS pf_one RADIOBUTTON GROUP filt.
PARAMETERS pf_rang RADIOBUTTON GROUP filt.
PARAMETERS pf_list RADIOBUTTON GROUP filt.
SELECTION-SCREEN END OF SCREEN 1300.

* Access point
SELECTION-SCREEN BEGIN OF SCREEN 1400 AS WINDOW TITLE t_1400.
PARAMETERS pa_name TYPE zaib_access-access_id MODIF ID key.
PARAMETERS pa_serv RADIOBUTTON GROUP akin MODIF ID key.
PARAMETERS pa_proc RADIOBUTTON GROUP akin MODIF ID key.
PARAMETERS pa_desc TYPE zaib_access-description LOWER CASE.
PARAMETERS pa_resp TYPE zaib_access-responsible LOWER CASE.
PARAMETERS pa_lang TYPE zaib_access-langu.
PARAMETERS pa_call TYPE zaib_access-calls_per_min.
PARAMETERS pa_writ TYPE zaib_access-may_write AS CHECKBOX.
PARAMETERS pa_lsap TYPE zaib_access-log_sap AS LISTBOX VISIBLE LENGTH 35.
PARAMETERS pa_ledg TYPE zaib_access-log_edge AS LISTBOX VISIBLE LENGTH 35.
SELECTION-SCREEN END OF SCREEN 1400.

* Toolset or tool of an access point
SELECTION-SCREEN BEGIN OF SCREEN 1500 AS WINDOW TITLE t_1500.
PARAMETERS pg_name TYPE zaib_acc_tool-tool_name LOWER CASE.
SELECTION-SCREEN END OF SCREEN 1500.

* Lock
SELECTION-SCREEN BEGIN OF SCREEN 1600 AS WINDOW TITLE t_1600.
PARAMETERS pl_acc RADIOBUTTON GROUP lkin DEFAULT 'X'.
PARAMETERS pl_tset RADIOBUTTON GROUP lkin.
PARAMETERS pl_tool RADIOBUTTON GROUP lkin.
PARAMETERS pl_name TYPE zaib_lock-object_name LOWER CASE.
PARAMETERS pl_reas TYPE zaib_lock-reason LOWER CASE VISIBLE LENGTH 80.
SELECTION-SCREEN END OF SCREEN 1600.

* Skill
SELECTION-SCREEN BEGIN OF SCREEN 1700 AS WINDOW TITLE t_1700.
PARAMETERS pk_name TYPE zaib_skill-skill_name LOWER CASE MODIF ID key.
PARAMETERS pk_tset TYPE zaib_skill-toolset.
PARAMETERS pk_desc TYPE zaib_skill-description LOWER CASE VISIBLE LENGTH 80.
SELECTION-SCREEN END OF SCREEN 1700.

CONSTANTS:
  BEGIN OF page,
    list   TYPE c LENGTH 1 VALUE 'L',
    detail TYPE c LENGTH 1 VALUE 'D',
  END OF page.
* What the list shows
DATA current_page TYPE c LENGTH 1.
DATA current_kind TYPE zcl_aib_maintain=>ty_kind.
DATA current_name TYPE zcl_aib_maintain=>ty_entry_name.
DATA is_new TYPE abap_bool.
DATA maintain TYPE REF TO zcl_aib_maintain.
DATA recorder TYPE REF TO zif_aib_recorder.
DATA failure TYPE REF TO zcx_aib_tool.
DATA list TYPE REF TO zcl_aib_list.

AT SELECTION-SCREEN OUTPUT.
  LOOP AT SCREEN INTO DATA(field).
    IF field-group1 = 'KEY' AND is_new = abap_false.
      field-input = '0'.
      MODIFY SCREEN FROM field.
    ENDIF.
  ENDLOOP.
  CASE sy-dynnr.
    WHEN '1100'.
      PERFORM set_log_levels USING 'PS_LSAP'.
      PERFORM set_log_levels USING 'PS_LEDG'.
    WHEN '1200'.
      PERFORM set_confirmations USING 'PT_CONF'.
      PERFORM set_result_views USING 'PT_VIEW'.
      PERFORM set_run_modes USING 'PT_MODE'.
    WHEN '1300'.
      PERFORM set_protections USING 'PF_PROT'.
    WHEN '1400'.
      PERFORM set_log_levels USING 'PA_LSAP'.
      PERFORM set_log_levels USING 'PA_LEDG'.
  ENDCASE.

START-OF-SELECTION.
  current_kind = COND #( WHEN p_access = abap_true THEN zif_aib_catalog=>lock_kind-access
                         WHEN p_tset = abap_true   THEN zif_aib_catalog=>lock_kind-toolset
                         WHEN p_tool = abap_true   THEN zif_aib_catalog=>lock_kind-tool
                         WHEN p_skil = abap_true   THEN zcl_aib_maintain=>kind_skill
                         WHEN p_lock = abap_true   THEN space ).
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
  maintain = NEW zcl_aib_maintain( recorder ).
ENDFORM.

FORM run_action USING iv_action TYPE string iv_child TYPE string.
  PERFORM start_step.
  is_new = abap_false.
  TRY.
      CASE iv_action.
        WHEN 'LIST'.
          current_page = page-list.
        WHEN 'OPEN'.
          current_name = iv_child.
          current_page = page-detail.
        WHEN 'NEW'.
          is_new = abap_true.
          CASE current_kind.
            WHEN zif_aib_catalog=>lock_kind-toolset.
              PERFORM edit_toolset.
            WHEN zif_aib_catalog=>lock_kind-tool.
              PERFORM edit_tool.
            WHEN zcl_aib_maintain=>kind_skill.
              PERFORM edit_skill.
            WHEN zif_aib_catalog=>lock_kind-access.
              PERFORM edit_access.
            WHEN OTHERS.
              PERFORM add_lock.
          ENDCASE.
        WHEN 'CHANGE'.
          CASE current_kind.
            WHEN zif_aib_catalog=>lock_kind-toolset.
              PERFORM edit_toolset.
            WHEN zif_aib_catalog=>lock_kind-tool.
              PERFORM edit_tool.
            WHEN zcl_aib_maintain=>kind_skill.
              PERFORM edit_skill.
            WHEN zif_aib_catalog=>lock_kind-access.
              PERFORM edit_access.
          ENDCASE.
        WHEN 'STATUS'.
          PERFORM change_status USING iv_child.
        WHEN 'DELETE'.
          PERFORM delete_entry.
        WHEN 'FIELDS'.
          PERFORM add_fields.
        WHEN 'FIELD'.
          PERFORM edit_field USING iv_child.
        WHEN 'FIELDDEL'.
          PERFORM delete_field USING iv_child.
        WHEN 'TEXT'.
          PERFORM edit_instructions.
        WHEN 'ASSIGN'.
          PERFORM assign.
        WHEN 'UNASSIGN' OR 'SWITCH' OR 'MANDATORY'.
          PERFORM change_assignment USING iv_action iv_child.
        WHEN 'UNLOCK'.
          PERFORM remove_lock USING iv_child.
      ENDCASE.
    CATCH zcx_aib_tool INTO failure.
      PERFORM show_failure.
  ENDTRY.
  " The new list replaces the old one, so Back always leads to the selection screen
  sy-lsind = 0.
  IF current_page = page-detail.
    PERFORM write_detail.
  ELSE.
    PERFORM write_list.
  ENDIF.
ENDFORM.

FORM show_failure.
  ROLLBACK WORK.
  DATA(text) = failure->get_text( ).
  MESSAGE text TYPE 'I' DISPLAY LIKE 'E'.
  " The rollback released the locks, and the request is asked for again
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

FORM edit_toolset RAISING zcx_aib_tool.
  DATA row TYPE zaib_toolset.
  t_1100 = 'Toolset'.
  IF is_new = abap_false.
    row = maintain->read_toolset( CONV #( current_name ) ).
  ENDIF.
  ps_name = row-toolset.
  ps_desc = row-description.
  ps_resp = row-responsible.
  ps_lsap = row-log_sap.
  ps_ledg = row-log_edge.
  ps_prot = row-is_protected.
  DO.
    CALL SELECTION-SCREEN 1100 STARTING AT 5 3.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    row-toolset = ps_name.
    row-description = ps_desc.
    row-responsible = ps_resp.
    row-log_sap = ps_lsap.
    row-log_edge = ps_ledg.
    row-is_protected = ps_prot.
    TRY.
        maintain->save_toolset( toolset = row is_new = is_new ).
        PERFORM commit.
        current_name = row-toolset.
        current_page = page-detail.
        RETURN.
      CATCH zcx_aib_tool INTO failure.
        PERFORM show_failure.
    ENDTRY.
  ENDDO.
ENDFORM.

FORM edit_tool RAISING zcx_aib_tool.
  DATA tool TYPE zcl_aib_maintain=>ty_tool.
  t_1200 = 'Tool'.
  IF is_new = abap_false.
    tool = maintain->read_tool( CONV #( current_name ) ).
  ELSE.
    tool-row-class_name = zcl_aib_tool_check=>view_handler.
    tool-row-max_rows = 50.
  ENDIF.
  pt_name = tool-row-tool_name.
  pt_tset = tool-row-toolset.
  pt_sour = tool-row-source.
  pt_clas = tool-row-class_name.
  pt_rows = tool-row-max_rows.
  pt_conf = tool-row-confirmation.
  pt_view = tool-row-result_view.
  pt_mode = tool-row-run_mode.
  pt_desc = tool-row-description.
  DO.
    CALL SELECTION-SCREEN 1200 STARTING AT 5 3.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    tool-row-tool_name = pt_name.
    tool-row-toolset = pt_tset.
    tool-row-source = pt_sour.
    tool-row-class_name = pt_clas.
    tool-row-max_rows = pt_rows.
    tool-row-confirmation = pt_conf.
    tool-row-result_view = pt_view.
    tool-row-run_mode = pt_mode.
    tool-row-description = pt_desc.
    TRY.
        PERFORM save_tool USING tool.
        current_name = tool-row-tool_name.
        current_page = page-detail.
        RETURN.
      CATCH zcx_aib_tool INTO failure.
        PERFORM show_failure.
    ENDTRY.
  ENDDO.
ENDFORM.

FORM edit_skill RAISING zcx_aib_tool.
  DATA skill TYPE zaib_skill.
  t_1700 = 'Skill'.
  IF is_new = abap_false.
    skill = maintain->read_skill( current_name ).
  ENDIF.
  pk_name = skill-skill_name.
  pk_tset = skill-toolset.
  pk_desc = skill-description.
  DO.
    CALL SELECTION-SCREEN 1700 STARTING AT 5 3.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    skill-skill_name = pk_name.
    skill-toolset = pk_tset.
    skill-description = pk_desc.
    TRY.
        maintain->save_skill( skill = skill is_new = is_new ).
        PERFORM commit.
        current_name = skill-skill_name.
        current_page = page-detail.
        RETURN.
      CATCH zcx_aib_tool INTO failure.
        PERFORM show_failure.
    ENDTRY.
  ENDDO.
ENDFORM.

FORM save_tool USING is_tool TYPE zcl_aib_maintain=>ty_tool RAISING zcx_aib_tool.
  DATA is_checked TYPE abap_bool.
  PERFORM confirm_access_check USING is_tool-row is_tool-row-status CHANGING is_checked.
  maintain->save_tool( tool = is_tool is_new = is_new access_is_checked = is_checked ).
  PERFORM commit.
ENDFORM.

* Asks only if the system cannot tell that the view is protected
FORM confirm_access_check USING is_tool TYPE zaib_tool iv_status TYPE zaib_tool-status
                          CHANGING cv_checked TYPE abap_bool.
  cv_checked = abap_false.
  IF maintain->needs_access_check( tool = is_tool status = iv_status ) = abap_true.
    DATA(question) = |Without an access control (DCL) everybody who may use the tool sees all rows of { is_tool-source }. |
                  && |Have you checked that the view has one?|.
    PERFORM confirm USING question CHANGING cv_checked.
  ENDIF.
ENDFORM.

FORM confirm USING iv_question TYPE string CHANGING cv_yes TYPE abap_bool.
  DATA answer TYPE c LENGTH 1.
  CALL FUNCTION 'POPUP_TO_CONFIRM'
    EXPORTING
      titlebar              = 'AI Bridge'
      text_question         = iv_question
      text_button_1         = 'Yes'
      text_button_2         = 'No'
      default_button        = '2'
      display_cancel_button = abap_false
    IMPORTING
      answer                = answer
    EXCEPTIONS
      OTHERS                = 1.
  cv_yes = xsdbool( sy-subrc = 0 AND answer = '1' ).
ENDFORM.

FORM add_fields RAISING zcx_aib_tool.
  DATA(tool) = maintain->read_tool( CONV #( current_name ) ).
  " On a released tool the new fields would be offered to the AI at once, without a look at them
  IF zcl_aib_tool_check=>is_callable( tool-row-status ) = abap_true.
    MESSAGE 'Set the tool back to draft first' TYPE 'S' DISPLAY LIKE 'E'.
    RETURN.
  ENDIF.
  maintain->add_view_fields( CHANGING tool = tool ).
  PERFORM save_tool USING tool.
ENDFORM.

FORM edit_field USING iv_field TYPE csequence RAISING zcx_aib_tool.
  t_1300 = 'Field'.
  DATA(tool) = maintain->read_tool( CONV #( current_name ) ).
  READ TABLE tool-fields ASSIGNING FIELD-SYMBOL(<field>) WITH KEY field_name = iv_field.
  IF sy-subrc <> 0.
    RETURN.
  ENDIF.
  pf_name = <field>-field_name.
  pf_pos = <field>-pos.
  pf_json = <field>-json_name.
  pf_text = <field>-text.
  pf_alph = <field>-is_alpha.
  pf_prot = <field>-protection.
  pf_ptyp = <field>-protection_type.
  pf_mand = xsdbool( <field>-role = 'R' ).
  pf_opt = xsdbool( <field>-role = 'O' ).
  pf_out = xsdbool( <field>-role IS INITIAL ).
  pf_rang = xsdbool( <field>-filter_kind = 'R' ).
  pf_list = xsdbool( <field>-filter_kind = 'L' ).
  pf_one = xsdbool( <field>-filter_kind IS INITIAL ).
  DO.
    CALL SELECTION-SCREEN 1300 STARTING AT 5 3.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    <field>-pos = pf_pos.
    <field>-json_name = pf_json.
    <field>-text = pf_text.
    <field>-is_alpha = pf_alph.
    <field>-protection = pf_prot.
    <field>-protection_type = pf_ptyp.
    <field>-role = COND #( WHEN pf_mand = abap_true THEN 'R' WHEN pf_opt = abap_true THEN 'O' ).
    <field>-filter_kind = COND #( WHEN <field>-role IS INITIAL THEN space
                                  WHEN pf_rang = abap_true THEN 'R'
                                  WHEN pf_list = abap_true THEN 'L' ).
    TRY.
        PERFORM save_tool USING tool.
        RETURN.
      CATCH zcx_aib_tool INTO failure.
        PERFORM show_failure.
    ENDTRY.
  ENDDO.
ENDFORM.

FORM delete_field USING iv_field TYPE csequence RAISING zcx_aib_tool.
  DATA(tool) = maintain->read_tool( CONV #( current_name ) ).
  DELETE tool-fields WHERE field_name = iv_field.
  PERFORM save_tool USING tool.
ENDFORM.

FORM edit_access RAISING zcx_aib_tool.
  DATA access TYPE zcl_aib_maintain=>ty_access.
  t_1400 = 'Access Point'.
  IF is_new = abap_false.
    access = maintain->read_access( CONV #( current_name ) ).
  ELSE.
    access-row-langu = 'E'.
    access-row-calls_per_min = zcl_aib_limiter=>default_calls.
  ENDIF.
  pa_name = access-row-access_id.
  pa_proc = xsdbool( access-row-kind = zif_aib_catalog=>kind-process ).
  pa_serv = xsdbool( access-row-kind = zif_aib_catalog=>kind-server ).
  pa_desc = access-row-description.
  pa_resp = access-row-responsible.
  pa_lang = access-row-langu.
  pa_call = access-row-calls_per_min.
  pa_writ = access-row-may_write.
  pa_lsap = access-row-log_sap.
  pa_ledg = access-row-log_edge.
  DO.
    CALL SELECTION-SCREEN 1400 STARTING AT 5 3.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    access-row-access_id = pa_name.
    access-row-kind = COND #( WHEN pa_proc = abap_true THEN zif_aib_catalog=>kind-process
                              ELSE zif_aib_catalog=>kind-server ).
    access-row-description = pa_desc.
    access-row-responsible = pa_resp.
    access-row-langu = pa_lang.
    access-row-calls_per_min = pa_call.
    access-row-may_write = pa_writ.
    access-row-log_sap = pa_lsap.
    access-row-log_edge = pa_ledg.
    TRY.
        maintain->save_access( access = access is_new = is_new ).
        PERFORM commit.
        current_name = access-row-access_id.
        current_page = page-detail.
        RETURN.
      CATCH zcx_aib_tool INTO failure.
        PERFORM show_failure.
    ENDTRY.
  ENDDO.
ENDFORM.

* In the editor of SAP GUI. Without a change nothing is saved, because its line breaks would be saved too.
FORM edit_text USING iv_title TYPE csequence CHANGING cv_text TYPE string cv_changed TYPE abap_bool.
  DATA editor_lines TYPE STANDARD TABLE OF char100.
  DATA title TYPE c LENGTH 60.
  cv_changed = abap_false.
  title = iv_title.
  LOOP AT zcl_aib_list=>split_text( text = cv_text width = 100 ) INTO DATA(text).
    APPEND CONV #( text ) TO editor_lines.
  ENDLOOP.
  DATA(old_lines) = editor_lines.
  CALL FUNCTION 'TERM_CONTROL_EDIT'
    EXPORTING
      titel          = title
      langu          = sy-langu
    TABLES
      textlines      = editor_lines
    EXCEPTIONS
      user_cancelled = 1
      OTHERS         = 2.
  IF sy-subrc <> 0 OR editor_lines = old_lines.
    RETURN.
  ENDIF.
  cv_text = concat_lines_of( table = editor_lines sep = cl_abap_char_utilities=>newline ).
  cv_changed = abap_true.
ENDFORM.

FORM edit_instructions RAISING zcx_aib_tool.
  DATA is_changed TYPE abap_bool.
  IF current_kind = zcl_aib_maintain=>kind_skill.
    DATA(skill) = maintain->read_skill( current_name ).
    PERFORM edit_text USING 'Text of the Skill' CHANGING skill-body is_changed.
    IF is_changed = abap_true.
      maintain->save_skill( skill = skill is_new = abap_false ).
      PERFORM commit.
    ENDIF.
    RETURN.
  ENDIF.
  DATA(access) = maintain->read_access( CONV #( current_name ) ).
  PERFORM edit_text USING 'Instructions for the Model' CHANGING access-row-instructions is_changed.
  IF is_changed = abap_true.
    maintain->save_access( access = access is_new = abap_false ).
    PERFORM commit.
  ENDIF.
ENDFORM.

FORM assign RAISING zcx_aib_tool.
  DATA(access) = maintain->read_access( CONV #( current_name ) ).
  DATA(saved_access) = access.
  DATA(is_process) = xsdbool( access-row-kind = zif_aib_catalog=>kind-process ).
  t_1500 = COND #( WHEN is_process = abap_true THEN 'Add Tool' ELSE 'Add Toolset' ).
  CLEAR pg_name.
  DO.
    CALL SELECTION-SCREEN 1500 STARTING AT 5 3.
    IF sy-subrc <> 0 OR pg_name IS INITIAL.
      RETURN.
    ENDIF.
    access = saved_access.
    TRY.
        IF is_process = abap_true.
          DELETE access-tools WHERE tool_name = pg_name.
          APPEND VALUE #( tool_name = pg_name enabled = abap_true ) TO access-tools.
        ELSE.
          pg_name = to_upper( pg_name ).
          DELETE access-toolsets WHERE toolset = pg_name.
          APPEND VALUE #( toolset = pg_name ) TO access-toolsets.
        ENDIF.
        maintain->save_access( access = access is_new = abap_false ).
        PERFORM commit.
        RETURN.
      CATCH zcx_aib_tool INTO failure.
        PERFORM show_failure.
    ENDTRY.
  ENDDO.
ENDFORM.

FORM change_assignment USING iv_action TYPE csequence iv_name TYPE csequence RAISING zcx_aib_tool.
  DATA(access) = maintain->read_access( CONV #( current_name ) ).
  IF iv_action = 'UNASSIGN'.
    DELETE access-toolsets WHERE toolset = iv_name.
    DELETE access-tools WHERE tool_name = iv_name.
  ELSE.
    READ TABLE access-tools ASSIGNING FIELD-SYMBOL(<tool>) WITH KEY tool_name = iv_name.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    IF iv_action = 'SWITCH'.
      <tool>-enabled = xsdbool( <tool>-enabled = abap_false ).
    ELSE.
      <tool>-mandatory = xsdbool( <tool>-mandatory = abap_false ).
    ENDIF.
  ENDIF.
  maintain->save_access( access = access is_new = abap_false ).
  PERFORM commit.
ENDFORM.

FORM change_status USING iv_status TYPE csequence RAISING zcx_aib_tool.
  DATA is_checked TYPE abap_bool.
  IF current_kind = zif_aib_catalog=>lock_kind-tool.
    DATA(tool) = maintain->read_tool( CONV #( current_name ) ).
    DATA(new_status) = CONV zaib_tool-status( iv_status ).
    PERFORM confirm_access_check USING tool-row new_status CHANGING is_checked.
  ENDIF.
  maintain->set_status( kind              = current_kind
                        name              = current_name
                        status            = CONV #( iv_status )
                        access_is_checked = is_checked ).
  PERFORM commit.
ENDFORM.

FORM delete_entry RAISING zcx_aib_tool.
  DATA is_confirmed TYPE abap_bool.
  DATA(question) = |Delete { current_name }?|.
  PERFORM confirm USING question CHANGING is_confirmed.
  IF is_confirmed = abap_false.
    RETURN.
  ENDIF.
  maintain->delete( kind = current_kind name = current_name ).
  PERFORM commit.
  current_page = page-list.
ENDFORM.

FORM add_lock.
  t_1600 = 'Lock'.
  CLEAR: pl_name, pl_reas.
  DO.
    CALL SELECTION-SCREEN 1600 STARTING AT 5 3.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    TRY.
        maintain->lock( kind   = COND #( WHEN pl_acc = abap_true  THEN zif_aib_catalog=>lock_kind-access
                                         WHEN pl_tset = abap_true THEN zif_aib_catalog=>lock_kind-toolset
                                         WHEN pl_tool = abap_true THEN zif_aib_catalog=>lock_kind-tool )
                        name   = pl_name
                        reason = pl_reas ).
        PERFORM commit.
        RETURN.
      CATCH zcx_aib_tool INTO failure.
        PERFORM show_failure.
    ENDTRY.
  ENDDO.
ENDFORM.

* IV_LOCK is the kind, followed by the name
FORM remove_lock USING iv_lock TYPE csequence RAISING zcx_aib_tool.
  maintain->unlock( kind = CONV #( substring( val = iv_lock len = 1 ) )
                    name = CONV #( substring( val = iv_lock off = 1 ) ) ).
  PERFORM commit.
ENDFORM.

*&---------------------------------------------------------------------*
*& Lists
*&---------------------------------------------------------------------*
FORM status_text USING iv_status TYPE csequence CHANGING cv_text TYPE string.
  cv_text = SWITCH #( iv_status
    WHEN zif_aib_catalog=>status-draft      THEN `Draft`
    WHEN zif_aib_catalog=>status-released   THEN `Released`
    WHEN zif_aib_catalog=>status-deprecated THEN `Deprecated`
    WHEN zif_aib_catalog=>status-removed    THEN `Withdrawn` ).
ENDFORM.

FORM log_level_text USING iv_level TYPE csequence iv_empty TYPE csequence CHANGING cv_text TYPE string.
  cv_text = SWITCH #( iv_level
    WHEN zif_aib_catalog=>log_level-full  THEN `Full, with arguments`
    WHEN zif_aib_catalog=>log_level-short THEN `Short, without arguments`
    WHEN zif_aib_catalog=>log_level-none  THEN `None, only errors and writing`
    ELSE iv_empty ).
ENDFORM.

* The empty line of the list box stands for: not set
FORM set_log_levels USING iv_field TYPE csequence.
  DATA values TYPE vrm_values.
  DATA text TYPE string.
  DATA(levels) = zif_aib_catalog=>log_level.
  DO 3 TIMES.
    ASSIGN COMPONENT sy-index OF STRUCTURE levels TO FIELD-SYMBOL(<level>).
    PERFORM log_level_text USING <level> '' CHANGING text.
    APPEND VALUE #( key = <level> text = text ) TO values.
  ENDDO.
  PERFORM set_list_box USING iv_field values.
ENDFORM.

FORM protection_text USING iv_protection TYPE csequence CHANGING cv_text TYPE string.
  cv_text = SWITCH #( iv_protection
    WHEN zcl_aib_tool_view=>protection-clear       THEN `Real value`
    WHEN zcl_aib_tool_view=>protection-placeholder THEN `Placeholder`
    WHEN zcl_aib_tool_view=>protection-name        THEN `Name, only for the person`
    WHEN zcl_aib_tool_view=>protection-rough       THEN `Roughly`
    WHEN zcl_aib_tool_view=>protection-hidden      THEN `Hidden` ).
ENDFORM.

* The empty line of the list box stands for: not decided
FORM set_protections USING iv_field TYPE csequence.
  DATA values TYPE vrm_values.
  DATA text TYPE string.
  DATA(protections) = zcl_aib_tool_view=>protection.
  DO.
    ASSIGN COMPONENT sy-index OF STRUCTURE protections TO FIELD-SYMBOL(<protection>).
    IF sy-subrc <> 0.
      EXIT.
    ENDIF.
    IF <protection> IS INITIAL.
      CONTINUE.
    ENDIF.
    PERFORM protection_text USING <protection> CHANGING text.
    APPEND VALUE #( key = <protection> text = text ) TO values.
  ENDDO.
  PERFORM set_list_box USING iv_field values.
ENDFORM.

FORM confirmation_text USING iv_confirmation TYPE csequence CHANGING cv_text TYPE string.
  cv_text = SWITCH #( iv_confirmation
    WHEN zif_aib_catalog=>confirmation-mandatory THEN `Always, otherwise do not run`
    WHEN zif_aib_catalog=>confirmation-in_sap    THEN `Always, approval on a page in SAP`
    WHEN zif_aib_catalog=>confirmation-never     THEN `Never`
    ELSE `If the client can ask` ).
ENDFORM.

* The empty line of the list box stands for: if the client can ask
FORM set_confirmations USING iv_field TYPE csequence.
  DATA values TYPE vrm_values.
  DATA text TYPE string.
  PERFORM confirmation_text USING zif_aib_catalog=>confirmation-mandatory CHANGING text.
  APPEND VALUE #( key = zif_aib_catalog=>confirmation-mandatory text = text ) TO values.
  PERFORM confirmation_text USING zif_aib_catalog=>confirmation-in_sap CHANGING text.
  APPEND VALUE #( key = zif_aib_catalog=>confirmation-in_sap text = text ) TO values.
  PERFORM confirmation_text USING zif_aib_catalog=>confirmation-never CHANGING text.
  APPEND VALUE #( key = zif_aib_catalog=>confirmation-never text = text ) TO values.
  PERFORM set_list_box USING iv_field values.
ENDFORM.

FORM result_view_text USING iv_view TYPE csequence CHANGING cv_text TYPE string.
  cv_text = SWITCH #( iv_view
    WHEN zif_aib_catalog=>result_view-table THEN `Also as a table in the chat`
    ELSE `Only in the answer of the model` ).
ENDFORM.

* The empty line of the list box stands for: only in the answer
FORM set_result_views USING iv_field TYPE csequence.
  DATA values TYPE vrm_values.
  DATA text TYPE string.
  PERFORM result_view_text USING zif_aib_catalog=>result_view-table CHANGING text.
  APPEND VALUE #( key = zif_aib_catalog=>result_view-table text = text ) TO values.
  PERFORM set_list_box USING iv_field values.
ENDFORM.

FORM run_mode_text USING iv_mode TYPE csequence CHANGING cv_text TYPE string.
  cv_text = SWITCH #( iv_mode
    WHEN zif_aib_catalog=>run_mode-background THEN `In the background if the client can`
    ELSE `Directly, the client waits` ).
ENDFORM.

* The empty line of the list box stands for: directly
FORM set_run_modes USING iv_field TYPE csequence.
  DATA values TYPE vrm_values.
  DATA text TYPE string.
  PERFORM run_mode_text USING zif_aib_catalog=>run_mode-background CHANGING text.
  APPEND VALUE #( key = zif_aib_catalog=>run_mode-background text = text ) TO values.
  PERFORM set_list_box USING iv_field values.
ENDFORM.

FORM set_list_box USING iv_field TYPE csequence iv_values TYPE vrm_values.
  CALL FUNCTION 'VRM_SET_VALUES'
    EXPORTING
      id     = CONV vrm_id( iv_field )
      values = iv_values
    EXCEPTIONS
      OTHERS = 1.
  IF sy-subrc <> 0.
    RETURN. " the field stays usable with its keys
  ENDIF.
ENDFORM.

FORM write_list.
  DATA status TYPE string.
  list->clear( ).
  current_page = page-list.
  IF current_kind IS INITIAL.
    PERFORM write_locks.
    RETURN.
  ENDIF.
  CASE current_kind.
    WHEN zif_aib_catalog=>lock_kind-access.
      list->title( 'Access Points' ).
    WHEN zif_aib_catalog=>lock_kind-toolset.
      list->title( 'Toolsets' ).
    WHEN zif_aib_catalog=>lock_kind-tool.
      list->title( 'Tools' ).
    WHEN zcl_aib_maintain=>kind_skill.
      list->title( 'Skills' ).
  ENDCASE.
  list->link( text = 'New' action = 'NEW' ).
  SKIP.
  DATA(entries) = maintain->list( current_kind ).
  IF entries IS INITIAL.
    WRITE / 'Nothing exists that you may maintain.'.
  ENDIF.
  LOOP AT entries INTO DATA(entry).
    NEW-LINE.
    list->link( text = entry-name action = 'OPEN' value = entry-name ).
    PERFORM status_text USING entry-status CHANGING status.
    IF current_kind = zcl_aib_maintain=>kind_skill.
      WRITE: 67 status, 79 entry-description(52). " longer names
    ELSE.
      WRITE: 43 status, 55 entry-description(76).
    ENDIF.
  ENDLOOP.
ENDFORM.

FORM write_locks.
  list->title( 'Locks' ).
  list->link( text = 'New' action = 'NEW' ).
  SKIP.
  DATA(locks) = maintain->list_locks( ).
  IF locks IS INITIAL.
    WRITE / 'No locks.'.
  ENDIF.
  LOOP AT locks INTO DATA(lock).
    DATA(kind) = SWITCH string( lock-object_kind
      WHEN zif_aib_catalog=>lock_kind-access  THEN `Access point`
      WHEN zif_aib_catalog=>lock_kind-toolset THEN `Toolset`
      ELSE `Tool` ).
    NEW-LINE.
    list->link( text = 'Unlock' action = 'UNLOCK' value = |{ lock-object_kind }{ lock-object_name }| ).
    WRITE: 10 kind, 24 lock-object_name, 66 lock-locked_by, 80 lock-reason(50).
  ENDLOOP.
ENDFORM.

FORM write_detail.
  list->clear( ).
  TRY.
      CASE current_kind.
        WHEN zif_aib_catalog=>lock_kind-toolset.
          PERFORM write_toolset.
        WHEN zif_aib_catalog=>lock_kind-tool.
          PERFORM write_tool.
        WHEN zcl_aib_maintain=>kind_skill.
          PERFORM write_skill.
        WHEN zif_aib_catalog=>lock_kind-access.
          PERFORM write_access.
      ENDCASE.
    CATCH zcx_aib_tool INTO failure.
      PERFORM show_failure.
      PERFORM write_list.
  ENDTRY.
ENDFORM.

FORM write_actions USING iv_status TYPE csequence.
  list->link( text = 'Back to the list' action = 'LIST' ).
  list->link( text = 'Change' action = 'CHANGE' ).
  LOOP AT maintain->next_statuses( CONV #( iv_status ) ) INTO DATA(next).
    DATA(text) = SWITCH string( next
      WHEN zif_aib_catalog=>status-released   THEN `Release`
      WHEN zif_aib_catalog=>status-deprecated THEN `Deprecate`
      WHEN zif_aib_catalog=>status-removed    THEN `Withdraw`
      ELSE `Back to draft` ).
    list->link( text = text action = 'STATUS' value = next ).
  ENDLOOP.
  IF iv_status = zif_aib_catalog=>status-draft.
    list->link( text = 'Delete' action = 'DELETE' ).
  ENDIF.
ENDFORM.

FORM write_toolset RAISING zcx_aib_tool.
  DATA status TYPE string.
  DATA(row) = maintain->read_toolset( CONV #( current_name ) ).
  list->title( |Toolset { row-toolset }| ).
  PERFORM write_actions USING row-status.
  SKIP.
  PERFORM status_text USING row-status CHANGING status.
  list->pair( label = 'Status' value = status ).
  list->pair( label = 'Description' value = row-description ).
  list->pair( label = 'Responsible' value = row-responsible ).
  PERFORM log_level_text USING row-log_sap 'Not set: full' CHANGING status.
  list->pair( label = 'Log in SAP' value = status ).
  PERFORM log_level_text USING row-log_edge 'Not set' CHANGING status.
  list->pair( label = 'Log at the edge' value = status ).
  list->pair( label = 'Data protection' value = COND string( WHEN row-is_protected = abap_true THEN `On` ELSE `Off` ) ).
  list->pair( label = 'Changed by' value = row-last_changed_by ).
ENDFORM.

FORM write_tool RAISING zcx_aib_tool.
  DATA status TYPE string.
  DATA(tool) = maintain->read_tool( CONV #( current_name ) ).
  list->title( |Tool { tool-row-tool_name }| ).
  PERFORM write_actions USING tool-row-status.
  SKIP.
  PERFORM status_text USING tool-row-status CHANGING status.
  list->pair( label = 'Status' value = status ).
  list->pair( label = 'Toolset' value = tool-row-toolset ).
  list->pair( label = 'Kind' value = COND string(
    WHEN tool-row-class_name = zcl_aib_tool_check=>view_handler THEN `CDS View` ELSE `Own Code` ) ).
  list->pair( label = 'Source' value = tool-row-source ).
  list->pair( label = 'Class' value = tool-row-class_name ).
  list->pair( label = 'Maximum rows' value = |{ tool-row-max_rows }| ).
  PERFORM confirmation_text USING tool-row-confirmation CHANGING status.
  list->pair( label = 'Ask before a change' value = status ).
  PERFORM result_view_text USING tool-row-result_view CHANGING status.
  list->pair( label = 'Show the result' value = status ).
  PERFORM run_mode_text USING tool-row-run_mode CHANGING status.
  list->pair( label = 'How the call runs' value = status ).
  list->pair( label = 'Changed by' value = tool-row-last_changed_by ).
  WRITE / 'Description for the model' COLOR COL_HEADING INTENSIFIED OFF.
  list->text( tool-row-description ).
  IF tool-row-class_name <> zcl_aib_tool_check=>view_handler.
    RETURN.
  ENDIF.
  list->heading( 'Fields' ).
  list->link( text = 'Add fields of the view' action = 'FIELDS' ).
  LOOP AT tool-fields INTO DATA(field).
    DATA(role) = SWITCH string( field-role WHEN 'R' THEN `Mandatory filter` WHEN 'O' THEN `Optional filter` ).
    DATA(filter) = SWITCH string( field-filter_kind WHEN 'R' THEN `Range` WHEN 'L' THEN `List` ).
    PERFORM protection_text USING field-protection CHANGING status.
    IF field-protection = zcl_aib_tool_view=>protection-name.
      status = `Name`. " the long text does not fit into the column
    ENDIF.
    NEW-LINE.
    list->link( text = field-field_name action = 'FIELD' value = field-field_name ).
    WRITE: 33 field-json_name, 65 role, 83 filter, 90 status(12), 103 field-text(20).
    POSITION 124.
    list->link( text = 'Remove' action = 'FIELDDEL' value = field-field_name ).
  ENDLOOP.
ENDFORM.

FORM write_skill RAISING zcx_aib_tool.
  DATA status TYPE string.
  DATA(skill) = maintain->read_skill( current_name ).
  list->title( |Skill { skill-skill_name }| ).
  PERFORM write_actions USING skill-status.
  SKIP.
  PERFORM status_text USING skill-status CHANGING status.
  list->pair( label = 'Status' value = status ).
  list->pair( label = 'Toolset' value = skill-toolset ).
  list->pair( label = 'Changed by' value = skill-last_changed_by ).
  WRITE / 'Description for the model' COLOR COL_HEADING INTENSIFIED OFF.
  list->text( skill-description ).
  list->heading( 'Text' ).
  list->link( text = 'Change the text' action = 'TEXT' ).
  list->text( skill-body ).
ENDFORM.

FORM write_access RAISING zcx_aib_tool.
  DATA status TYPE string.
  DATA(access) = maintain->read_access( CONV #( current_name ) ).
  DATA(is_process) = xsdbool( access-row-kind = zif_aib_catalog=>kind-process ).
  list->title( |Access Point { access-row-access_id }| ).
  PERFORM write_actions USING access-row-status.
  SKIP.
  PERFORM status_text USING access-row-status CHANGING status.
  list->pair( label = 'Status' value = status ).
  IF is_process = abap_true.
    list->pair( label = 'Kind' value = 'Process: ABAP calls a model' ).
  ELSE.
    list->pair( label = 'Kind' value = 'Server: AI clients call in' ).
  ENDIF.
  list->pair( label = 'Description' value = access-row-description ).
  list->pair( label = 'Responsible' value = access-row-responsible ).
  list->pair( label = 'Language' value = |{ access-row-langu }| ).
  list->pair( label = 'Calls per minute and user' value = |{ access-row-calls_per_min }| ).
  IF access-row-may_write = abap_true.
    list->pair( label = 'Writing tools' value = 'Yes' ).
  ELSE.
    list->pair( label = 'Writing tools' value = 'No' ).
  ENDIF.
  PERFORM log_level_text USING access-row-log_sap 'Not set: the toolset decides' CHANGING status.
  list->pair( label = 'Log in SAP' value = status ).
  PERFORM log_level_text USING access-row-log_edge 'Not set' CHANGING status.
  list->pair( label = 'Log at the edge' value = status ).
  list->pair( label = 'Changed by' value = access-row-last_changed_by ).
  list->heading( 'Instructions for the model' ).
  list->link( text = 'Change' action = 'TEXT' ).
  list->text( access-row-instructions ).
  IF is_process = abap_true.
    list->heading( 'Tools' ).
  ELSE.
    list->heading( 'Toolsets' ).
  ENDIF.
  list->link( text = 'Add' action = 'ASSIGN' ).
  LOOP AT access-toolsets INTO DATA(toolset).
    WRITE /3 toolset-toolset.
    POSITION 46.
    list->link( text = 'Remove' action = 'UNASSIGN' value = toolset-toolset ).
  ENDLOOP.
  LOOP AT access-tools INTO DATA(tool).
    DATA(switch) = COND string( WHEN tool-enabled = abap_true THEN `On, switch off` ELSE `Off, switch on` ).
    DATA(mandatory) = COND string( WHEN tool-mandatory = abap_true THEN `Mandatory, make optional`
                                   ELSE `Optional, make mandatory` ).
    WRITE /3 tool-tool_name.
    POSITION 46.
    list->link( text = 'Remove' action = 'UNASSIGN' value = tool-tool_name ).
    list->link( text = switch action = 'SWITCH' value = tool-tool_name ).
    list->link( text = mandatory action = 'MANDATORY' value = tool-tool_name ).
  ENDLOOP.
ENDFORM.
