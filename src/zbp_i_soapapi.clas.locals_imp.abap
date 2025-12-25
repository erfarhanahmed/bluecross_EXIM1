CLASS loc DEFINITION.

  PUBLIC SECTION.

    TYPES: BEGIN OF ty_buffer.
             INCLUDE TYPE   zi_soapapi AS data.
    TYPES:   flag TYPE c LENGTH 1,
           END OF ty_buffer.

    TYPES: BEGIN OF ty_buffer_item.
             INCLUDE TYPE   zi_soapapi_item AS data.
    TYPES:   flag TYPE c LENGTH 1,
           END OF ty_buffer_item.

    TYPES tdata TYPE TABLE OF ty_buffer.
    CLASS-DATA mt_data TYPE tdata.

    TYPES tdata_item TYPE TABLE OF ty_buffer_item.
    CLASS-DATA mt_data_item TYPE tdata_item.

    CLASS-DATA:thead TYPE TABLE OF zi_soapapi.
    CLASS-DATA:titem TYPE TABLE OF zi_soapapi_item.

ENDCLASS.


CLASS lhc_zi_soapapi DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.

    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR zi_soapapi RESULT result.

    METHODS create FOR MODIFY
      IMPORTING
        gdata FOR CREATE zi_soapapi
        tgen  FOR CREATE zi_soapapi\item.



*    METHODS create FOR MODIFY
*      IMPORTING gdata FOR CREATE zi_soapapi.

    METHODS update FOR MODIFY
      IMPORTING entities FOR UPDATE zi_soapapi.

    METHODS delete FOR MODIFY
      IMPORTING keys FOR DELETE zi_soapapi.

    METHODS read FOR READ
      IMPORTING keys FOR READ zi_soapapi RESULT result.

    METHODS lock FOR LOCK
      IMPORTING keys FOR LOCK zi_soapapi.

    METHODS rba_item FOR READ
      IMPORTING keys_rba FOR READ zi_soapapi\item FULL result_requested RESULT result LINK association_links.

*    METHODS cba_item FOR MODIFY
*      IMPORTING tgen FOR CREATE zi_soapapi\item.

ENDCLASS.

CLASS lhc_zi_soapapi IMPLEMENTATION.

  METHOD get_instance_authorizations.
  ENDMETHOD.

  METHOD create.


  ENDMETHOD.

  METHOD update.
  ENDMETHOD.

  METHOD delete.
  ENDMETHOD.

  METHOD read.
  ENDMETHOD.

  METHOD lock.
  ENDMETHOD.

  METHOD rba_item.
  ENDMETHOD.


ENDCLASS.

CLASS lsc_zi_soapapi DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.

    METHODS finalize REDEFINITION.

    METHODS check_before_save REDEFINITION.

    METHODS save REDEFINITION.

    METHODS cleanup REDEFINITION.

    METHODS cleanup_finalize REDEFINITION.

ENDCLASS.

CLASS lsc_zi_soapapi IMPLEMENTATION.

  METHOD finalize.
  ENDMETHOD.

  METHOD check_before_save.
  ENDMETHOD.

  METHOD save.

    DATA : lt_data      TYPE STANDARD TABLE OF zdb_soapapi.
    DATA : lt_data_item      TYPE STANDARD TABLE OF zdb_soapapi_item.

    MOVE-CORRESPONDING loc=>thead TO lt_data.
    MOVE-CORRESPONDING loc=>titem TO lt_data_item.

    MODIFY zdb_soapapi FROM TABLE @lt_data.
    MODIFY zdb_soapapi_item FROM TABLE @lt_data_item.

  ENDMETHOD.

  METHOD cleanup.
  ENDMETHOD.

  METHOD cleanup_finalize.
  ENDMETHOD.

ENDCLASS.
