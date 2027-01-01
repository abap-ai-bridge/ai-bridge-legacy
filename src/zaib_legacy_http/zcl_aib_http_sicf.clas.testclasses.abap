CLASS ltcl_http DEFINITION FOR TESTING RISK LEVEL HARMLESS DURATION SHORT FINAL.
  PRIVATE SECTION.
    METHODS access_point FOR TESTING.
    METHODS plain_name FOR TESTING.
    METHODS base64_name FOR TESTING.
ENDCLASS.
CLASS ltcl_http IMPLEMENTATION.
  METHOD access_point.
    cl_abap_unit_assert=>assert_equals( act = zcl_aib_http_sicf=>access_id( `/demo` ) exp = `demo` ).
    cl_abap_unit_assert=>assert_equals( act = zcl_aib_http_sicf=>access_id( `/demo/` ) exp = `demo` ).
    cl_abap_unit_assert=>assert_initial( zcl_aib_http_sicf=>access_id( `/demo/other` ) ).
    cl_abap_unit_assert=>assert_initial( zcl_aib_http_sicf=>access_id( `` ) ).
  ENDMETHOD.
  METHOD plain_name.
    cl_abap_unit_assert=>assert_equals( act = zcl_aib_http_sicf=>decode_name( `demo_order_search` )
                                        exp = `demo_order_search` ).
  ENDMETHOD.
  METHOD base64_name.
    cl_abap_unit_assert=>assert_equals( act = zcl_aib_http_sicf=>decode_name( `=?base64?ZGVtbw==?=` ) exp = `demo` ).
  ENDMETHOD.
ENDCLASS.
