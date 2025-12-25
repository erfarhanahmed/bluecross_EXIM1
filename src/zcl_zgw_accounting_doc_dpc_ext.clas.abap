class ZCL_ZGW_ACCOUNTING_DOC_DPC_EXT definition
  public
  inheriting from ZCL_ZGW_ACCOUNTING_DOC_DPC
  create public .

public section.

  methods /IWBEP/IF_MGW_APPL_SRV_RUNTIME~CREATE_DEEP_ENTITY
    redefinition .
protected section.

*  methods BAPI_ACC_DOCUMEN_CREATE_ENTITY
*    redefinition .
private section.
ENDCLASS.



CLASS ZCL_ZGW_ACCOUNTING_DOC_DPC_EXT IMPLEMENTATION.


METHOD /iwbep/if_mgw_appl_srv_runtime~create_deep_entity.
  DATA: li_gl_item1    TYPE STANDARD TABLE OF bapiacgl09,
        lwa_gl_item1   TYPE bapiacgl09,
        li_curr_item1  TYPE STANDARD TABLE OF bapiaccr09,
        lwa_curr_item1 TYPE bapiaccr09,
        li_return1     TYPE STANDARD TABLE OF bapiret2,
        lwa_return1    TYPE bapiret2,
        lv_no_commit1  TYPE flag,
        lwa_header1    TYPE bapiache09.
DATA: lv_postingdt TYPE string.
DATA: lv_docdt     TYPE string.
DATA: OBJ_TYPE  TYPE   BAPIACHE09-OBJ_TYPE,
      OBJ_KEY TYPE  BAPIACHE09-OBJ_KEY,
      OBJ_SYS TYPE  BAPIACHE09-OBJ_SYS.

  DATA: ls_req  TYPE zcl_zgw_accounting_doc_mpc_ext=>ts_deep_entity,  "
        ls_resp TYPE zcl_zgw_accounting_doc_mpc_ext=>ts_deep_entity,
        lo_msg  TYPE REF TO /iwbep/if_message_container,
        lv_set  TYPE string.
  lv_set = iv_entity_set_name.

  io_data_provider->read_entry_data( IMPORTING es_data = ls_req ).
  ls_resp = ls_req.

  lwa_header1-obj_type    = 'BKPFF'.
  lwa_header1-username    = sy-uname.

  lwa_header1-comp_code   = ls_req-compcode.
  lwa_header1-header_txt  = ls_req-headertxt.
  lwa_header1-doc_type    = ls_req-doctype.
  lwa_header1-ref_doc_no  = ls_req-refdocno.

lv_postingdt = ls_req-pstngdate.
lv_docdt     = ls_req-docdate.
CONCATENATE LV_POSTINGDT+0(4) LV_POSTINGDT+4(2) LV_POSTINGDT+6(2) INTO lwa_header1-pstng_date.
CONCATENATE lv_postingdt+0(4) lv_postingdt+4(2) lv_postingdt+6(2) INTO lwa_header1-doc_date.

LOOP AT ls_req-ITEMSET INTO DATA(wa_ITEMSET).
lwa_gl_item1-comp_code  = wa_ITEMSET-compcode.  "'1000'.
lwa_gl_item1-itemno_acc = wa_ITEMSET-itemnoacc.  "'0000000001'.
lwa_gl_item1-gl_account = wa_ITEMSET-glaccount. "'0000022750'.
lwa_gl_item1-item_text  = wa_ITEMSET-itemtext.  "'item test1'.
*lwa_gl_item1-de_cre_ind =

APPEND lwa_gl_item1 TO li_gl_item1.

lwa_curr_item1-itemno_acc  = wa_ITEMSET-itemnoacc. "'0000000001'.
lwa_curr_item1-currency    = 'INR'.
lwa_curr_item1-amt_doccur  = wa_ITEMSET-amtdoccur. "'100'.
APPEND lwa_curr_item1 TO li_curr_item1.

CLEar:wa_ITEMSET.
ENDLOOP.

CALL FUNCTION 'BAPI_ACC_DOCUMENT_POST'
  EXPORTING
    documentheader = lwa_header1
 IMPORTING
   OBJ_TYPE                = OBJ_TYPE
   OBJ_KEY                 = OBJ_KEY
   OBJ_SYS                 = OBJ_SYS
  TABLES
    accountgl      = li_gl_item1
    currencyamount = li_curr_item1
    return         = li_return1.


CLEAR:lwa_return1,lv_no_commit1.
LOOP AT li_return1 INTO lwa_return1 WHERE type = 'E' OR type = 'A' .
 ls_resp-return = 'ERROR'.
CONCATENATE ls_resp-return         lwa_return1-message ','
                                    lwa_return1-message_v1 ','
                                    lwa_return1-message_v2 ','
                                    lwa_return1-message_v3 ','
                                    lwa_return1-message_v4 INTO ls_resp-message.

ENDLOOP.
LOOP AT li_return1 INTO lwa_return1 WHERE type = 'S'.
   ls_resp-return = 'SUCCESS'.

CONCATENATE ls_resp-message  lwa_return1-message ','
                                    lwa_return1-message_v1 ','
                                    lwa_return1-message_v2 ','
                                    lwa_return1-message_v3 ','
                                    lwa_return1-message_v4 INTO ls_resp-message.
ENDLOOP.

ls_resp-document = OBJ_KEY+0(10).
ls_resp-fiscal_year = OBJ_KEY+14(4).
  copy_data_to_ref(
    EXPORTING
      is_data = ls_resp
    CHANGING
      cr_data = er_deep_entity
  ).


ENDMETHOD.
ENDCLASS.
