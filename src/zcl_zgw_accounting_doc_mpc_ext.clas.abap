class ZCL_ZGW_ACCOUNTING_DOC_MPC_EXT definition
  public
  inheriting from ZCL_ZGW_ACCOUNTING_DOC_MPC
  create public .

public section.

  methods DEFINE
    redefinition .
protected section.
private section.
ENDCLASS.



CLASS ZCL_ZGW_ACCOUNTING_DOC_MPC_EXT IMPLEMENTATION.


  method DEFINE.
    DATA:
 lo_annotation     TYPE REF TO /iwbep/if_mgw_odata_annotation,
 lo_entity_type    TYPE REF TO /iwbep/if_mgw_odata_entity_typ,
 lo_complex_type   TYPE REF TO /iwbep/if_mgw_odata_cmplx_type,
 lo_property       TYPE REF TO /iwbep/if_mgw_odata_property,
 lo_entity_set     TYPE REF TO /iwbep/if_mgw_odata_entity_set.

 super->define( ).
 lo_entity_type = model->get_entity_type( iv_entity_name = 'Header' ).
 lo_entity_type->bind_structure( iv_structure_name  = 'ZCL_ZGW_ACCOUNTING_DOC_MPC_EXT=>TS_DEEP_ENTITY' ).

  endmethod.
ENDCLASS.
