"! Writes an ABAP list with links and finds out which one was clicked.
"! HIDE keeps only one value per line, so it cannot tell two links in the same line apart.
CLASS zcl_aib_list DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES:
      BEGIN OF ty_link,
        line   TYPE i,
        text   TYPE string,
        action TYPE string,
        value  TYPE string,
      END OF ty_link.
    "! Before the list is written again
    METHODS clear.
    METHODS title
      IMPORTING text TYPE csequence.
    METHODS heading
      IMPORTING text TYPE csequence.
    "! In the current line. Two links in one line need different texts.
    METHODS link
      IMPORTING text   TYPE csequence
                action TYPE csequence
                value  TYPE csequence OPTIONAL.
    METHODS pair
      IMPORTING label TYPE csequence
                value TYPE csequence.
    "! Long text in new lines, broken at spaces
    METHODS text
      IMPORTING text TYPE csequence.
    "! Only in AT LINE-SELECTION. Initial if the click was not on a link.
    METHODS clicked
      RETURNING VALUE(result) TYPE ty_link.
    METHODS find_link
      IMPORTING line          TYPE i
                text          TYPE csequence
      RETURNING VALUE(result) TYPE ty_link.
    "! Breaks at line ends and, if a line is too long, at the last space that fits
    CLASS-METHODS split_text
      IMPORTING text          TYPE csequence
                width         TYPE i
      RETURNING VALUE(result) TYPE string_table.
  PRIVATE SECTION.
    CONSTANTS text_width TYPE i VALUE 120.
    DATA links TYPE STANDARD TABLE OF ty_link WITH EMPTY KEY.
ENDCLASS.
CLASS zcl_aib_list IMPLEMENTATION.
  METHOD clear.
    CLEAR links.
  ENDMETHOD.

  METHOD title.
    WRITE / text COLOR COL_HEADING.
    SKIP.
  ENDMETHOD.

  METHOD heading.
    SKIP.
    WRITE / text COLOR COL_HEADING.
    WRITE space.
  ENDMETHOD.

  METHOD link.
    DATA(length) = strlen( text ).
    IF length = 0.
      RETURN.
    ENDIF.
    WRITE AT (length) text HOTSPOT ON COLOR COL_KEY INTENSIFIED OFF.
    APPEND VALUE #( line = sy-linno text = text action = action value = value ) TO links.
    WRITE space.
  ENDMETHOD.

  METHOD pair.
    WRITE / label COLOR COL_HEADING INTENSIFIED OFF.
    WRITE AT 30 value.
  ENDMETHOD.

  METHOD text.
    LOOP AT split_text( text = text width = text_width ) INTO DATA(line).
      WRITE AT /3 line.
    ENDLOOP.
  ENDMETHOD.

  METHOD clicked.
    DATA value TYPE c LENGTH 80.
    GET CURSOR VALUE value.
    IF sy-subrc = 0.
      result = find_link( line = sy-lilli text = value ).
    ENDIF.
  ENDMETHOD.

  METHOD find_link.
    DATA(wanted) = condense( text ).
    LOOP AT links INTO DATA(link).
      IF link-line = line AND condense( link-text ) = wanted.
        result = link.
        RETURN.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD split_text.
    SPLIT text AT cl_abap_char_utilities=>newline INTO TABLE DATA(paragraphs).
    LOOP AT paragraphs INTO DATA(line).
      WHILE strlen( line ) > width.
        DATA(cut) = find( val = substring( val = line len = width ) sub = ` ` occ = -1 ).
        IF cut <= 0.
          cut = width.
        ENDIF.
        APPEND substring( val = line len = cut ) TO result.
        line = shift_left( val = substring( val = line off = cut ) sub = ` ` ).
      ENDWHILE.
      APPEND line TO result.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
