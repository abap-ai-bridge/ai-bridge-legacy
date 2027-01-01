"! Records customizing in a transport request
INTERFACE zif_aib_recorder PUBLIC.
  "! May customizing be changed in this client?
  METHODS is_editable
    RETURNING VALUE(result) TYPE abap_bool.
  "! Records the keys of the rows. The first call asks for the request, the following ones use the same.
  "! Does nothing if the client does not record changes. The rows do not have to exist.
  METHODS record
    IMPORTING table TYPE tabname
              rows  TYPE ANY TABLE
    RAISING   zcx_aib_tool.
  "! Request of the last call of RECORD, empty if nothing was recorded
  METHODS get_request
    RETURNING VALUE(result) TYPE string.
ENDINTERFACE.
