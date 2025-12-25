class ZCL_ZGW_INVOICE_FORM_DPC_EXT definition
  public
  inheriting from ZCL_ZGW_INVOICE_FORM_DPC
  create public .

public section.
protected section.

  methods GETPDFSET_GET_ENTITYSET
    redefinition .
private section.
ENDCLASS.



CLASS ZCL_ZGW_INVOICE_FORM_DPC_EXT IMPLEMENTATION.


  METHOD getpdfset_get_entityset.
*'0010300014'.       " remove hardcode when done testing
*'ZSD_COMMERCIAL2'.   " or me->select_default_form( ... )
    DATA:wa_ENTITYSET LIKE LINE OF et_entityset.
    DATA: lv_vbeln TYPE vbeln.
    DATA form TYPE string.
    DATA(me1) = NEW zcl_custom_comm_pack_inv_pce( ).

    DATA: lt_select_options TYPE /iwbep/t_mgw_select_option,
          ls_selopt         TYPE /iwbep/s_mgw_select_option.

    DATA(lo_filter) = io_tech_request_context->get_filter( ).
    IF lo_filter IS NOT INITIAL.
      TRY.
          lo_filter->get_filter_select_options(
            RECEIVING
              rt_filter_select_options =  lt_select_options
          ).
        CATCH /iwbep/cx_mgw_tech_exception INTO DATA(lx_tech).
          " If conversion to select-options failed we'll try fallback below
          lt_select_options = VALUE /iwbep/t_mgw_select_option( ).
      ENDTRY.
    ENDIF.

    LOOP AT lt_select_options INTO ls_selopt.
      IF ls_selopt-property = 'INVOICE_NUMBER'.
        READ TABLE ls_selopt-select_options INTO DATA(wa_inv) INDEX 1.
        lv_vbeln = wa_inv-low.
      ELSEIF ls_selopt-property = 'TYPE'.
        READ TABLE ls_selopt-select_options INTO wa_inv INDEX 1.
        IF wa_inv-low = 'COMMERCIAL'.
          form = 'ZSD_COMMERCIAL'.
        ELSEIF wa_inv-low = 'CUSTOM'.
          form = 'ZSD_CUSTOM_NW'.
        ELSEIF wa_inv-low = 'PACKING'.
          form = 'ZSD_POSTSHIP_PACK'.
        ELSEIF wa_inv-low = 'EXCHANGE'.
          form = 'ZBILL_EXCG'.
        ELSEIF wa_inv-low = 'PREPACKING'.
          form = 'ZSD_PRESHIP_PACK'.
        ENDIF.
      ENDIF.
      CLEAR:wa_inv,ls_selopt.
    ENDLOOP.




    me1->execute(
      EXPORTING
        lv_vbeln  = lv_vbeln
        form_name = form
        API_CHECK = 'X'
      IMPORTING
     pdf = wa_ENTITYSET-base64
    ).

    APPEND wa_ENTITYSET TO et_entityset.

  ENDMETHOD.
ENDCLASS.
