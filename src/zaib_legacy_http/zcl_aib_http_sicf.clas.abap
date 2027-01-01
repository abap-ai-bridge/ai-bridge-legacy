"! HTTP entry point for systems without HTTP services in ABAP Cloud. Handler class of the SICF node /sap/zaib_mcp.
"! Address: .../sap/zaib_mcp/<access point>, e.g. .../sap/zaib_mcp/demo
CLASS zcl_aib_http_sicf DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES if_http_extension.
    "! The only part of the path after the service node, otherwise empty
    CLASS-METHODS access_id
      IMPORTING path          TYPE string
      RETURNING VALUE(result) TYPE string.
    "! Header Mcp-Name, which may be Base64. Empty if it is broken, which leads to HeaderMismatch.
    CLASS-METHODS decode_name
      IMPORTING name          TYPE string
      RETURNING VALUE(result) TYPE string.
  PRIVATE SECTION.
    METHODS read_request
      IMPORTING request       TYPE REF TO if_http_request
      RETURNING VALUE(result) TYPE zcl_aib_mcp_protocol=>ty_request.
    METHODS process
      IMPORTING request       TYPE REF TO if_http_request
      RETURNING VALUE(result) TYPE zcl_aib_mcp_protocol=>ty_response.
    METHODS reason
      IMPORTING status        TYPE i
      RETURNING VALUE(result) TYPE string.
ENDCLASS.
CLASS zcl_aib_http_sicf IMPLEMENTATION.
  METHOD if_http_extension~handle_request.
    DATA body TYPE xstring.
    if_http_extension~flow_rc = if_http_extension=>co_flow_ok.
    TRY.
        DATA(response) = process( server->request ).
        IF response-body IS NOT INITIAL.
          " As bytes: with text the system would choose the code page
          body = zcl_aib_utf8=>encode( response-body ).
        ENDIF.
      CATCH cx_root.
        " Do not expose error texts
        CLEAR: response, body.
        response-status = 500.
    ENDTRY.
    server->response->set_status( code = response-status reason = reason( response-status ) ).
    server->response->set_header_field( name = `Cache-Control` value = `no-store` ).
    IF response-status = 405.
      server->response->set_header_field( name = `Allow` value = `POST` ).
    ENDIF.
    IF body IS NOT INITIAL.
      server->response->set_header_field( name = `Content-Type` value = `application/json; charset=utf-8` ).
      server->response->set_data( body ).
    ENDIF.
  ENDMETHOD.

  METHOD process.
    DATA(invoker) = NEW zcl_aib_invoker( catalog    = NEW zcl_aib_catalog( )
                                         authorizer = NEW zcl_aib_authorizer( )
                                         factory    = NEW zcl_aib_factory( )
                                         limiter    = NEW zcl_aib_limiter( )
                                         audit      = NEW zcl_aib_audit( )
                                         tx         = NEW zcl_aib_tx( ) ).
    DATA(adapter) = NEW zcl_aib_mcp_adapter( invoker   = invoker
                                             access_id = access_id( request->get_header_field( `~path_info` ) ) ).
    result = NEW zcl_aib_mcp_protocol( adapter )->handle( read_request( request ) ).
  ENDMETHOD.

  METHOD read_request.
    result-http_method  = request->get_method( ).
    result-origin       = request->get_header_field( `origin` ).
    result-host         = request->get_header_field( `host` ).
    result-content_type = request->get_header_field( `content-type` ).
    result-version      = request->get_header_field( `mcp-protocol-version` ).
    result-mcp_method   = request->get_header_field( `mcp-method` ).
    result-mcp_name     = decode_name( request->get_header_field( `mcp-name` ) ).
    result-body         = request->get_data( ).
  ENDMETHOD.

  METHOD access_id.
    SPLIT path AT `/` INTO TABLE DATA(parts).
    DELETE parts WHERE table_line IS INITIAL.
    IF lines( parts ) = 1.
      result = parts[ 1 ].
    ENDIF.
  ENDMETHOD.

  METHOD decode_name.
    result = name.
    IF name CP `=?base64?*?=`.
      DATA(length) = strlen( name ) - 11.
      TRY.
          result = zcl_aib_utf8=>decode( cl_http_utility=>decode_x_base64( substring( val = name off = 9 len = length ) ) ).
        CATCH cx_root.
          CLEAR result.
      ENDTRY.
    ENDIF.
  ENDMETHOD.

  METHOD reason.
    result = SWITCH #( status WHEN 200 THEN `OK`
                              WHEN 202 THEN `Accepted`
                              WHEN 400 THEN `Bad Request`
                              WHEN 403 THEN `Forbidden`
                              WHEN 404 THEN `Not Found`
                              WHEN 405 THEN `Method Not Allowed`
                              WHEN 413 THEN `Payload Too Large`
                              WHEN 415 THEN `Unsupported Media Type`
                              WHEN 500 THEN `Internal Server Error` ).
  ENDMETHOD.
ENDCLASS.
