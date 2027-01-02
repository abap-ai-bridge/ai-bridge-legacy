"! Maintains toolsets, tools, skills, access points and locks without Fiori. The same rules as in the maintenance app
"! of ai-bridge-fiori. Knows no screens, so everything can use it. Does not commit: after an exception
"! the caller rolls back.
CLASS zcl_aib_maintain DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    "! Besides the values of ZIF_AIB_CATALOG=>LOCK_KIND: a skill is locked with its toolset
    CONSTANTS kind_skill TYPE zaib_lock-object_kind VALUE 'K'.
    TYPES:
      "! Values of ZIF_AIB_CATALOG=>LOCK_KIND
      ty_kind    TYPE zaib_lock-object_kind,
      ty_name    TYPE zaib_lock-object_name,
      ty_status  TYPE zaib_tool-status,
      tt_status  TYPE STANDARD TABLE OF ty_status WITH EMPTY KEY,
      tt_field   TYPE zcl_aib_tool_view=>tt_config,
      tt_toolset TYPE STANDARD TABLE OF zaib_acc_toolset WITH EMPTY KEY,
      tt_tool    TYPE STANDARD TABLE OF zaib_acc_tool WITH EMPTY KEY,
      tt_lock    TYPE STANDARD TABLE OF zaib_lock WITH EMPTY KEY,
      ty_entry_name TYPE zaib_skill-skill_name, " the longest of all names
      BEGIN OF ty_entry,
        name        TYPE ty_entry_name,
        status      TYPE ty_status,
        description TYPE zaib_tool-description,
      END OF ty_entry,
      tt_entry TYPE STANDARD TABLE OF ty_entry WITH EMPTY KEY,
      BEGIN OF ty_tool,
        row    TYPE zaib_tool,
        fields TYPE tt_field,
      END OF ty_tool,
      BEGIN OF ty_access,
        row      TYPE zaib_access,
        toolsets TYPE tt_toolset,
        tools    TYPE tt_tool,
      END OF ty_access.
    METHODS constructor
      IMPORTING recorder TYPE REF TO zif_aib_recorder.
    "! Only entries the user may maintain
    METHODS list
      IMPORTING kind          TYPE ty_kind
      RETURNING VALUE(result) TYPE tt_entry.
    "! Only locks the user may see
    METHODS list_locks
      RETURNING VALUE(result) TYPE tt_lock.
    METHODS read_toolset
      IMPORTING toolset       TYPE zaib_toolset-toolset
      RETURNING VALUE(result) TYPE zaib_toolset
      RAISING   zcx_aib_tool.
    METHODS read_tool
      IMPORTING tool_name     TYPE zaib_tool-tool_name
      RETURNING VALUE(result) TYPE ty_tool
      RAISING   zcx_aib_tool.
    METHODS read_skill
      IMPORTING skill_name    TYPE zaib_skill-skill_name
      RETURNING VALUE(result) TYPE zaib_skill
      RAISING   zcx_aib_tool.
    METHODS read_access
      IMPORTING access_id     TYPE zaib_access-access_id
      RETURNING VALUE(result) TYPE ty_access
      RAISING   zcx_aib_tool.
    "! A changed entry must have the LAST_CHANGED_AT it was read with, otherwise somebody else was faster.
    "! The status is only changed by SET_STATUS. The same holds for the other methods for saving.
    METHODS save_toolset
      IMPORTING toolset TYPE zaib_toolset
                is_new  TYPE abap_bool
      RAISING   zcx_aib_tool.
    "! @parameter access_is_checked | see NEEDS_ACCESS_CHECK
    METHODS save_tool
      IMPORTING tool              TYPE ty_tool
                is_new            TYPE abap_bool
                access_is_checked TYPE abap_bool DEFAULT abap_false
      RAISING   zcx_aib_tool.
    METHODS save_skill
      IMPORTING skill  TYPE zaib_skill
                is_new TYPE abap_bool
      RAISING   zcx_aib_tool.
    METHODS save_access
      IMPORTING access TYPE ty_access
                is_new TYPE abap_bool
      RAISING   zcx_aib_tool.
    "! Fields of the view that the tool does not have yet, as output fields behind the existing ones
    METHODS add_view_fields
      CHANGING tool TYPE ty_tool
      RAISING  zcx_aib_tool.
    "! A view without access control shows all rows to every user. Only #MANDATORY makes the system refuse to read
    "! such a view, and old releases do not know this value. Then a person must have looked.
    METHODS needs_access_check
      IMPORTING tool          TYPE zaib_tool
                status        TYPE ty_status
      RETURNING VALUE(result) TYPE abap_bool.
    "! The statuses an entry can change to
    METHODS next_statuses
      IMPORTING status        TYPE ty_status
      RETURNING VALUE(result) TYPE tt_status.
    METHODS set_status
      IMPORTING kind              TYPE ty_kind
                name              TYPE csequence
                status            TYPE ty_status
                access_is_checked TYPE abap_bool DEFAULT abap_false
      RAISING   zcx_aib_tool.
    "! Only drafts that nothing uses
    METHODS delete
      IMPORTING kind TYPE ty_kind
                name TYPE csequence
      RAISING   zcx_aib_tool.
    "! Works at once in this system and is not recorded
    METHODS lock
      IMPORTING kind   TYPE ty_kind
                name   TYPE ty_name
                reason TYPE zaib_lock-reason
      RAISING   zcx_aib_tool.
    METHODS unlock
      IMPORTING kind TYPE ty_kind
                name TYPE ty_name
      RAISING   zcx_aib_tool.
  PRIVATE SECTION.
    CONSTANTS:
      BEGIN OF activity,
        display TYPE c LENGTH 2 VALUE '03',
        lock    TYPE c LENGTH 2 VALUE '05',
        unlock  TYPE c LENGTH 2 VALUE '95',
      END OF activity.
    DATA recorder TYPE REF TO zif_aib_recorder.
    METHODS may_toolset
      IMPORTING toolset       TYPE zaib_toolset-toolset
      RETURNING VALUE(result) TYPE abap_bool.
    METHODS may_access
      IMPORTING access_id     TYPE zaib_access-access_id
      RETURNING VALUE(result) TYPE abap_bool.
    METHODS may_lock
      IMPORTING kind          TYPE ty_kind
                name          TYPE ty_name
                activity      TYPE c
      RETURNING VALUE(result) TYPE abap_bool.
    METHODS check_editable
      RAISING zcx_aib_tool.
    METHODS check_toolset
      IMPORTING toolset TYPE zaib_toolset-toolset
      RAISING   zcx_aib_tool.
    METHODS check_access
      IMPORTING access_id TYPE zaib_access-access_id
      RAISING   zcx_aib_tool.
    "! Is the entry still as it was read, or still missing if it is new?
    METHODS check_unchanged
      IMPORTING name     TYPE csequence
                is_new   TYPE abap_bool
                is_found TYPE abap_bool
                expected TYPE zaib_tool-last_changed_at
                actual   TYPE zaib_tool-last_changed_at
      RAISING   zcx_aib_tool.
    METHODS check_tool
      IMPORTING tool              TYPE ty_tool
                access_is_checked TYPE abap_bool
      RAISING   zcx_aib_tool.
    METHODS check_assignments
      IMPORTING access TYPE ty_access
                saved  TYPE ty_access
      RAISING   zcx_aib_tool.
    METHODS is_protected
      IMPORTING view          TYPE zaib_tool-source
      RETURNING VALUE(result) TYPE abap_bool.
    METHODS now
      RETURNING VALUE(result) TYPE zaib_tool-last_changed_at.
    METHODS fail
      IMPORTING message TYPE string
      RAISING   zcx_aib_tool.
ENDCLASS.
CLASS zcl_aib_maintain IMPLEMENTATION.
  METHOD constructor.
    me->recorder = recorder.
  ENDMETHOD.

  METHOD list.
    CASE kind.
      WHEN zif_aib_catalog=>lock_kind-toolset.
        SELECT toolset AS name, status, description FROM zaib_toolset ORDER BY toolset
          INTO TABLE @DATA(toolsets).
        LOOP AT toolsets INTO DATA(toolset).
          IF may_toolset( toolset-name ) = abap_true.
            APPEND CORRESPONDING #( toolset ) TO result.
          ENDIF.
        ENDLOOP.
      WHEN zif_aib_catalog=>lock_kind-tool.
        SELECT tool_name AS name, status, description, toolset FROM zaib_tool ORDER BY tool_name
          INTO TABLE @DATA(tools).
        LOOP AT tools INTO DATA(tool).
          IF may_toolset( tool-toolset ) = abap_true.
            APPEND CORRESPONDING #( tool ) TO result.
          ENDIF.
        ENDLOOP.
      WHEN kind_skill.
        SELECT skill_name AS name, status, description, toolset FROM zaib_skill ORDER BY skill_name
          INTO TABLE @DATA(skills).
        LOOP AT skills INTO DATA(skill).
          IF may_toolset( skill-toolset ) = abap_true.
            APPEND CORRESPONDING #( skill ) TO result.
          ENDIF.
        ENDLOOP.
      WHEN zif_aib_catalog=>lock_kind-access.
        SELECT access_id AS name, status, description FROM zaib_access ORDER BY access_id
          INTO TABLE @DATA(accesses).
        LOOP AT accesses INTO DATA(access).
          IF may_access( access-name ) = abap_true.
            APPEND CORRESPONDING #( access ) TO result.
          ENDIF.
        ENDLOOP.
    ENDCASE.
  ENDMETHOD.

  METHOD list_locks.
    SELECT * FROM zaib_lock ORDER BY object_kind, object_name INTO TABLE @DATA(locks).
    LOOP AT locks INTO DATA(lock).
      IF may_lock( kind = lock-object_kind name = lock-object_name activity = activity-display ) = abap_true.
        APPEND lock TO result.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD read_toolset.
    check_toolset( toolset ).
    SELECT SINGLE * FROM zaib_toolset WHERE toolset = @toolset INTO @result.
    IF sy-subrc <> 0.
      fail( |Toolset { toolset } does not exist.| ).
    ENDIF.
  ENDMETHOD.

  METHOD read_tool.
    SELECT SINGLE * FROM zaib_tool WHERE tool_name = @tool_name INTO @result-row.
    IF sy-subrc <> 0.
      fail( |Tool { tool_name } does not exist.| ).
    ENDIF.
    check_toolset( result-row-toolset ).
    SELECT * FROM zaib_tool_field WHERE tool_name = @tool_name ORDER BY pos, field_name INTO TABLE @result-fields.
  ENDMETHOD.

  METHOD read_skill.
    SELECT SINGLE * FROM zaib_skill WHERE skill_name = @skill_name INTO @result.
    IF sy-subrc <> 0.
      fail( |Skill { skill_name } does not exist.| ).
    ENDIF.
    check_toolset( result-toolset ).
  ENDMETHOD.

  METHOD read_access.
    check_access( access_id ).
    SELECT SINGLE * FROM zaib_access WHERE access_id = @access_id INTO @result-row.
    IF sy-subrc <> 0.
      fail( |Access point { access_id } does not exist.| ).
    ENDIF.
    SELECT * FROM zaib_acc_toolset WHERE access_id = @access_id ORDER BY toolset INTO TABLE @result-toolsets.
    SELECT * FROM zaib_acc_tool WHERE access_id = @access_id ORDER BY tool_name INTO TABLE @result-tools.
  ENDMETHOD.

  METHOD save_toolset.
    check_editable( ).
    NEW zcl_aib_tool_check( )->check_id( toolset-toolset ).
    check_toolset( toolset-toolset ).
    IF toolset-description IS INITIAL.
      fail( `Description is mandatory.` ).
    ENDIF.
    zcl_aib_audit=>check_levels( log_sap = toolset-log_sap log_edge = toolset-log_edge ).
    NEW zcl_aib_tool_check( )->check_toolset( toolset ).
    SELECT SINGLE status, last_changed_at FROM zaib_toolset WHERE toolset = @toolset-toolset INTO @DATA(saved).
    check_unchanged( name = toolset-toolset is_new = is_new is_found = xsdbool( sy-subrc = 0 )
                     expected = toolset-last_changed_at actual = saved-last_changed_at ).
    DATA(row) = toolset.
    row-status = COND #( WHEN is_new = abap_true THEN zif_aib_catalog=>status-draft ELSE saved-status ).
    row-last_changed_by = sy-uname.
    row-last_changed_at = now( ).
    row-local_last_changed_at = row-last_changed_at.
    DATA rows TYPE STANDARD TABLE OF zaib_toolset WITH EMPTY KEY.
    APPEND row TO rows.
    recorder->record( table = 'ZAIB_TOOLSET' rows = rows ).
    MODIFY zaib_toolset FROM @row.
  ENDMETHOD.

  METHOD save_tool.
    DATA rows TYPE STANDARD TABLE OF zaib_tool WITH EMPTY KEY.
    DATA(new) = tool.
    check_editable( ).
    SELECT SINGLE toolset, status, last_changed_at FROM zaib_tool
      WHERE tool_name = @new-row-tool_name INTO @DATA(saved).
    DATA(is_found) = xsdbool( sy-subrc = 0 ).
    check_unchanged( name = new-row-tool_name is_new = is_new is_found = is_found
                     expected = new-row-last_changed_at actual = saved-last_changed_at ).
    IF is_found = abap_true.
      check_toolset( saved-toolset ).
    ENDIF.
    check_toolset( new-row-toolset ).
    new-row-source = to_upper( new-row-source ).
    new-row-class_name = COND #( WHEN new-row-class_name IS INITIAL THEN zcl_aib_tool_check=>view_handler
                                 ELSE to_upper( new-row-class_name ) ).
    IF new-row-max_rows = 0.
      new-row-max_rows = 50.
    ENDIF.
    new-row-status = COND #( WHEN is_new = abap_true THEN zif_aib_catalog=>status-draft ELSE saved-status ).
    LOOP AT new-fields ASSIGNING FIELD-SYMBOL(<field>).
      <field>-tool_name = new-row-tool_name.
      <field>-field_name = to_upper( <field>-field_name ).
    ENDLOOP.
    check_tool( tool = new access_is_checked = access_is_checked ).
    new-row-last_changed_by = sy-uname.
    new-row-last_changed_at = now( ).
    new-row-local_last_changed_at = new-row-last_changed_at.
    APPEND new-row TO rows.
    " The tool travels with all its fields: the saved ones, in case they are deleted now, and the new ones
    SELECT * FROM zaib_tool_field WHERE tool_name = @new-row-tool_name INTO TABLE @DATA(fields).
    APPEND LINES OF new-fields TO fields.
    SORT fields BY field_name.
    DELETE ADJACENT DUPLICATES FROM fields COMPARING field_name.
    recorder->record( table = 'ZAIB_TOOL' rows = rows ).
    recorder->record( table = 'ZAIB_TOOL_FIELD' rows = fields ).
    MODIFY zaib_tool FROM @new-row.
    DELETE FROM zaib_tool_field WHERE tool_name = @new-row-tool_name.
    INSERT zaib_tool_field FROM TABLE @new-fields.
  ENDMETHOD.

  METHOD save_skill.
    DATA rows TYPE STANDARD TABLE OF zaib_skill WITH EMPTY KEY.
    DATA(new) = skill.
    check_editable( ).
    SELECT SINGLE toolset, status, last_changed_at FROM zaib_skill
      WHERE skill_name = @new-skill_name INTO @DATA(saved).
    DATA(is_found) = xsdbool( sy-subrc = 0 ).
    check_unchanged( name = new-skill_name is_new = is_new is_found = is_found
                     expected = new-last_changed_at actual = saved-last_changed_at ).
    IF is_found = abap_true.
      check_toolset( saved-toolset ).
    ENDIF.
    check_toolset( new-toolset ).
    new-status = COND #( WHEN is_new = abap_true THEN zif_aib_catalog=>status-draft ELSE saved-status ).
    zcl_aib_skills=>check( new ).
    new-last_changed_by = sy-uname.
    new-last_changed_at = now( ).
    new-local_last_changed_at = new-last_changed_at.
    APPEND new TO rows.
    recorder->record( table = 'ZAIB_SKILL' rows = rows ).
    MODIFY zaib_skill FROM @new.
  ENDMETHOD.

  METHOD save_access.
    DATA saved TYPE ty_access.
    DATA rows TYPE STANDARD TABLE OF zaib_access WITH EMPTY KEY.
    DATA(new) = access.
    check_editable( ).
    NEW zcl_aib_tool_check( )->check_id( new-row-access_id ).
    check_access( new-row-access_id ).
    SELECT SINGLE * FROM zaib_access WHERE access_id = @new-row-access_id INTO @saved-row.
    check_unchanged( name = new-row-access_id is_new = is_new is_found = xsdbool( sy-subrc = 0 )
                     expected = new-row-last_changed_at actual = saved-row-last_changed_at ).
    SELECT * FROM zaib_acc_toolset WHERE access_id = @new-row-access_id INTO TABLE @saved-toolsets.
    SELECT * FROM zaib_acc_tool WHERE access_id = @new-row-access_id INTO TABLE @saved-tools.
    IF is_new = abap_false AND new-row-kind <> saved-row-kind.
      fail( `The kind cannot be changed after the first save.` ).
    ENDIF.
    LOOP AT new-toolsets ASSIGNING FIELD-SYMBOL(<toolset>).
      <toolset>-access_id = new-row-access_id.
    ENDLOOP.
    LOOP AT new-tools ASSIGNING FIELD-SYMBOL(<tool>).
      <tool>-access_id = new-row-access_id.
    ENDLOOP.
    check_assignments( access = new saved = saved ).
    new-row-status = COND #( WHEN is_new = abap_true THEN zif_aib_catalog=>status-draft ELSE saved-row-status ).
    IF new-row-langu IS INITIAL.
      new-row-langu = 'E'.
    ENDIF.
    IF new-row-calls_per_min = 0.
      new-row-calls_per_min = zcl_aib_limiter=>default_calls.
    ENDIF.
    new-row-last_changed_by = sy-uname.
    new-row-last_changed_at = now( ).
    new-row-local_last_changed_at = new-row-last_changed_at.
    APPEND new-row TO rows.
    DATA(toolsets) = saved-toolsets.
    APPEND LINES OF new-toolsets TO toolsets.
    SORT toolsets BY toolset.
    DELETE ADJACENT DUPLICATES FROM toolsets COMPARING toolset.
    DATA(tools) = saved-tools.
    APPEND LINES OF new-tools TO tools.
    SORT tools BY tool_name.
    DELETE ADJACENT DUPLICATES FROM tools COMPARING tool_name.
    recorder->record( table = 'ZAIB_ACCESS' rows = rows ).
    recorder->record( table = 'ZAIB_ACC_TOOLSET' rows = toolsets ).
    recorder->record( table = 'ZAIB_ACC_TOOL' rows = tools ).
    MODIFY zaib_access FROM @new-row.
    DELETE FROM zaib_acc_toolset WHERE access_id = @new-row-access_id.
    INSERT zaib_acc_toolset FROM TABLE @new-toolsets.
    DELETE FROM zaib_acc_tool WHERE access_id = @new-row-access_id.
    INSERT zaib_acc_tool FROM TABLE @new-tools.
  ENDMETHOD.

  METHOD check_assignments.
    DATA(row) = access-row.
    IF row-description IS INITIAL.
      fail( `Description is mandatory.` ).
    ENDIF.
    IF row-calls_per_min < 0.
      fail( `Calls per minute must not be negative.` ).
    ENDIF.
    zcl_aib_audit=>check_levels( log_sap = row-log_sap log_edge = row-log_edge ).
    CASE row-kind.
      WHEN zif_aib_catalog=>kind-server.
        IF access-tools IS NOT INITIAL.
          fail( `A server gets its tools through toolsets, not one by one.` ).
        ENDIF.
      WHEN zif_aib_catalog=>kind-process.
        IF access-toolsets IS NOT INITIAL.
          fail( `A process gets single tools, not toolsets.` ).
        ENDIF.
        IF row-may_write = abap_true.
          fail( `A process only reads, it cannot offer writing tools.` ).
        ENDIF.
      WHEN OTHERS.
        fail( |Kind { row-kind } does not exist.| ).
    ENDCASE.
    LOOP AT access-toolsets INTO DATA(toolset).
      SELECT SINGLE toolset FROM zaib_toolset WHERE toolset = @toolset-toolset INTO @DATA(found_toolset).
      IF sy-subrc <> 0.
        fail( |Toolset { toolset-toolset } does not exist.| ).
      ENDIF.
      " Whoever maintains an access point must not open toolsets of other people with it
      IF NOT line_exists( saved-toolsets[ toolset = found_toolset ] ).
        check_toolset( found_toolset ).
      ENDIF.
    ENDLOOP.
    LOOP AT access-tools INTO DATA(tool).
      SELECT SINGLE toolset FROM zaib_tool WHERE tool_name = @tool-tool_name INTO @found_toolset.
      IF sy-subrc <> 0.
        fail( |Tool { tool-tool_name } does not exist.| ).
      ENDIF.
      " Switching a tool on opens it, switching it off is always allowed
      READ TABLE saved-tools INTO DATA(saved_tool) WITH KEY tool_name = tool-tool_name.
      IF sy-subrc <> 0 OR ( tool-enabled = abap_true AND saved_tool-enabled = abap_false ).
        check_toolset( found_toolset ).
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD add_view_fields.
    DATA(proposal) = NEW zcl_aib_tool_view( )->propose_fields( tool-row-source ).
    DATA(position) = 0.
    LOOP AT tool-fields INTO DATA(field).
      position = nmax( val1 = position val2 = field-pos ).
      DELETE proposal WHERE field_name = field-field_name.
    ENDLOOP.
    LOOP AT proposal INTO field.
      position = position + 10.
      field-tool_name = tool-row-tool_name.
      field-pos = position.
      APPEND field TO tool-fields.
    ENDLOOP.
  ENDMETHOD.

  METHOD needs_access_check.
    result = xsdbool( zcl_aib_tool_check=>is_callable( status ) = abap_true
                      AND tool-class_name = zcl_aib_tool_check=>view_handler
                      AND is_protected( tool-source ) = abap_false ).
  ENDMETHOD.

  METHOD check_tool.
    NEW zcl_aib_tool_check( )->check( tool = tool-row fields = tool-fields ).
    SELECT COUNT(*) FROM zaib_toolset WHERE toolset = @tool-row-toolset.
    IF sy-subrc <> 0.
      fail( |Toolset { tool-row-toolset } does not exist.| ).
    ENDIF.
    IF access_is_checked = abap_false
        AND needs_access_check( tool = tool-row status = tool-row-status ) = abap_true.
      fail( |Nobody has confirmed that { tool-row-source } has an access control.| ).
    ENDIF.
  ENDMETHOD.

  METHOD next_statuses.
    DATA(value) = zif_aib_catalog=>status.
    CASE status.
      WHEN value-released.
        result = VALUE #( ( value-deprecated ) ( value-removed ) ( value-draft ) ).
      WHEN value-deprecated.
        result = VALUE #( ( value-released ) ( value-removed ) ( value-draft ) ).
      WHEN value-removed.
        result = VALUE #( ( value-released ) ( value-draft ) ).
      WHEN OTHERS.
        result = VALUE #( ( value-released ) ).
    ENDCASE.
  ENDMETHOD.

  METHOD set_status.
    DATA old TYPE ty_status.
    DATA toolsets TYPE STANDARD TABLE OF zaib_toolset WITH EMPTY KEY.
    DATA tools TYPE STANDARD TABLE OF zaib_tool WITH EMPTY KEY.
    DATA accesses TYPE STANDARD TABLE OF zaib_access WITH EMPTY KEY.
    DATA skills TYPE STANDARD TABLE OF zaib_skill WITH EMPTY KEY.
    DATA tool TYPE ty_tool.
    check_editable( ).
    CASE kind.
      WHEN zif_aib_catalog=>lock_kind-toolset.
        APPEND read_toolset( CONV #( name ) ) TO toolsets.
        old = toolsets[ 1 ]-status.
      WHEN zif_aib_catalog=>lock_kind-tool.
        tool = read_tool( CONV #( name ) ).
        old = tool-row-status.
        tool-row-status = status.
        check_tool( tool = tool access_is_checked = access_is_checked ).
        APPEND tool-row TO tools.
      WHEN kind_skill.
        DATA(skill) = read_skill( CONV #( name ) ).
        old = skill-status.
        skill-status = status.
        zcl_aib_skills=>check( skill ).
        APPEND skill TO skills.
      WHEN zif_aib_catalog=>lock_kind-access.
        APPEND read_access( CONV #( name ) )-row TO accesses.
        old = accesses[ 1 ]-status.
      WHEN OTHERS.
        fail( |Kind { kind } does not exist.| ).
    ENDCASE.
    DATA(allowed) = next_statuses( old ).
    IF NOT line_exists( allowed[ table_line = status ] ).
      fail( |{ name } cannot change from status { old } to { status }.| ).
    ENDIF.
    recorder->record( table = 'ZAIB_TOOLSET' rows = toolsets ).
    recorder->record( table = 'ZAIB_TOOL' rows = tools ).
    recorder->record( table = 'ZAIB_SKILL' rows = skills ).
    recorder->record( table = 'ZAIB_ACCESS' rows = accesses ).
    DATA(timestamp) = now( ).
    CASE kind.
      WHEN zif_aib_catalog=>lock_kind-toolset.
        UPDATE zaib_toolset SET status = @status, last_changed_by = @sy-uname, last_changed_at = @timestamp,
                                local_last_changed_at = @timestamp WHERE toolset = @name.
      WHEN zif_aib_catalog=>lock_kind-tool.
        UPDATE zaib_tool SET status = @status, last_changed_by = @sy-uname, last_changed_at = @timestamp,
                             local_last_changed_at = @timestamp WHERE tool_name = @name.
      WHEN kind_skill.
        UPDATE zaib_skill SET status = @status, last_changed_by = @sy-uname, last_changed_at = @timestamp,
                              local_last_changed_at = @timestamp WHERE skill_name = @name.
      WHEN zif_aib_catalog=>lock_kind-access.
        UPDATE zaib_access SET status = @status, last_changed_by = @sy-uname, last_changed_at = @timestamp,
                               local_last_changed_at = @timestamp WHERE access_id = @name.
    ENDCASE.
  ENDMETHOD.

  METHOD delete.
    DATA used_by TYPE string.
    DATA status TYPE ty_status.
    DATA toolsets TYPE STANDARD TABLE OF zaib_toolset WITH EMPTY KEY.
    DATA tools TYPE STANDARD TABLE OF zaib_tool WITH EMPTY KEY.
    DATA texts TYPE STANDARD TABLE OF zaib_tool_text WITH EMPTY KEY.
    DATA accesses TYPE STANDARD TABLE OF zaib_access WITH EMPTY KEY.
    DATA skills TYPE STANDARD TABLE OF zaib_skill WITH EMPTY KEY.
    DATA tool TYPE ty_tool.
    DATA access TYPE ty_access.
    check_editable( ).
    CASE kind.
      WHEN zif_aib_catalog=>lock_kind-toolset.
        APPEND read_toolset( CONV #( name ) ) TO toolsets.
        status = toolsets[ 1 ]-status.
        SELECT SINGLE tool_name FROM zaib_tool WHERE toolset = @name INTO @DATA(tool_name).
        IF sy-subrc = 0.
          used_by = |tool { tool_name }|.
        ENDIF.
        SELECT SINGLE skill_name FROM zaib_skill WHERE toolset = @name INTO @DATA(skill_name).
        IF sy-subrc = 0.
          used_by = |skill { skill_name }|.
        ENDIF.
        " The assignment would stay and open a new toolset of the same name at once
        SELECT SINGLE access_id FROM zaib_acc_toolset WHERE toolset = @name INTO @DATA(access_id).
        IF sy-subrc = 0.
          used_by = |access point { access_id }|.
        ENDIF.
      WHEN zif_aib_catalog=>lock_kind-tool.
        tool = read_tool( CONV #( name ) ).
        APPEND tool-row TO tools.
        status = tool-row-status.
        SELECT SINGLE access_id FROM zaib_acc_tool WHERE tool_name = @name INTO @access_id.
        IF sy-subrc = 0.
          used_by = |access point { access_id }|.
        ENDIF.
        SELECT * FROM zaib_tool_text WHERE tool_name = @name INTO TABLE @texts.
      WHEN kind_skill.
        APPEND read_skill( CONV #( name ) ) TO skills.
        status = skills[ 1 ]-status.
      WHEN zif_aib_catalog=>lock_kind-access.
        access = read_access( CONV #( name ) ).
        APPEND access-row TO accesses.
        status = access-row-status.
      WHEN OTHERS.
        fail( |Kind { kind } does not exist.| ).
    ENDCASE.
    " The name of a released entry stays taken: roles and clients still know it
    IF status <> zif_aib_catalog=>status-draft.
      fail( |{ name } is not a draft. Withdraw it instead.| ).
    ENDIF.
    IF used_by IS NOT INITIAL.
      fail( |{ name } is still used by { used_by }.| ).
    ENDIF.
    recorder->record( table = 'ZAIB_TOOLSET' rows = toolsets ).
    recorder->record( table = 'ZAIB_TOOL' rows = tools ).
    recorder->record( table = 'ZAIB_TOOL_FIELD' rows = tool-fields ).
    recorder->record( table = 'ZAIB_TOOL_TEXT' rows = texts ).
    recorder->record( table = 'ZAIB_SKILL' rows = skills ).
    recorder->record( table = 'ZAIB_ACCESS' rows = accesses ).
    recorder->record( table = 'ZAIB_ACC_TOOLSET' rows = access-toolsets ).
    recorder->record( table = 'ZAIB_ACC_TOOL' rows = access-tools ).
    CASE kind.
      WHEN zif_aib_catalog=>lock_kind-toolset.
        DELETE FROM zaib_toolset WHERE toolset = @name.
      WHEN zif_aib_catalog=>lock_kind-tool.
        DELETE FROM zaib_tool WHERE tool_name = @name.
        DELETE FROM zaib_tool_field WHERE tool_name = @name.
        DELETE FROM zaib_tool_text WHERE tool_name = @name.
      WHEN kind_skill.
        DELETE FROM zaib_skill WHERE skill_name = @name.
      WHEN zif_aib_catalog=>lock_kind-access.
        DELETE FROM zaib_access WHERE access_id = @name.
        DELETE FROM zaib_acc_toolset WHERE access_id = @name.
        DELETE FROM zaib_acc_tool WHERE access_id = @name.
    ENDCASE.
  ENDMETHOD.

  METHOD lock.
    DATA(row) = VALUE zaib_lock( object_kind = kind reason = reason locked_by = sy-uname ).
    " A lock only works with the exact name: tools are lower case, everything else is upper case
    row-object_name = COND #( WHEN kind = zif_aib_catalog=>lock_kind-tool THEN to_lower( condense( name ) )
                              ELSE to_upper( condense( name ) ) ).
    IF row-object_name IS INITIAL OR reason IS INITIAL.
      fail( `Name and reason are mandatory.` ).
    ENDIF.
    IF may_lock( kind = kind name = row-object_name activity = activity-lock ) = abap_false.
      fail( |You may not lock { row-object_name }.| ).
    ENDIF.
    CASE kind.
      WHEN zif_aib_catalog=>lock_kind-access.
        SELECT SINGLE access_id FROM zaib_access WHERE access_id = @row-object_name INTO @DATA(access_id).
      WHEN zif_aib_catalog=>lock_kind-toolset.
        SELECT SINGLE toolset FROM zaib_toolset WHERE toolset = @row-object_name INTO @DATA(toolset).
      WHEN zif_aib_catalog=>lock_kind-tool.
        SELECT SINGLE tool_name FROM zaib_tool WHERE tool_name = @row-object_name INTO @DATA(tool_name).
      WHEN OTHERS.
        fail( |Kind { kind } does not exist.| ).
    ENDCASE.
    IF access_id IS INITIAL AND toolset IS INITIAL AND tool_name IS INITIAL.
      fail( |{ row-object_name } does not exist, nothing was locked.| ).
    ENDIF.
    row-locked_at = now( ).
    INSERT zaib_lock FROM @row.
    IF sy-subrc <> 0.
      fail( |{ row-object_name } is already locked.| ).
    ENDIF.
  ENDMETHOD.

  METHOD unlock.
    IF may_lock( kind = kind name = name activity = activity-unlock ) = abap_false.
      fail( |You may not unlock { name }.| ).
    ENDIF.
    DELETE FROM zaib_lock WHERE object_kind = @kind AND object_name = @name.
    IF sy-subrc <> 0.
      fail( |{ name } is not locked.| ).
    ENDIF.
  ENDMETHOD.

  METHOD is_protected.
    DATA value TYPE string.
    DATA(name) = cl_abap_dyn_prg=>quote( to_upper( view ) ).
    DATA(condition) = |STRUCOBJN = { name } AND NAME = 'ACCESSCONTROL.AUTHORIZATIONCHECK'|.
    TRY.
        " By name: the table is not released and does not exist in every release
        SELECT SINGLE ('VALUE') FROM ('DDHEADANNO') WHERE (condition) INTO @value.
      CATCH cx_root.
        CLEAR value.
    ENDTRY.
    result = xsdbool( value CS 'MANDATORY' ).
  ENDMETHOD.

  METHOD may_toolset.
    AUTHORITY-CHECK OBJECT 'ZAIB_TOOL'
      ID 'ZAIB_TSET' FIELD toolset
      ID 'ZAIB_TNAM' DUMMY
      ID 'ACTVT'     FIELD '02'.
    result = xsdbool( sy-subrc = 0 ).
  ENDMETHOD.

  METHOD may_access.
    AUTHORITY-CHECK OBJECT 'ZAIB_ACC'
      ID 'ZAIB_ANAM' FIELD access_id
      ID 'ACTVT'     FIELD '02'.
    result = xsdbool( sy-subrc = 0 ).
  ENDMETHOD.

  METHOD may_lock.
    " PFCG stores values in upper case, tool names are lower case
    DATA name_upper TYPE ty_name.
    name_upper = to_upper( name ).
    AUTHORITY-CHECK OBJECT 'ZAIB_LOCK'
      ID 'ZAIB_LKIN' FIELD kind
      ID 'ZAIB_LNAM' FIELD name_upper
      ID 'ACTVT'     FIELD activity.
    result = xsdbool( sy-subrc = 0 ).
  ENDMETHOD.

  METHOD check_editable.
    IF recorder->is_editable( ) = abap_false.
      fail( `This client is closed for customizing.` ).
    ENDIF.
  ENDMETHOD.

  METHOD check_toolset.
    IF toolset IS INITIAL.
      fail( `Toolset is mandatory.` ).
    ENDIF.
    IF may_toolset( toolset ) = abap_false.
      fail( |You may not maintain toolset { toolset }.| ).
    ENDIF.
  ENDMETHOD.

  METHOD check_access.
    IF may_access( access_id ) = abap_false.
      fail( |You may not maintain access point { access_id }.| ).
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

  METHOD now.
    GET TIME STAMP FIELD result.
  ENDMETHOD.

  METHOD fail.
    RAISE EXCEPTION TYPE zcx_aib_tool EXPORTING message = message.
  ENDMETHOD.
ENDCLASS.
