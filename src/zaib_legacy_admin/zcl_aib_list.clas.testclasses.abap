CLASS ltcl_list DEFINITION FOR TESTING RISK LEVEL HARMLESS DURATION SHORT FINAL.
  PRIVATE SECTION.
    METHODS short_text FOR TESTING.
    METHODS breaks_at_space FOR TESTING.
    METHODS breaks_long_word FOR TESTING.
    METHODS keeps_line_ends FOR TESTING.
ENDCLASS.
CLASS ltcl_list IMPLEMENTATION.
  METHOD short_text.
    cl_abap_unit_assert=>assert_equals( act = zcl_aib_list=>split_text( text = `one two` width = 10 )
                                        exp = VALUE string_table( ( `one two` ) ) ).
  ENDMETHOD.
  METHOD breaks_at_space.
    cl_abap_unit_assert=>assert_equals( act = zcl_aib_list=>split_text( text = `one two three` width = 9 )
                                        exp = VALUE string_table( ( `one two` ) ( `three` ) ) ).
  ENDMETHOD.
  METHOD breaks_long_word.
    cl_abap_unit_assert=>assert_equals( act = zcl_aib_list=>split_text( text = `abcdefgh` width = 5 )
                                        exp = VALUE string_table( ( `abcde` ) ( `fgh` ) ) ).
  ENDMETHOD.
  METHOD keeps_line_ends.
    DATA(text) = |one{ cl_abap_char_utilities=>newline }{ cl_abap_char_utilities=>newline }two|.
    cl_abap_unit_assert=>assert_equals( act = zcl_aib_list=>split_text( text = text width = 10 )
                                        exp = VALUE string_table( ( `one` ) ( `` ) ( `two` ) ) ).
  ENDMETHOD.
ENDCLASS.
