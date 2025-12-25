class ZCL_CUSTOM_COMM_PACK_INV_PCE definition
  public
  create public .

public section.

  interfaces IF_HTTP_SERVICE_EXTENSION .

  methods EXECUTE
    importing
      !LV_VBELN type VBELN default '0010300014'
      !FORM_NAME type STRING default 'ZSD_COMMERCIAL'
      !API_CHECK type CHAR1
    exporting
      value(PDF) type STRING .
private section.

  types:
    BEGIN OF ty_param,
             name  TYPE string,
             value TYPE string,
           END OF ty_param .
  types:
    tt_param TYPE STANDARD TABLE OF ty_param WITH EMPTY KEY .

  constants C_CT_PDF type STRING value 'application/pdf' ##NO_TEXT.
  constants:
    c_sid_dev TYPE c LENGTH 3 value 'JNY' ##NO_TEXT.
  constants:
    c_sid_qas TYPE c LENGTH 3 value 'JF4' ##NO_TEXT.
  constants:
    c_sid_prd TYPE c LENGTH 3 value 'KSZ' ##NO_TEXT.
  constants C_FORM_CUSTOM_DEV type STRING value 'Z_SFP_SD_CUSTOM_DEV' ##NO_TEXT.
  constants C_FORM_CUSTOM_QAS type STRING value 'Z_SFP_SD_CUSTOM_QAS' ##NO_TEXT.
  constants C_FORM_CUSTOM_PRD type STRING value 'Z_SFP_SD_CUSTOM_PRD' ##NO_TEXT.
  constants C_FORM_COMM_DEV type STRING value 'Z_SFP_SD_COMMERCIAL_DEV' ##NO_TEXT.
  constants C_FORM_COMM_QAS type STRING value 'Z_SFP_SD_COMMERCIAL_QAS' ##NO_TEXT.
  constants C_FORM_COMM_PRD type STRING value 'Z_SFP_SD_COMMERCIAL_PRD' ##NO_TEXT.
  constants C_FORM_PACK_DEV type STRING value 'Z_SFP_SD_PACKING_DEV' ##NO_TEXT.
  constants C_FORM_PACK_QAS type STRING value 'Z_SFP_SD_PACKING_QAS' ##NO_TEXT.
  constants C_FORM_PACK_PRD type STRING value 'Z_SFP_SD_PACKING_PRD' ##NO_TEXT.
  constants C_XML_PARAM_NAME type STRING value 'XMLDATA' ##NO_TEXT.

*  constants C_XML_PARAM_NAME type STRING value 'XML'.  " <-- exact name from SFP Interface
  methods PARSE_PARAMS
    importing
      !I_URI_QUERY type STRING
      !I_BODY type STRING
    returning
      value(RT_PARAMS) type TT_PARAM .
  methods GET_QUERY_PARAM
    importing
      !I_PARAMS type TT_PARAM
      !I_NAME type STRING
    returning
      value(R_VAL) type STRING .
  methods RENDER_FORM_TO_PDF
    importing
      !I_FORM_NAME type STRING
      !I_LANGUAGE type SYLANGU
      !I_COUNTRY type LAND1
      !I_XML_PARAMNAME type STRING
      !I_XML_BASE64 type STRING
      value(API_CHECK) type CHAR1 optional
    returning
      value(R_PDF) type XSTRING .
  methods BUILD_XML_BASE64
    importing
      !I_BILLINGNO type STRING
    returning
      value(R_B64) type STRING .
  methods SELECT_DEFAULT_FORM
    importing
      !I_FLAG_CUSTOM type ABAP_BOOL
      !I_FLAG_COMM type ABAP_BOOL
      !I_FLAG_PACK type ABAP_BOOL
    returning
      value(R_FORM) type STRING .
ENDCLASS.



CLASS ZCL_CUSTOM_COMM_PACK_INV_PCE IMPLEMENTATION.


  METHOD BUILD_XML_BASE64.
    TYPES: BEGIN OF TY_ADDRESS,
             NAME            TYPE I_CUSTOMER-CUSTOMERNAME,
             STREET1         TYPE C LENGTH 70,
             STREET2         TYPE C LENGTH 45,
             CITY            TYPE I_CUSTOMER-CITYNAME,
             STATE           TYPE ZI_SD_ADDRESS-STATENAME,
             POSTALCODE      TYPE ZI_SD_ADDRESS-POSTALCODE,
             STATECODE       TYPE ZI_SD_ADDRESS-STATECODE,
             GSTIN           TYPE ZI_SD_ADDRESS-TAXNUMBER3,
             TELEPHONENUMBER TYPE ZI_SD_ADDRESS-TELEPHONENUMBER1,
             FAXNO           TYPE ZI_SD_ADDRESS-FAXNUMBER,
             VATNO           TYPE ZI_SD_ADDRESS-VATNO,
             COUNTRY         TYPE ZI_SD_ADDRESS-COUNTRY,
           END OF TY_ADDRESS.

    DATA PLANTADDRESS  TYPE TY_ADDRESS.
    DATA BILLTOADDRESS TYPE TY_ADDRESS.
    DATA SHIPTOADDRESS TYPE TY_ADDRESS.
    DATA SOLDTOADDRESS TYPE TY_ADDRESS.
    DATA NOTIFYADDRESS TYPE TY_ADDRESS.
    DATA LV_TOTAL_AMOUNT TYPE I_BILLINGDOCITEMPRCGELMNTBASIC-CONDITIONAMOUNT.
    DATA LV_AMOUNT_WORDS TYPE SPELL.
    DATA :LV_WORDS_DEC TYPE STRING.
    DATA :LV_AUBEL TYPE VBRP-AUBEL,
          LV_VBELV TYPE VBFA-VBELV,
          LV_ERDAT TYPE VBAK-ERDAT.

    TYPES : BEGIN OF TY_MARM,
              MATNR TYPE MATNR,
              MEINH TYPE LRMEI,
              UMREZ TYPE UMREZ,
              UMREN TYPE UMREN,
            END OF TY_MARM.
    DATA: GW_MARM      TYPE TY_MARM.
    DATA :GT_MARM      TYPE TABLE OF TY_MARM  .
    DATA : LV_PSIZE      TYPE STRING.
    DATA: LV_UMREN      TYPE UMREN.
    DATA : LV_VBRP TYPE VBRP.
    DATA: LV_VBELN TYPE VBRP-VBELN,
          LV_PSTYV TYPE MARM-MEINH.

 DATA : LT_VBRP TYPE  TABLE OF vbrp.
    TYPES: BEGIN OF TY_ITEM,
             MARKANDNOS      TYPE STRING,
             NOOFKINDOFPKGS  TYPE STRING,
             CONTAINER       TYPE STRING,
             HSNCODE         TYPE I_PRODUCTTEXT-PRODUCTNAME,
             HSNTEXT         TYPE I_PRODUCTTEXT-PRODUCTNAME,
             MATDESC         TYPE I_PRODUCTTEXT-PRODUCTNAME,
             QTY             TYPE I_PURCHASEORDERITEMAPI01-ORDERQUANTITY,
             UOM             TYPE I_PURCHASEORDERITEMAPI01-ORDERPRICEUNIT,
             RATE            TYPE I_BILLINGDOCITEMPRCGELMNTBASIC-CONDITIONRATEVALUE,
             AMOUNT          TYPE I_BILLINGDOCITEMPRCGELMNTBASIC-CONDITIONAMOUNT,
             PACK            TYPE TVM5T-BEZEI,
             DESC            TYPE STRING,
             SHIPBLNO        TYPE ZEXI_EXPORT_SHIP_DT-SHIPBLNO,
             SHIPBLDATE      TYPE ZEXI_EXPORT_SHIP_DT-SHIPBLDATE,
             ITEMGROSSWEIGHT TYPE I_BILLINGDOCUMENTITEMBASIC-ITEMGROSSWEIGHT,
             ITEMNETWEIGHT   TYPE I_BILLINGDOCUMENTITEMBASIC-ITEMNETWEIGHT,
*             AMOUNTTOTAL     TYPE I_BILLINGDOCITEMPRCGELMNTBASIC-CONDITIONAMOUNT,
*             inco            TYPE zexi_export_doc_dt-incoterms,
             PROMODESC      TYPE ZEXP_PROMO_MAT-ZMAKTX,
             PROMOQTY       TYPE ZEXP_PROMO_MAT-ZQTY,
           END OF TY_ITEM.

    DATA ITEM    TYPE STANDARD TABLE OF TY_ITEM WITH EMPTY KEY.
    DATA WA_ITEM TYPE TY_ITEM.

    DATA: NAME    TYPE THEAD-TDNAME,
          LINES   TYPE TABLE OF TLINE,
          LV_TEXT TYPE STRING.

    TYPES: BEGIN OF TY_TOTAL,
             GROSSWT     TYPE I_BILLINGDOCITEMPRCGELMNTBASIC-CONDITIONAMOUNT,
             NETWT       TYPE I_BILLINGDOCITEMPRCGELMNTBASIC-CONDITIONAMOUNT,
             TAREWT      TYPE I_BILLINGDOCITEMPRCGELMNTBASIC-CONDITIONAMOUNT,
             PALLETS     TYPE I_BILLINGDOCITEMPRCGELMNTBASIC-CONDITIONAMOUNT,
             FOB         TYPE I_BILLINGDOCITEMPRCGELMNTBASIC-CONDITIONAMOUNT,
             FRIEGHT     TYPE I_BILLINGDOCITEMPRCGELMNTBASIC-CONDITIONAMOUNT,
             INSURANCE   TYPE I_BILLINGDOCITEMPRCGELMNTBASIC-CONDITIONAMOUNT,
             CIF         TYPE I_BILLINGDOCITEMPRCGELMNTBASIC-CONDITIONAMOUNT,
             ADDDUTY     TYPE I_BILLINGDOCITEMPRCGELMNTBASIC-CONDITIONAMOUNT,
             INCO        TYPE ZEXI_EXPORT_DOC_DT-INCOTERMS,
             AMOUNTTOTAL TYPE I_BILLINGDOCITEMPRCGELMNTBASIC-CONDITIONAMOUNT,
             AMTINWORDS  TYPE STRING,
           END OF TY_TOTAL.

DATA: NAME1 TYPE THEAD-TDNAME,
      LV_MARK TYPE TABLE OF TLINE,
      LS_MARK TYPE TLINE,
      LV_MTEXT TYPE STRING.
    DATA ITEMTOTAL TYPE TY_TOTAL.
    DATA LV_DATE  TYPE SY-DATUM.
*    DATA header TYPE i_billingdocumentbasic.
*    DATA billingdocumentitem TYPE i_billingdocumentitembasic.
*    DATA paymentterms TYPE i_customerpaymenttermstext-customerpaymenttermsname.
*    DATA lv_billingno1 TYPE string.
    DATA EXCHANGERATE TYPE P LENGTH 5 DECIMALS 2.
    DATA RATE TYPE P LENGTH 7 DECIMALS 3.

    TYPES: BEGIN OF TY_SHIPPINGEXIM,
             SHIP_DT       TYPE ZEXI_EXPORT_SHIP_DT,
             EXPORT_DOC_DT TYPE ZEXI_EXPORT_DOC_DT,
             EXPORT_GEN_DT TYPE ZEXI_EXPORT_GEN_DT,
           END OF TY_SHIPPINGEXIM.
*    DATA shippingexim TYPE ty_shippingexim.

    TYPES: BEGIN OF TY_LUTARNCDS,
             LUTNO    TYPE STRING,
             FROMDATE TYPE I_BILLINGDOCUMENTBASIC-BILLINGDOCUMENTDATE,
             TODATE   TYPE I_BILLINGDOCUMENTBASIC-BILLINGDOCUMENTDATE,
           END OF TY_LUTARNCDS.
    DATA LUTNO TYPE TY_LUTARNCDS.

    DATA:LV_CUSTOM(1)     TYPE C,
         LV_COMMERICAL(1) TYPE C,
         LV_PACKING(1)    TYPE C.

    DATA LV_BILLINGNO TYPE I_BILLINGDOCUMENTBASIC-BILLINGDOCUMENT.
DATA : LV_NTEXT TYPE STRING,
       LV_CTEXT  TYPE STRING.
******    SELECT SINGLE *
******      FROM i_billingdocumentbasic
******      WHERE billingdocument = @i_billingno
******      INTO @header.
******
    LV_BILLINGNO = I_BILLINGNO.
******    SHIFT lv_billingno1 LEFT DELETING LEADING '0'.
******
******    CLEAR shippingexim.
******    SELECT SINGLE *
******      FROM zexi_export_ship_dt
******      WHERE id = @lv_billingno1
******      INTO @shippingexim-ship_dt.
******
******    SELECT SINGLE *
******      FROM zexi_export_doc_dt
******      WHERE id = @lv_billingno1
******      INTO @shippingexim-export_doc_dt.
******
******    SELECT SINGLE *
******      FROM zexi_export_gen_dt
******      WHERE id = @lv_billingno1
******      INTO @shippingexim-export_gen_dt.
******
******    SELECT SINGLE customerpaymenttermsname
******      FROM i_customerpaymenttermstext
******      WHERE customerpaymentterms = @header-customerpaymentterms
******        AND language = 'E'
******      INTO @paymentterms.
******
******    SELECT SINGLE plant
******      FROM i_billingdocumentitembasic
******      WHERE billingdocument = @header-billingdocument
******      INTO @billingdocumentitem-plant.
******    billingdocumentitem-billingdocument = header-billingdocument.
******
******    DATA np_street TYPE string.
******    CONCATENATE shippingexim-export_gen_dt-cnstreet1 shippingexim-export_gen_dt-cnstreet2 INTO np_street.
******    notifyaddress-name       = shippingexim-export_gen_dt-cnname.
******    notifyaddress-street1    = shippingexim-export_gen_dt-cnstreet.
******    notifyaddress-street2    = np_street.
******    notifyaddress-city       = shippingexim-export_gen_dt-cncity.
******    notifyaddress-postalcode = shippingexim-export_gen_dt-cnpostalcode.
******    notifyaddress-state      = shippingexim-export_gen_dt-cnregion.
******    notifyaddress-country    = shippingexim-export_gen_dt-cncountry.
******
******    DATA billto TYPE i_billingdocumentpartnerbasic-customer.
******    SELECT SINGLE customer
******      FROM i_billingdocumentpartnerbasic
******      WHERE billingdocument = @header-billingdocument
******        AND partnerfunction = 'RE'
******      INTO @billto.
******
******    DATA wa_bp TYPE zi_sd_address.
******    DATA bp_street TYPE string.
******    SELECT SINGLE streetprefixname1, streetprefixname2, streetname, cityname, postalcode,
******                  telephonenumber1, sap_description, statecode, faxnumber, vatno,
******                  zins, vanno, taxnumber3, country
******      FROM zi_sd_address
******      WHERE customer = @billto
******      INTO @wa_bp.
******    CONCATENATE wa_bp-streetprefixname1 wa_bp-streetprefixname2 INTO bp_street.
******    billtoaddress-street1    = wa_bp-streetname.
******    billtoaddress-street2    = bp_street.
******    billtoaddress-city       = wa_bp-cityname.
******    billtoaddress-postalcode = wa_bp-postalcode.
******    billtoaddress-state      = wa_bp-sap_description.
******    billtoaddress-statecode  = wa_bp-statecode.
******    billtoaddress-gstin      = wa_bp-taxnumber3.
******    billtoaddress-country    = wa_bp-country.
******
******    IF header-soldtoparty IS NOT INITIAL.
******      DATA wa_sh TYPE zi_sd_address.
******      DATA sh_street TYPE string.
******      SELECT SINGLE streetprefixname1, streetprefixname2, streetname, cityname, postalcode,
******                    telephonenumber1, sap_description, statecode, taxnumber3, vatno,
******                    customerfullname, country
******        FROM zi_sd_address
******        WHERE customer = @header-soldtoparty
******        INTO @wa_sh.
******      CONCATENATE wa_sh-streetprefixname1 wa_sh-streetprefixname2 INTO sh_street.
******      soldtoaddress-name       = wa_sh-customerfullname.
******      soldtoaddress-street1    = wa_sh-streetname.
******      soldtoaddress-street2    = sh_street.
******      soldtoaddress-city       = wa_sh-cityname.
******      soldtoaddress-postalcode = wa_sh-postalcode.
******      soldtoaddress-state      = wa_sh-sap_description.
******      soldtoaddress-statecode  = wa_sh-statecode.
******      soldtoaddress-gstin      = wa_sh-taxnumber3.
******      soldtoaddress-country    = wa_sh-country.
******    ENDIF.
******
******    DATA shipto TYPE i_billingdocumentpartnerbasic-customer.
******    SELECT SINGLE customer
******      FROM i_billingdocumentpartnerbasic
******      WHERE billingdocument = @header-billingdocument
******        AND partnerfunction = 'WE'
******      INTO @shipto.
******
******    IF shipto IS NOT INITIAL.
******      DATA wa_sp TYPE zi_sd_address.
******      DATA sp_street TYPE string.
******      SELECT SINGLE streetprefixname1, streetprefixname2, streetname, cityname, postalcode,
******                    telephonenumber1, sap_description, statecode, faxnumber, vatno,
******                    taxnumber3, customerfullname, country
******        FROM zi_sd_address
******        WHERE customer = @shipto
******        INTO @wa_sp.
******      CONCATENATE wa_sp-streetprefixname1 wa_sp-streetprefixname2 INTO sp_street.
******      shiptoaddress-name            = wa_sp-customerfullname.
******      shiptoaddress-street1         = wa_sp-streetname.
******      shiptoaddress-street2         = bp_street.
******      shiptoaddress-city            = wa_sp-cityname.
******      shiptoaddress-postalcode      = wa_sp-postalcode.
******      shiptoaddress-state           = wa_sp-sap_description.
******      shiptoaddress-statecode       = wa_sp-statecode.
******      shiptoaddress-gstin           = wa_sp-taxnumber3.
******      shiptoaddress-faxno           = wa_sp-faxnumber.
******      shiptoaddress-vatno           = wa_sp-vatno.
******      shiptoaddress-telephonenumber = wa_sp-telephonenumber1.
******      shiptoaddress-country         = wa_sp-country.
******    ENDIF.
******
******    DATA plantaddid TYPE i_plant-addressid.
******    SELECT SINGLE addressid
******      FROM i_plant
******      WHERE plant = @billingdocumentitem-plant
******      INTO @plantaddid.
******
******    IF plantaddid IS NOT INITIAL.
******      DATA wa_plantaddress TYPE i_address_2.
******      DATA plant_street TYPE string.
******      DATA lv_regionname TYPE string.
******
******      SELECT SINGLE *
******        FROM i_address_2
******        WHERE addressid = @plantaddid
******        INTO @wa_plantaddress.
******
******      SELECT SINGLE regionname
******        FROM i_regiontext
******        WHERE region   = @wa_plantaddress-region
******          AND country  = @wa_plantaddress-country
******          AND language = 'E'
******        INTO @lv_regionname.
******
******      CONCATENATE wa_plantaddress-streetsuffixname1 wa_plantaddress-streetsuffixname2 INTO plant_street.
******      plantaddress-name       = wa_plantaddress-addresseefullname.
******      plantaddress-street1    = wa_plantaddress-streetname.
******      plantaddress-street2    = plant_street.
******      plantaddress-city       = wa_plantaddress-cityname.
******      plantaddress-postalcode = wa_plantaddress-postalcode.
******      plantaddress-state      = lv_regionname.
******      plantaddress-statecode  = wa_plantaddress-region.
******      plantaddress-gstin      = ''.
******    ENDIF.
******
******    CLEAR lutno.
******
******    DATA billdocitem_tab TYPE STANDARD TABLE OF i_billingdocumentitembasic WITH EMPTY KEY.
******    DATA wa_billingdocitem TYPE i_billingdocumentitembasic.
******    SELECT *
******      FROM i_billingdocumentitembasic
******      WHERE billingdocument = @header-billingdocument
******      INTO TABLE @billdocitem_tab.
******
******    DATA hsntable TYPE STANDARD TABLE OF i_productplantbasic WITH EMPTY KEY.
******    IF billdocitem_tab IS NOT INITIAL.
******      SELECT consumptiontaxctrlcode, product, plant
******        FROM i_productplantbasic
******        FOR ALL ENTRIES IN @billdocitem_tab
******        WHERE product = @billdocitem_tab-product
******          AND plant   = @billdocitem_tab-plant
******          AND consumptiontaxctrlcode <> ' '
******        INTO CORRESPONDING FIELDS OF TABLE @hsntable.
******    ENDIF.
******
******    exchangerate = header-accountingexchangerate.
******
******    DATA it_prcd TYPE STANDARD TABLE OF i_billingdocitemprcgelmntbasic WITH EMPTY KEY.
******    IF billdocitem_tab IS NOT INITIAL.
******      SELECT conditiontype,
******             conditionratevalue,
******             conditionamount,
******             conditionrateamount,
******             conditionbasevalue,
******             conditionbasequantity,
******             billingdocument,
******             billingdocumentitem
******        FROM i_billingdocitemprcgelmntbasic
******        FOR ALL ENTRIES IN @billdocitem_tab
******        WHERE billingdocument     = @billdocitem_tab-billingdocument
******          AND billingdocumentitem = @billdocitem_tab-billingdocumentitem
******          AND conditioninactivereason <> 'M'
******        INTO CORRESPONDING FIELDS OF TABLE @it_prcd.
******    ENDIF.
******DATA: LV_GROSS_WEIGHT TYPE BRGEW_15.
******DATA: LV_NTGEW TYPE NTGEW_15.
******
******    LOOP AT billdocitem_tab INTO wa_billingdocitem.
******      DATA lv_mark TYPE string.
******      DATA lv_pkgs TYPE string.
******      DATA wa_hsn  TYPE i_productplantbasic.
******      DATA wa_devrate TYPE i_billingdocitemprcgelmntbasic.
******      DATA wa_pmp0    TYPE i_billingdocitemprcgelmntbasic.
******      DATA wa_pcip    TYPE i_billingdocitemprcgelmntbasic.
******
******      CLEAR lv_mark.
******      CLEAR lv_pkgs.
******
******      READ TABLE hsntable INTO wa_hsn WITH KEY product = wa_billingdocitem-product
******                                             plant   = wa_billingdocitem-plant.
******
******      wa_item-markandnos     = lv_mark.
******      wa_item-noofkindofpkgs = lv_pkgs.
******      wa_item-hsncode        = wa_hsn-consumptiontaxctrlcode.
******      wa_item-matdesc        = wa_billingdocitem-billingdocumentitemtext.
******      wa_item-qty            = wa_billingdocitem-billingquantity.
******      wa_item-uom            = wa_billingdocitem-billingquantityunit.
******
******      CLEAR rate.
******      READ TABLE it_prcd INTO wa_devrate WITH KEY conditiontype = 'ZDEV'.
******      IF sy-subrc = 0.
******        rate = wa_devrate-conditionratevalue.
******      ENDIF.
******      IF rate IS INITIAL.
******        READ TABLE it_prcd INTO wa_pmp0 WITH KEY conditiontype = 'PMP0'.
******        IF sy-subrc = 0.
******          rate = wa_pmp0-conditionratevalue.
******        ENDIF.
******      ENDIF.
******      IF rate IS INITIAL.
******        READ TABLE it_prcd INTO wa_pcip WITH KEY conditiontype = 'PCIP'.
******        IF sy-subrc = 0.
******          rate = wa_pcip-conditionratevalue.
******        ENDIF.
******      ENDIF.
******
******      wa_item-rate   = rate.
******      wa_item-amount = wa_item-rate * wa_item-qty.
******LV_GROSS_WEIGHT =  LV_GROSS_WEIGHT + wa_billingdocitem-itemgrossweight.
******LV_NTGEW        = LV_NTGEW + wa_billingdocitem-itemnetweight.
******      APPEND wa_item TO item.
******      CLEAR wa_item.
******    ENDLOOP.
******itemtotal-grosswt = LV_GROSS_WEIGHT.
******itemtotal-netwt   = LV_NTGEW.
******    DATA it_frt TYPE STANDARD TABLE OF i_billingdocitemprcgelmntbasic WITH EMPTY KEY.
******    DATA wa_frt TYPE i_billingdocitemprcgelmntbasic.
******    SELECT DISTINCT SUM( conditionamount ) AS conditionamount,
******                    conditionratevalue,
******                    billingdocument,
******                    conditiontype
******      FROM i_billingdocitemprcgelmntbasic
******      WHERE billingdocument = @billingdocumentitem-billingdocument
******        AND conditiontype   = 'YBHD'
******      GROUP BY billingdocument, conditionratevalue, conditiontype
******      INTO CORRESPONDING FIELDS OF TABLE @it_frt.
******    READ TABLE it_frt INTO wa_frt WITH KEY conditiontype = 'YBHD'.
******    IF sy-subrc = 0.
******      DATA frt TYPE p LENGTH 10 DECIMALS 3.
******      frt = wa_frt-conditionamount * exchangerate.
******      itemtotal-frieght = frt.
******    ENDIF.
******
******    DATA it_ins TYPE STANDARD TABLE OF i_billingdocitemprcgelmntbasic WITH EMPTY KEY.
******    DATA wa_ins TYPE i_billingdocitemprcgelmntbasic.
******    SELECT DISTINCT SUM( conditionamount ) AS conditionamount,
******                    conditionratevalue,
******                    billingdocument,
******                    conditiontype
******      FROM i_billingdocitemprcgelmntbasic
******      WHERE billingdocument = @billingdocumentitem-billingdocument
******        AND conditiontype   = 'FIN1'
******      GROUP BY billingdocument, conditionratevalue, conditiontype
******      INTO CORRESPONDING FIELDS OF TABLE @it_ins.
******    READ TABLE it_ins INTO wa_ins WITH KEY conditiontype = 'FIN1'.
******    IF sy-subrc = 0.
******      DATA ins TYPE p LENGTH 10 DECIMALS 3.
******      ins = wa_ins-conditionamount * exchangerate.
******      itemtotal-insurance = ins.
******    ENDIF.
******
******    DATA it_addduty TYPE STANDARD TABLE OF i_billingdocitemprcgelmntbasic WITH EMPTY KEY.
******    DATA wa_addduty TYPE i_billingdocitemprcgelmntbasic.
******    SELECT DISTINCT SUM( conditionamount ) AS conditionamount,
******                    conditionratevalue,
******                    billingdocument,
******                    conditiontype
******      FROM i_billingdocitemprcgelmntbasic
******      WHERE billingdocument = @billingdocumentitem-billingdocument
******        AND conditiontype   = 'ZDTY'
******      GROUP BY billingdocument, conditionratevalue, conditiontype
******      INTO CORRESPONDING FIELDS OF TABLE @it_addduty.
******    READ TABLE it_addduty INTO wa_addduty WITH KEY conditiontype = 'ZDTY'.
******    IF sy-subrc = 0.
******      itemtotal-addduty = wa_addduty-conditionamount.
******    ENDIF.
    """""""""""""""""""""""""""""""""""""""""""""""""aDDED BY NC""""""""""""""""""""""""""""""""""""""""""""""""""""""""
**********************************************************************
*****Header

*BillingDocument,
*      BillingDocumentDate,
*      PurchaseOrderByCustomer,
*      IncotermsClassification,
*      IncotermsLocation1,
*      TransactionCurrency,
*      CustomerPaymentTerms,
*      SoldToParty,
*      AccountingExchangeRate


    SELECT SINGLE I_BILLINGDOCUMENTBASIC~BILLINGDOCUMENT,I_BILLINGDOCUMENTBASIC~BILLINGDOCUMENTDATE,I_SALESORDER~SALESORDER ,I_SALESORDER~PURCHASEORDERBYCUSTOMER,I_SALESORDER~CREATIONDATE,
    I_BILLINGDOCUMENTBASIC~INCOTERMSCLASSIFICATION,I_BILLINGDOCUMENTBASIC~INCOTERMSLOCATION1,I_BILLINGDOCUMENTBASIC~TRANSACTIONCURRENCY,I_BILLINGDOCUMENTBASIC~CUSTOMERPAYMENTTERMS,
    I_BILLINGDOCUMENTBASIC~SOLDTOPARTY,I_BILLINGDOCUMENTBASIC~ACCOUNTINGEXCHANGERATE,I_BILLINGDOCUMENTBASIC~DOCUMENTREFERENCEID ,VBRP~AUBEL,VBFA~VBELV,VBAK~ERDAT
    FROM I_BILLINGDOCUMENTBASIC
    LEFT OUTER JOIN I_BILLINGDOCUMENTITEMBASIC ON I_BILLINGDOCUMENTBASIC~BILLINGDOCUMENT = I_BILLINGDOCUMENTITEMBASIC~BILLINGDOCUMENT
    LEFT OUTER JOIN I_SALESORDER ON I_SALESORDER~SALESORDER = I_BILLINGDOCUMENTITEMBASIC~SALESDOCUMENT
   """""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""
    LEFT OUTER JOIN VBRP ON VBRP~VBELN = I_BILLINGDOCUMENTBASIC~BILLINGDOCUMENT
    LEFT OUTER JOIN VBFA ON VBFA~VBELN = VBRP~AUBEL AND  VBTYP_V = 'B'
    LEFT OUTER JOIN VBAK ON VBAK~VBELN = VBFA~VBELV
    "left OUTER JOIN VBAK on VBAK~VBELN = VBFA~VBELV
    WHERE I_BILLINGDOCUMENTBASIC~BILLINGDOCUMENT = @LV_BILLINGNO
    INTO @DATA(HEADER).

    DATA(LV_BILLINGNO1) = LV_BILLINGNO.

    SHIFT LV_BILLINGNO1 LEFT DELETING LEADING '0'.

    SELECT SINGLE *
    FROM ZEXI_EXPORT_SHIP_DT AS SHIP_DT
    LEFT JOIN ZEXI_EXPORT_DOC_DT AS EXPORT_DOC_DT ON EXPORT_DOC_DT~ID = SHIP_DT~ID
    LEFT JOIN ZEXI_EXPORT_GEN_DT AS EXPORT_GEN_DT ON EXPORT_GEN_DT~ID = SHIP_DT~ID
    WHERE SHIP_DT~ID = @LV_BILLINGNO1
    INTO @DATA(SHIPPINGEXIM).

    SELECT SINGLE CUSTOMERPAYMENTTERMSNAME
    FROM I_CUSTOMERPAYMENTTERMSTEXT
    WHERE CUSTOMERPAYMENTTERMS = @HEADER-CUSTOMERPAYMENTTERMS
    AND LANGUAGE  = 'E'
    INTO @DATA(PAYMENTTERMS).

*    SELECT SINGLE AUBEL FROM VBRP INTO @LV_AUBEL WHERE VBELN =  @HEADER-BILLINGDOCUMENT.
*    SELECT SINGLE VBELV FROM VBFA INTO LV_VBELV WHERE VBELN = LV_AUBEL AND VBTYP_V = 'B'.
*    SELECT SINGLE ERDAT FROM VBAK INTO LV_ERDAT WHERE VBELN = LV_VBELV.


**********************************************************************

    SELECT SINGLE BILLINGDOCUMENT,PLANT
    FROM I_BILLINGDOCUMENTITEMBASIC
    WHERE BILLINGDOCUMENT EQ @HEADER-BILLINGDOCUMENT
    INTO @DATA(BILLINGDOCUMENTITEM).

*****Notify Party
    CONCATENATE SHIPPINGEXIM-EXPORT_GEN_DT-CNSTREET1 SHIPPINGEXIM-EXPORT_GEN_DT-CNSTREET2 INTO DATA(NP_STREET).
    NOTIFYADDRESS-NAME          = SHIPPINGEXIM-EXPORT_GEN_DT-CNNAME.

    SHIFT NOTIFYADDRESS-NAME LEFT DELETING LEADING SPACE.
    NOTIFYADDRESS-STREET1       = SHIPPINGEXIM-EXPORT_GEN_DT-CNSTREET.
    NOTIFYADDRESS-STREET2       = NP_STREET.
    NOTIFYADDRESS-CITY          = SHIPPINGEXIM-EXPORT_GEN_DT-CNCITY.
    NOTIFYADDRESS-POSTALCODE    = SHIPPINGEXIM-EXPORT_GEN_DT-CNPOSTALCODE.
    NOTIFYADDRESS-STATE         = SHIPPINGEXIM-EXPORT_GEN_DT-CNREGION.
    NOTIFYADDRESS-COUNTRY       = SHIPPINGEXIM-EXPORT_GEN_DT-CNCOUNTRY.
*    notifyaddress-gstin         = shippingexim-export_gen_dt-cn.


*****Bill to Party
    SELECT SINGLE CUSTOMER
    FROM I_BILLINGDOCUMENTPARTNERBASIC
    WHERE BILLINGDOCUMENT = @HEADER-BILLINGDOCUMENT
    AND PARTNERFUNCTION = 'RE'
    INTO @DATA(BILLTO).

    SELECT SINGLE STREETPREFIXNAME1,STREETPREFIXNAME2,STREETNAME,CITYNAME,POSTALCODE,TELEPHONENUMBER1,
    SAP_DESCRIPTION,STATECODE,FAXNUMBER,VATNO,ZINS,VANNO,TAXNUMBER3,COUNTRY
    FROM ZI_SD_ADDRESS
    WHERE CUSTOMER  = @BILLTO
    INTO @DATA(WA_BP).
    CONCATENATE  WA_BP-STREETPREFIXNAME1 WA_BP-STREETPREFIXNAME2 INTO DATA(BP_STREET).
    BILLTOADDRESS-STREET1       = WA_BP-STREETNAME.
    BILLTOADDRESS-STREET2       = BP_STREET.
    BILLTOADDRESS-CITY          = WA_BP-CITYNAME.
    BILLTOADDRESS-POSTALCODE    = WA_BP-POSTALCODE.
    BILLTOADDRESS-STATE         = WA_BP-SAP_DESCRIPTION.
    BILLTOADDRESS-STATECODE     = WA_BP-STATECODE.
    BILLTOADDRESS-GSTIN         = WA_BP-TAXNUMBER3.
    BILLTOADDRESS-COUNTRY       = WA_BP-COUNTRY.


*****Sold to Party
    IF HEADER-SOLDTOPARTY IS NOT INITIAL.
      SELECT SINGLE STREETPREFIXNAME1,STREETPREFIXNAME2,STREETNAME,CITYNAME,POSTALCODE,TELEPHONENUMBER1,
      SAP_DESCRIPTION,STATECODE,TAXNUMBER3,VATNO,CUSTOMERFULLNAME,COUNTRY
      FROM ZI_SD_ADDRESS
      WHERE CUSTOMER  = @HEADER-SOLDTOPARTY
      INTO @DATA(WA_SH).
      CONCATENATE  WA_SH-STREETPREFIXNAME1 WA_SH-STREETPREFIXNAME2 INTO DATA(SH_STREET).
      SOLDTOADDRESS-NAME          = WA_SH-CUSTOMERFULLNAME.


      SHIFT SOLDTOADDRESS-NAME LEFT DELETING LEADING SPACE.
      SOLDTOADDRESS-STREET1               = WA_SH-STREETNAME.
      SOLDTOADDRESS-STREET2               = SH_STREET.
      SOLDTOADDRESS-CITY                  = WA_SH-CITYNAME.
      SOLDTOADDRESS-POSTALCODE            = WA_SH-POSTALCODE.
      SOLDTOADDRESS-STATE                 = WA_SH-SAP_DESCRIPTION.
      SOLDTOADDRESS-STATECODE             = WA_SH-STATECODE.
      SOLDTOADDRESS-GSTIN                 = WA_SH-TAXNUMBER3.
      SOLDTOADDRESS-COUNTRY               = WA_SH-COUNTRY.
      SOLDTOADDRESS-TELEPHONENUMBER       = WA_SH-TELEPHONENUMBER1 .
    ENDIF.

*****Ship to Party
    SELECT SINGLE CUSTOMER
    FROM I_BILLINGDOCUMENTPARTNERBASIC
    WHERE BILLINGDOCUMENT = @HEADER-BILLINGDOCUMENT
    AND PARTNERFUNCTION = 'WE'
    INTO @DATA(SHIPTO).

    IF SHIPTO IS NOT INITIAL.
      SELECT SINGLE STREETPREFIXNAME1,STREETPREFIXNAME2,STREETNAME,CITYNAME,POSTALCODE,TELEPHONENUMBER1,
      SAP_DESCRIPTION,STATECODE,FAXNUMBER,VATNO,TAXNUMBER3,CUSTOMERFULLNAME,COUNTRY
      FROM ZI_SD_ADDRESS
      WHERE CUSTOMER  = @SHIPTO
      INTO @DATA(WA_SP).
      CONCATENATE  WA_SP-STREETPREFIXNAME1 WA_SP-STREETPREFIXNAME2 INTO DATA(SP_STREET).
      SHIPTOADDRESS-NAME            = WA_SP-CUSTOMERFULLNAME.

      SHIFT SHIPTOADDRESS-NAME LEFT DELETING LEADING SPACE.
      SHIPTOADDRESS-STREET1         = WA_SP-STREETNAME.
      SHIPTOADDRESS-STREET2         = BP_STREET.
      SHIPTOADDRESS-CITY            = WA_SP-CITYNAME.
      SHIPTOADDRESS-POSTALCODE      = WA_SP-POSTALCODE.
      SHIPTOADDRESS-STATE           = WA_SP-SAP_DESCRIPTION.
      SHIPTOADDRESS-STATECODE       = WA_SP-STATECODE.
      SHIPTOADDRESS-GSTIN           = WA_SP-TAXNUMBER3.
      SHIPTOADDRESS-FAXNO           = WA_SP-FAXNUMBER.
      SHIPTOADDRESS-VATNO           = WA_SP-VATNO.
      SHIPTOADDRESS-TELEPHONENUMBER = WA_SP-TELEPHONENUMBER1.
      SHIPTOADDRESS-COUNTRY         = WA_SP-COUNTRY.
    ENDIF.



*****Plant
    SELECT SINGLE ADDRESSID FROM I_PLANT
    WHERE PLANT EQ @BILLINGDOCUMENTITEM-PLANT
    INTO @DATA(PLANTADDID).

    IF PLANTADDID IS NOT INITIAL.

      SELECT SINGLE I_ADDRESS_2~STREETSUFFIXNAME1,I_ADDRESS_2~STREETSUFFIXNAME2,I_ADDRESS_2~ADDRESSEEFULLNAME,
      I_ADDRESS_2~STREETNAME,I_ADDRESS_2~CITYNAME,I_ADDRESS_2~POSTALCODE,I_REGIONTEXT~REGIONNAME,
      ZI_STATE_CODE~STATECODE
      FROM I_ADDRESS_2 WITH PRIVILEGED ACCESS
            JOIN I_REGIONTEXT     ON I_REGIONTEXT~REGION      = I_ADDRESS_2~REGION
                                  AND I_REGIONTEXT~COUNTRY    = I_ADDRESS_2~COUNTRY
                                  AND LANGUAGE                = 'E'
            JOIN ZI_STATE_CODE ON ZI_STATE_CODE~REGION  = I_ADDRESS_2~REGION
            WHERE ADDRESSID  = @PLANTADDID
            INTO @DATA(WA_PLANTADDRESS).

*      SELECT SINGLE businessplace
*      FROM i_in_plantbusinessplacedetail   """""""""""""" CMT BY NC
*      WHERE plant = @billingdocumentitem-plant
*      INTO @DATA(plantbusinessplacedetail).
*
*      SELECT SINGLE in_gstidentificationnumber
*      FROM i_in_businessplacetaxdetail
*      WHERE businessplace = @plantbusinessplacedetail
*      INTO @plantaddress-gstin. "Plant GSTIN

      CONCATENATE  WA_PLANTADDRESS-STREETSUFFIXNAME1 WA_PLANTADDRESS-STREETSUFFIXNAME2 INTO DATA(PLANT_STREET).
      PLANTADDRESS-NAME        = WA_PLANTADDRESS-ADDRESSEEFULLNAME.

      SHIFT PLANTADDRESS-NAME LEFT DELETING LEADING SPACE.
      PLANTADDRESS-STREET1     = WA_PLANTADDRESS-STREETNAME.
      PLANTADDRESS-STREET2     = PLANT_STREET.
      PLANTADDRESS-CITY        = WA_PLANTADDRESS-CITYNAME.
      PLANTADDRESS-POSTALCODE  = WA_PLANTADDRESS-POSTALCODE.
      PLANTADDRESS-STATE       = WA_PLANTADDRESS-REGIONNAME.
      PLANTADDRESS-STATECODE   = WA_PLANTADDRESS-STATECODE.
    ENDIF.

*    SELECT SINGLE *
*    FROM zi_lutarncds
*    WHERE plant  = @billingdocumentitem-plant
*    AND fromdate <= @header-billingdocumentdate
*    AND todate   >= @header-billingdocumentdate
*    INTO @DATA(lutno).


**********************************************************************
*****Item

    SELECT *
    FROM I_BILLINGDOCUMENTITEMBASIC
    WHERE BILLINGDOCUMENT = @HEADER-BILLINGDOCUMENT
    INTO TABLE @DATA(BILLDOCITEM).

    IF BILLDOCITEM[] IS NOT INITIAL.
      SELECT CONSUMPTIONTAXCTRLCODE,PRODUCT,PLANT
      FROM  I_PRODUCTPLANTBASIC
      FOR ALL ENTRIES IN @BILLDOCITEM
       WHERE PRODUCT = @BILLDOCITEM-PRODUCT
       AND PLANT   = @BILLDOCITEM-PLANT
       AND CONSUMPTIONTAXCTRLCODE <> ' '
       INTO TABLE @DATA(HSNTABLE).
    ENDIF.


********PRCD ELEMENTS********
*    DATA exchangerate TYPE p LENGTH 5 DECIMALS 2.
*    DATA rate TYPE p LENGTH 7 DECIMALS 3.
    EXCHANGERATE = HEADER-ACCOUNTINGEXCHANGERATE.

    IF BILLDOCITEM[] IS NOT INITIAL.
      SELECT CONDITIONTYPE, CONDITIONRATEVALUE, CONDITIONAMOUNT,CONDITIONRATEAMOUNT,CONDITIONBASEVALUE,CONDITIONBASEQUANTITY
      FROM I_BILLINGDOCITEMPRCGELMNTBASIC
      FOR ALL ENTRIES IN @BILLDOCITEM
      WHERE BILLINGDOCUMENT = @BILLDOCITEM-BILLINGDOCUMENT
                         AND BILLINGDOCUMENTITEM = @BILLDOCITEM-BILLINGDOCUMENTITEM
                         AND CONDITIONINACTIVEREASON <> 'M'
      INTO TABLE @DATA(IT_PRCD).
    ENDIF.


**********************************************************************


    SELECT MATNR , AUBEL, VKORG_ANA , VTWEG_ANA , VBELN , POSNR , PSTYV
      FROM   VBRP
       INTO TABLE @DATA(IT_VBRP)
        FOR ALL ENTRIES IN @BILLDOCITEM
          WHERE  VBELN = @BILLDOCITEM-BILLINGDOCUMENT
          AND    POSNR = @BILLDOCITEM-BILLINGDOCUMENTITEM
          AND    MATNR = @BILLDOCITEM-MATERIAL.


    IF SY-SUBRC EQ 0 .
      SELECT MATNR , VKORG ,VTWEG , MVGR5
        FROM MVKE
          INTO TABLE @DATA(IT_MVKE)
            FOR ALL ENTRIES IN @IT_VBRP
              WHERE MATNR = @IT_VBRP-MATNR
               AND  VKORG = @IT_VBRP-VKORG_ANA
               AND  VTWEG = @IT_VBRP-VTWEG_ANA .
      IF SY-SUBRC EQ 0 .
        SELECT * FROM TVM5T
          INTO TABLE @DATA(IT_TVM5T)
           FOR ALL ENTRIES IN @IT_MVKE
             WHERE MVGR5 = @IT_MVKE-MVGR5
             AND   SPRAS = @SY-LANGU .
      ENDIF.

    ENDIF.

    CLEAR : NAME ,  LINES  , LV_TEXT .

    LOOP AT BILLDOCITEM INTO DATA(BILLINGDOCITEM).

      READ TABLE IT_VBRP INTO DATA(WA_VBRP) WITH KEY  VBELN = BILLINGDOCITEM-BILLINGDOCUMENT
                                                      POSNR = BILLINGDOCITEM-BILLINGDOCUMENTITEM
                                                      MATNR = BILLINGDOCITEM-MATERIAL.

      IF SY-SUBRC EQ 0.

        READ TABLE IT_MVKE INTO DATA(WA_MVKE) WITH KEY MATNR = WA_VBRP-MATNR
                                                       VKORG = WA_VBRP-VKORG_ANA
                                                       VTWEG = WA_VBRP-VTWEG_ANA .

        IF SY-SUBRC EQ 0 .
          READ TABLE IT_TVM5T INTO DATA(WA_TVM5T) WITH KEY MVGR5 = WA_MVKE-MVGR5 .
          IF SY-SUBRC EQ 0 .
            WA_ITEM-PACK    = WA_TVM5T-BEZEI .
          ENDIF.
        ENDIF.

        CLEAR :NAME .

        DATA(LV_LENGTH) = STRLEN( WA_VBRP-MATNR ).


        DATA(LV_SP)   = 40  .
        DATA(LV_SPACES) = REPEAT( VAL = SPACE OCC = LV_SP ).


        DATA(LV_NAME) = |{ WA_VBRP-MATNR  WIDTH = LV_SP ALIGN = LEFT }|." { wa_vbrp-vkorg_ana } | ." {wa_vbrp-vtweg_ana }|.
        LV_LENGTH  = STRLEN( LV_NAME ).
*        data(lv_name) =  wa_vbrp-matnr && repeat( val = ' ' occ = 40 ) && wa_vbrp-vkorg_ana && wa_vbrp-vtweg_ana .

        CONCATENATE LV_NAME WA_VBRP-VKORG_ANA WA_VBRP-VTWEG_ANA INTO DATA(LV_NM) .

        NAME  = LV_NM .


        CALL FUNCTION 'READ_TEXT'
          EXPORTING
            CLIENT                  = SY-MANDT
            ID                      = '0001'
            LANGUAGE                = SY-LANGU
            NAME                    = NAME
            OBJECT                  = 'MVKE'
          TABLES
            LINES                   = LINES
          EXCEPTIONS
            ID                      = 1
            LANGUAGE                = 2
            NAME                    = 3
            NOT_FOUND               = 4
            OBJECT                  = 5
            REFERENCE_CHECK         = 6
            WRONG_ACCESS_TO_ARCHIVE = 7
            OTHERS                  = 8.
        IF SY-SUBRC <> 0.
* Implement suitable error handling here
        ENDIF.


        LOOP AT LINES INTO DATA(LS_LINE).
          CONCATENATE LV_TEXT LS_LINE-TDLINE INTO LV_TEXT SEPARATED BY SPACE.
        ENDLOOP.
        REFRESH: LINES .
        SHIFT LV_TEXT LEFT DELETING LEADING SPACE.
        IF WA_ITEM-DESC IS INITIAL.
        WA_ITEM-DESC = LV_TEXT .
        ENDIF.
         IF WA_VBRP-PSTYV = 'ZANN'.
           WA_ITEM-DESC = ' '.
         ENDIF.
        """""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""
        WA_ITEM-ITEMGROSSWEIGHT = BILLINGDOCITEM-ITEMGROSSWEIGHT .
        WA_ITEM-ITEMNETWEIGHT   = BILLINGDOCITEM-ITEMNETWEIGHT   .
        WA_ITEM-SHIPBLNO = SHIPPINGEXIM-SHIP_DT-SHIPBLNO.
        WA_ITEM-SHIPBLDATE = SHIPPINGEXIM-SHIP_DT-SHIPBLDATE.

      ENDIF .
      CLEAR : LV_TEXT .
*      wa_item-markandnos     = me->itemtext(
*                             billingdocument     = billingdocitem-billingdocument
*                             billingdocumentitem = billingdocitem-billingdocumentitem
*                             textid              = 'TX15'
*                           ).

*      wa_item-noofkindofpkgs = me->itemtext(
*                             billingdocument     = billingdocitem-billingdocument
*                             billingdocumentitem = billingdocitem-billingdocumentitem
*                             textid              = 'TX06'
*                           ).

      SELECT * FROM VBRP INTO @LV_VBRP
        FOR ALL ENTRIES IN @BILLDOCITEM
        WHERE VBELN = @BILLDOCITEM-BILLINGDOCUMENT.
     Endselect.
      IF SY-SUBRC = 0.
        SELECT MATNR MEINH UMREZ UMREN FROM MARM INTO TABLE GT_MARM
          WHERE MATNR = LV_VBRP-MATNR.
      ENDIF.
DATA : LS_VBELV TYPE VBFA-VBELV.
DATA : LV_PROMO TYPE ZEXP_PROMO_MAT.

      LV_VBELN = LV_VBRP-VBELN.
      IF LV_VBRP IS NOT INITIAL.
        SELECT VBELV FROM VBFA INTO LS_VBELV WHERE VBELN = LV_VBRP-AUBEL .
        ENDSELECT.
        IF SY-SUBRC = 0.
          SELECT * FROM ZEXP_PROMO_MAT INTO LV_PROMO WHERE VBELN = LS_VBELV.
            ENDSELECT.
        ENDIF.
        WA_ITEM-PROMODESC = LV_PROMO-ZMAKTX.
        WA_ITEM-PROMOQTY = LV_PROMO-ZQTY.
      ENDIF.

*   read table gt_marm into gw_marm with key matnr = LV_VBRP-MATNR.
*    if sy-subrc = 0.
*      LV_pstyv =  gw_marm-meinh.
*    endif.

      CASE LV_VBRP-MVGR1.
        WHEN 'TAB' OR 'CAP'.
          CLEAR GW_MARM.
          READ TABLE GT_MARM INTO GW_MARM WITH KEY MATNR = LV_VBRP-MATNR MEINH = 'STP'.
          IF SY-SUBRC = 0.
            CLEAR: LV_PSIZE, LV_UMREN.
            LV_UMREN = GW_MARM-UMREZ  .
            IF  LV_VBRP-MVGR1 = 'TAB' OR LV_VBRP-MVGR1 = 'CAP'.
              WA_ITEM-UOM     = 'BOX'.
              WA_ITEM-QTY = BILLINGDOCITEM-BILLINGQUANTITY / LV_UMREN.
            ELSE.
              WA_ITEM-QTY = BILLINGDOCITEM-BILLINGQUANTITY..
            ENDIF.

          ENDIF.
          READ TABLE GT_MARM INTO GW_MARM WITH KEY MATNR = LV_VBRP-MATNR MEINH = 'BOX'.
          IF SY-SUBRC = 0.
            CLEAR: LV_PSIZE, LV_UMREN.
            LV_UMREN =  GW_MARM-UMREZ.

            IF  LV_VBRP-MVGR1 ='TAB' OR LV_VBRP-MVGR1 = 'CAP'.
              WA_ITEM-UOM     = 'BOX'.
              WA_ITEM-QTY = BILLINGDOCITEM-BILLINGQUANTITY / LV_UMREN.
            ELSE.
              WA_ITEM-QTY = BILLINGDOCITEM-BILLINGQUANTITY..
            ENDIF.

          ENDIF.
        WHEN 'GEL' OR 'LIQ'.
          CLEAR GW_MARM.
          READ TABLE GT_MARM INTO GW_MARM WITH KEY MATNR = LV_VBRP-MATNR MEINH = LV_VBRP-MEINS."i.e.'EA'.
          IF SY-SUBRC = 0.
            CLEAR: LV_PSIZE, LV_UMREN.
            LV_UMREN = GW_MARM-UMREZ  / GW_MARM-UMREN.
          ENDIF.
          IF  LV_VBRP-MVGR1 ='GEL' OR LV_VBRP-MVGR1 = 'LIQ'.
            WA_ITEM-UOM     = 'TUB'.
            WA_ITEM-QTY = BILLINGDOCITEM-BILLINGQUANTITY / LV_UMREN.
          ELSE.
            WA_ITEM-QTY = BILLINGDOCITEM-BILLINGQUANTITY..
          ENDIF.
        WHEN OTHERS.
          READ TABLE GT_MARM INTO GW_MARM WITH KEY MATNR = LV_VBRP-MATNR MEINH = LV_PSTYV.
          IF SY-SUBRC = 0.
            LV_UMREN = GW_MARM-UMREZ .
          ENDIF.
          WA_ITEM-QTY = BILLINGDOCITEM-BILLINGQUANTITY .
          WA_ITEM-UOM = BILLINGDOCITEM-BILLINGQUANTITYUNIT.
          " lv_psize = lv_umren.

      ENDCASE.

      READ TABLE HSNTABLE INTO DATA(WA_HSN) WITH KEY PRODUCT = BILLINGDOCITEM-PRODUCT
                                                     PLANT   = BILLINGDOCITEM-PLANT.

      WA_ITEM-HSNCODE = WA_HSN-CONSUMPTIONTAXCTRLCODE.
      WA_ITEM-MATDESC = BILLINGDOCITEM-BILLINGDOCUMENTITEMTEXT.

*  CASE lv_vbrp-mvgr1.
*    WHEN 'LIQ'.
*      lv_pstyv = 'BOT'.
*    WHEN 'GEL'.
*      LV_pstyv = 'TUB'.
*    WHEN 'INJ'.
*       if LV_pstyv = 'AMP'.
*        LV_pstyv = 'BOX'.
*      else.
*        LV_pstyv = 'VL'.
*      endif.
*    ENDCASE.


      " WA_ITEM-UOM     = BILLINGDOCITEM-BILLINGQUANTITYUNIT.
      " WA_ITEM-UOM     = LV_pstyv.
      "      wa_item-inco    = shippingexim-export_doc_dt-incoterms
      .

********ZDEV********

      READ TABLE IT_PRCD INTO DATA(WA_CF) WITH KEY CONDITIONTYPE = 'ZCF'.
      IF SY-SUBRC EQ 0.
        RATE = WA_CF-CONDITIONRATEVALUE.
      ENDIF.


********PMP0********

      READ TABLE IT_PRCD INTO DATA(WA_ZCIF) WITH KEY CONDITIONTYPE = 'ZCIF'.
      IF RATE IS INITIAL.
        RATE = WA_ZCIF-CONDITIONRATEVALUE.
      ENDIF.

********PCIP********

      READ TABLE IT_PRCD INTO DATA(WA_ZFOB) WITH KEY CONDITIONTYPE = 'ZFOB'.
      IF RATE IS INITIAL.
        RATE = WA_ZFOB-CONDITIONRATEVALUE.
      ENDIF.


********Rate and Amount********
     IF WA_VBRP-PSTYV = 'ZANN'.
       RATE = ' '.
     ENDIF.
      WA_ITEM-RATE = RATE.
      WA_ITEM-AMOUNT = WA_ITEM-RATE * WA_ITEM-QTY.

CLEAR NAME1.
 NAME1 = LV_VBELN.

      CALL FUNCTION 'READ_TEXT'
        EXPORTING
         CLIENT                        = SY-MANDT
          ID                           = 'Z008'
          LANGUAGE                     = SY-LANGU
          NAME                         = NAME1
          OBJECT                       = 'VBBK'
*         ARCHIVE_HANDLE                = 0
*         LOCAL_CAT                     = ' '
*         USE_OLD_PERSISTENCE           = ABAP_FALSE
*       IMPORTING
*         HEADER                        =
*         OLD_LINE_COUNTER              =
        TABLES
          LINES                         = LV_MARK
       EXCEPTIONS
         ID                            = 1
         LANGUAGE                      = 2
         NAME                          = 3
         NOT_FOUND                     = 4
         OBJECT                        = 5
         REFERENCE_CHECK               = 6
         WRONG_ACCESS_TO_ARCHIVE       = 7
         OTHERS                        = 8
                .
      IF SY-SUBRC = 0.
    LOOP AT LV_MARK INTO LS_MARK.
          CONCATENATE LV_MTEXT LS_MARK-TDLINE INTO LV_MTEXT SEPARATED BY SPACE.
    ENDLOOP.
     ENDIF.

  WA_ITEM-MARKANDNOS = LV_MTEXT .

  CLEAR: LV_MARK , NAME1 ,LV_MTEXT ,LS_MARK.
  CLEAR NAME1.
 NAME1 = LV_VBELN.
   CALL FUNCTION 'READ_TEXT'
        EXPORTING
         CLIENT                        = SY-MANDT
          ID                           = 'Z009'
          LANGUAGE                     = SY-LANGU
          NAME                         = NAME1
          OBJECT                       = 'VBBK'
*         ARCHIVE_HANDLE                = 0
*         LOCAL_CAT                     = ' '
*         USE_OLD_PERSISTENCE           = ABAP_FALSE
*       IMPORTING
*         HEADER                        =
*         OLD_LINE_COUNTER              =
        TABLES
          LINES                         = LV_MARK
       EXCEPTIONS
         ID                            = 1
         LANGUAGE                      = 2
         NAME                          = 3
         NOT_FOUND                     = 4
         OBJECT                        = 5
         REFERENCE_CHECK               = 6
         WRONG_ACCESS_TO_ARCHIVE       = 7
         OTHERS                        = 8
                .
      IF SY-SUBRC = 0.
* Implement suitable error handling here
    LOOP AT LV_MARK INTO LS_MARK.
          CONCATENATE LV_CTEXT LS_MARK-TDLINE INTO LV_CTEXT SEPARATED BY SPACE.
    ENDLOOP.
    ENDIF.
      WA_ITEM-CONTAINER = LV_CTEXT .
  CLEAR: LV_MARK , NAME1 ,LV_CTEXT ,LS_MARK.

 CLEAR NAME1.
 NAME1 = LV_VBELN.
   CALL FUNCTION 'READ_TEXT'
        EXPORTING
         CLIENT                        = SY-MANDT
          ID                           = 'Z010'
          LANGUAGE                     = SY-LANGU
          NAME                         = NAME1
          OBJECT                       = 'VBBK'
*         ARCHIVE_HANDLE                = 0
*         LOCAL_CAT                     = ' '
*         USE_OLD_PERSISTENCE           = ABAP_FALSE
*       IMPORTING
*         HEADER                        =
*         OLD_LINE_COUNTER              =
        TABLES
          LINES                         = LV_MARK
       EXCEPTIONS
         ID                            = 1
         LANGUAGE                      = 2
         NAME                          = 3
         NOT_FOUND                     = 4
         OBJECT                        = 5
         REFERENCE_CHECK               = 6
         WRONG_ACCESS_TO_ARCHIVE       = 7
         OTHERS                        = 8
                .
      IF SY-SUBRC = 0.
* Implement suitable error handling here
    LOOP AT LV_MARK INTO LS_MARK.
          CONCATENATE LV_NTEXT LS_MARK-TDLINE INTO LV_NTEXT SEPARATED BY SPACE.
    ENDLOOP.
    ENDIF.
      WA_ITEM-NOOFKINDOFPKGS  = LV_NTEXT .
  CLEAR: LV_MARK , NAME1 ,LV_NTEXT ,LS_MARK.


      IF WA_ITEM-QTY IS INITIAL AND WA_VBRP-PSTYV = 'ZTAN'.
       CONTINUE.
      ENDIF.

      APPEND WA_ITEM TO ITEM.

      CLEAR : WA_ITEM , LV_MARK , NAME1 ,LV_MTEXT.

    ENDLOOP.

    LOOP AT ITEM INTO WA_ITEM.
      LV_TOTAL_AMOUNT = LV_TOTAL_AMOUNT + WA_ITEM-AMOUNT.
    ENDLOOP.
    ITEMTOTAL-AMOUNTTOTAL = LV_TOTAL_AMOUNT.

    CALL FUNCTION 'SPELL_AMOUNT'
      EXPORTING
        AMOUNT   = LV_TOTAL_AMOUNT
        CURRENCY = HEADER-TRANSACTIONCURRENCY
      IMPORTING
        IN_WORDS = LV_AMOUNT_WORDS.

    IF LV_AMOUNT_WORDS-DECWORD IS NOT INITIAL.
      CONCATENATE LV_AMOUNT_WORDS-WORD 'AND' LV_AMOUNT_WORDS-DECWORD 'CENTS'
        INTO LV_WORDS_DEC SEPARATED BY SPACE.
      ITEMTOTAL-AMTINWORDS = LV_WORDS_DEC.
    ELSE.
      ITEMTOTAL-AMTINWORDS = LV_AMOUNT_WORDS-WORD.
    ENDIF.
    "ITEMTOTAL-AMTINWORDS = LV_AMOUNT_WORDS-WORD.


**********************************************************************

    SELECT DISTINCT SUM( CONDITIONAMOUNT ) AS CONDITIONAMOUNT,
     CONDITIONRATEVALUE,
     BILLINGDOCUMENT,
     CONDITIONTYPE
     FROM I_BILLINGDOCITEMPRCGELMNTBASIC
     WHERE BILLINGDOCUMENT = @BILLINGDOCITEM-BILLINGDOCUMENT
     AND CONDITIONTYPE = 'YBHD'
     GROUP BY BILLINGDOCUMENT,CONDITIONRATEVALUE,CONDITIONTYPE
     INTO TABLE @DATA(IT_FRT).

    READ TABLE IT_FRT INTO DATA(WA_FRT) WITH KEY CONDITIONTYPE = 'YBHD'.
    DATA FRT TYPE P LENGTH 10 DECIMALS 3.

    IF WA_FRT-CONDITIONAMOUNT IS NOT INITIAL.
      IF LV_COMMERICAL IS INITIAL.
        FRT = WA_FRT-CONDITIONAMOUNT * EXCHANGERATE.
      ELSEIF LV_COMMERICAL = 'X'.
        FRT = WA_FRT-CONDITIONAMOUNT.
      ENDIF.

*      frt = wa_frt-conditionamount * exchangerate.
      ITEMTOTAL-FRIEGHT = FRT .
    ENDIF.


********insuarance********
    SELECT DISTINCT SUM( CONDITIONAMOUNT ) AS CONDITIONAMOUNT,
     CONDITIONRATEVALUE,
     BILLINGDOCUMENT,
     CONDITIONTYPE
     FROM I_BILLINGDOCITEMPRCGELMNTBASIC
     WHERE BILLINGDOCUMENT = @BILLINGDOCITEM-BILLINGDOCUMENT
     AND CONDITIONTYPE = 'FIN1'
     GROUP BY BILLINGDOCUMENT,CONDITIONRATEVALUE,CONDITIONTYPE
     INTO TABLE @DATA(IT_INS).

    READ TABLE IT_INS INTO DATA(WA_INS) WITH KEY CONDITIONTYPE = 'FIN1'.
    IF SY-SUBRC EQ 0.
      DATA INS TYPE P LENGTH 10 DECIMALS 3.
      IF LV_COMMERICAL IS INITIAL.
        INS = WA_INS-CONDITIONAMOUNT * EXCHANGERATE.
      ELSEIF LV_COMMERICAL = 'X'.
        INS = WA_INS-CONDITIONAMOUNT.
      ENDIF.


*      ins = wa_ins-conditionamount * exchangerate.
      ITEMTOTAL-INSURANCE = INS .
    ENDIF.

********add duty********
    SELECT DISTINCT SUM( CONDITIONAMOUNT ) AS CONDITIONAMOUNT,
     CONDITIONRATEVALUE,
     BILLINGDOCUMENT,
     CONDITIONTYPE
     FROM I_BILLINGDOCITEMPRCGELMNTBASIC
     WHERE BILLINGDOCUMENT = @BILLINGDOCITEM-BILLINGDOCUMENT
     AND CONDITIONTYPE = 'ZDTY'
     GROUP BY BILLINGDOCUMENT,CONDITIONRATEVALUE,CONDITIONTYPE
     INTO TABLE @DATA(IT_ADDDUTY).

    READ TABLE IT_ADDDUTY INTO DATA(WA_ADDDUTY) WITH KEY CONDITIONTYPE = 'ZDTY'.
    IF SY-SUBRC EQ 0.
      ITEMTOTAL-ADDDUTY = WA_ADDDUTY-CONDITIONAMOUNT .
    ENDIF.
    """""""""""""""""""""""""""""""""""""""""""""""""aDDED BY NC""""""""""""""""""""""""""""""""""""""""""""""""""""""""
    DATA LO_XML_CONV TYPE REF TO CL_SXML_STRING_WRITER.
    DATA LV_OUTPUT_XML TYPE XSTRING.
    DATA LV_B64 TYPE STRING.

    LO_XML_CONV = CL_SXML_STRING_WRITER=>CREATE( TYPE = IF_SXML=>CO_XT_XML10 ).

    ITEMTOTAL-INCO = SHIPPINGEXIM-EXPORT_DOC_DT-INCOTERMS .

    " Use dynamic name to avoid compile-time check on inactive transformation
    DATA(LV_TRNAME) = 'ZTR_CUSTOM_COMM_PACK1'.
    CALL TRANSFORMATION ZTR_CUSTOM_COMM_PACK1 "(lv_trname)
      SOURCE HEADER           = HEADER
             LV_BILLINGNO     = LV_BILLINGNO1
             LUTNO            = LUTNO
             SHIPPINGEXIM     = SHIPPINGEXIM
             PAYMENTTERMSTEXT = PAYMENTTERMS
             PLANTADDRESS     = PLANTADDRESS
             BILLTOADDRESS    = BILLTOADDRESS
             SHIPTOADDRESS    = SHIPTOADDRESS
             SOLDTOADDRESS    = SOLDTOADDRESS
             NOTIFYADDRESS    = NOTIFYADDRESS
             ITEM             = ITEM
             ITEMTOTAL        = ITEMTOTAL
      RESULT XML LO_XML_CONV.

    LV_OUTPUT_XML = LO_XML_CONV->GET_OUTPUT( ).
    LV_B64 = CL_WEB_HTTP_UTILITY=>ENCODE_X_BASE64( LV_OUTPUT_XML ).
    R_B64  = LV_B64.
  ENDMETHOD.


METHOD EXECUTE.
  DATA lt_params    TYPE tt_param.
  DATA lv_form      TYPE string.
  DATA lv_lang      TYPE sylangu.
  DATA lv_country   TYPE land1.
  DATA lv_xmlparam  TYPE string.
  DATA lv_xmlb64    TYPE string.
  DATA lv_billing   TYPE string.
  DATA lv_pdf       TYPE xstring.
  DATA lx           TYPE REF TO cx_root.
  DATA lv_custom    TYPE abap_bool.
  DATA lv_comm      TYPE abap_bool.
  DATA lv_pack      TYPE abap_bool.
  DATA lv_flag      TYPE string.

  CLEAR: lv_custom, lv_comm, lv_pack.

  " (If you parse params, fill lt_params here. Using defaults for brevity.)
  lv_lang     = sy-langu.
  lv_country  = 'IN'.
  lv_xmlparam = c_xml_param_name.  " 'XMLDATA'

  " Choose form (hardcoded for test; revert later)
  lv_form     = FORM_NAME.
  " Build the XML and get it as Base64
  lv_billing  = LV_VBELN.


  lv_xmlb64   = me->build_xml_base64( i_billingno = lv_billing ).

  TRY.
      lv_pdf = me->render_form_to_pdf(
                 API_CHECK       = API_CHECK
                 i_form_name     = lv_form
                 i_language      = lv_lang
                 i_country       = lv_country
                 i_xml_paramname = lv_xmlparam
                 i_xml_base64    = lv_xmlb64 ).

      " >>> return the PDF as Base64 (string)
      IF lv_pdf IS NOT INITIAL.
        pdf = cl_web_http_utility=>encode_x_base64( lv_pdf ).
      ELSE.
        pdf = ''.
      ENDIF.

    CATCH cx_root INTO lx.
      pdf = |Error: { lx->get_text( ) }|.
  ENDTRY.
ENDMETHOD.


  METHOD GET_QUERY_PARAM.
    DATA ls_param TYPE ty_param.
    DATA l_needle TYPE string.
    CLEAR r_val.
    l_needle = i_name.
    TRANSLATE l_needle TO LOWER CASE.

    LOOP AT i_params INTO ls_param.
      IF ls_param-name = l_needle.
        r_val = ls_param-value.
        EXIT.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD IF_HTTP_SERVICE_EXTENSION~HANDLE_REQUEST.
    DATA lt_params    TYPE tt_param.
    DATA lv_form      TYPE string.
    DATA lv_lang      TYPE sylangu.
    DATA lv_country   TYPE land1.
    DATA lv_xmlparam  TYPE string.
    DATA lv_xmlb64    TYPE string.
    DATA lv_billing   TYPE string.
    DATA lv_pdf       TYPE xstring.
    DATA lx           TYPE REF TO cx_root.
    DATA lv_custom    TYPE abap_bool.
    DATA lv_comm      TYPE abap_bool.
    DATA lv_pack      TYPE abap_bool.
    DATA lv_flag      TYPE string.
    DATA lv_uri       TYPE string.
    DATA lv_body      TYPE string.
    DATA lv_qs        TYPE string.
    DATA lv_path      TYPE string.

    CLEAR lv_custom.
    CLEAR lv_comm.
    CLEAR lv_pack.

*    lv_uri = request->get_header_field( i_name = '~request_uri' ).
*    lv_qs  = ''.
*    lv_path = ''.
*    SPLIT lv_uri AT '?' INTO lv_path lv_qs.
*
*    lv_body = request->get_text( ).
*
*    lt_params = me->parse_params( i_uri_query = lv_qs i_body = lv_body ).

    lv_form     = me->get_query_param( i_params = lt_params i_name = 'form' ).
    lv_lang     = me->get_query_param( i_params = lt_params i_name = 'lang' ).
    lv_country  = me->get_query_param( i_params = lt_params i_name = 'country' ).
    lv_xmlparam = me->get_query_param( i_params = lt_params i_name = 'xmlname' ).
    lv_xmlb64   = me->get_query_param( i_params = lt_params i_name = 'xmlb64' ).
    lv_billing  = me->get_query_param( i_params = lt_params i_name = 'billingno' ).

    lv_flag = me->get_query_param( i_params = lt_params i_name = 'custom' ).
    IF lv_flag = 'X'.
      lv_custom = abap_true.
    ENDIF.
    lv_flag = me->get_query_param( i_params = lt_params i_name = 'commercial' ).
    IF lv_flag = 'X'.
      lv_comm = abap_true.
    ENDIF.
    lv_flag = me->get_query_param( i_params = lt_params i_name = 'packing' ).
    IF lv_flag = 'X'.
      lv_pack = abap_true.
    ENDIF.

    IF lv_lang IS INITIAL.
      lv_lang = sy-langu.
    ENDIF.
    IF lv_country IS INITIAL.
      lv_country = 'IN'.
    ENDIF.
    IF lv_xmlparam IS INITIAL.
      lv_xmlparam = c_xml_param_name.
    ENDIF.

    IF lv_form IS INITIAL.
      lv_form = me->select_default_form(
                  i_flag_custom = lv_custom
                  i_flag_comm   = lv_comm
                  i_flag_pack   = lv_pack ).
    ENDIF.
 lv_billing  = '0010300014'.
 lv_form = 'ZSD_COMMERCIAL1'.
*    IF lv_xmlb64 IS INITIAL AND lv_billing IS NOT INITIAL.
      lv_xmlb64 = me->build_xml_base64( i_billingno = lv_billing ).
*    ENDIF.

    TRY.
        lv_pdf = me->render_form_to_pdf(
                   i_form_name     = lv_form
                   i_language      = lv_lang
                   i_country       = lv_country
                   i_xml_paramname = lv_xmlparam
                   i_xml_base64    = lv_xmlb64 ).
Export lv_xmlb64 = lv_xmlb64  to MEMORY id 'EXP'.
*        IF lv_pdf IS NOT INITIAL.
*          response->set_header_field( i_name = 'Content-Type' i_value = c_ct_pdf ).
*          response->set_binary( lv_pdf ).
*        ELSE.
*          response->set_status( i_code = 500 i_reason = 'PDF not produced' ).
*          response->set_text( |Form "{ lv_form }" returned empty PDF.| ).
*        ENDIF.

      CATCH cx_root INTO lx.
        response->set_status( i_code = 500 i_reason = 'Render error' ).
        response->set_text( lx->get_text( ) ).
    ENDTRY.
  ENDMETHOD.


  METHOD PARSE_PARAMS.
    DATA lv_qs      TYPE string.
    DATA lv_body    TYPE string.
    DATA lv_all     TYPE string.
    DATA lt_pairs   TYPE STANDARD TABLE OF string WITH EMPTY KEY.
    DATA lv_pair    TYPE string.
    DATA lv_name    TYPE string.
    DATA lv_val     TYPE string.
    DATA ls_param   TYPE ty_param.

    CLEAR rt_params.
    lv_qs   = i_uri_query.
    lv_body = i_body.

    IF lv_qs IS INITIAL AND lv_body IS INITIAL.
      RETURN.
    ENDIF.

    IF lv_qs IS INITIAL.
      lv_all = lv_body.
    ELSEIF lv_body IS INITIAL.
      lv_all = lv_qs.
    ELSE.
      CONCATENATE lv_qs '&' lv_body INTO lv_all.
    ENDIF.

    SPLIT lv_all AT '&' INTO TABLE lt_pairs.

    LOOP AT lt_pairs INTO lv_pair.
      IF lv_pair IS INITIAL.
        CONTINUE.
      ENDIF.

      CLEAR lv_name.
      CLEAR lv_val.
      SPLIT lv_pair AT '=' INTO lv_name lv_val.

      TRY.
          CALL METHOD cl_http_utility=>unescape_url
            EXPORTING escaped   = lv_name
            RECEIVING unescaped = lv_name.
        CATCH cx_root.
      ENDTRY.

      TRY.
          CALL METHOD cl_http_utility=>unescape_url
            EXPORTING escaped   = lv_val
            RECEIVING unescaped = lv_val.
        CATCH cx_root.
      ENDTRY.

      TRANSLATE lv_name TO LOWER CASE.

      CLEAR ls_param.
      ls_param-name  = lv_name.
      ls_param-value = lv_val.
      APPEND ls_param TO rt_params.
    ENDLOOP.
  ENDMETHOD.


METHOD RENDER_FORM_TO_PDF.
  DATA lv_fmname     TYPE rs38l_fnam.
  DATA ls_outparams  TYPE sfpoutputparams.
  DATA ls_outparams1  TYPE SFPDOCPARAMS.
  DATA ls_docparams  TYPE sfpdocparams.
  DATA ls_output     TYPE fpformoutput.
  DATA lv_xml_xstr   TYPE xstring.
  DATA lt_params     TYPE abap_func_parmbind_tab.
  DATA ls_param      TYPE abap_func_parmbind.
  DATA lt_excs       TYPE abap_func_excpbind_tab.
  DATA lr_docparams  TYPE REF TO sfpdocparams.
  DATA lr_output     TYPE REF TO fpformoutput.
  DATA lr_xml        TYPE REF TO xstring.

  CLEAR r_pdf.

  ls_outparams-nodialog = abap_true.
  IF API_CHECK = 'X'.
  ls_outparams-getpdf   = abap_true.
  ls_outparams-preview  = abap_false.
else.
   ls_outparams-getpdf   = abap_false.
  ls_outparams-preview  = abap_true.
ENDIF.

  " optional but fine:
  " ls_outparams-reqnew = abap_true.

  CALL FUNCTION 'FP_JOB_OPEN'
    CHANGING
      ie_outputparams = ls_outparams
    EXCEPTIONS
      cancel         = 1
      usage_error    = 2
      system_error   = 3
      internal_error = 4
      OTHERS         = 5.
  IF sy-subrc <> 0.
    RETURN.
  ENDIF.

  DATA: i_form_name1 TYPE fpname.
  i_form_name1 = i_form_name.

*  CALL FUNCTION 'FP_FUNCTION_MODULE_NAME'
*    EXPORTING
*      i_name     = i_form_name1
*    IMPORTING
*      e_funcname = lv_fmname
*    EXCEPTIONS
*      OTHERS = 1.
*  IF sy-subrc <> 0 OR lv_fmname IS INITIAL.
*    CALL FUNCTION 'FP_JOB_CLOSE'.
*    RETURN.
*  ENDIF.

  ls_docparams-langu   = i_language.
  ls_docparams-country = i_country.

  CLEAR lt_params.

  " --- DOCPARAMS
  CLEAR ls_param.
  ls_param-name = '/1BCDWB/DOCPARAMS'.
  ls_param-kind = abap_func_exporting.
  GET REFERENCE OF ls_docparams INTO lr_docparams.
  ls_param-value = lr_docparams.
  APPEND ls_param TO lt_params.

  " --- XMLDATA (IMPORTANT: name must match SFP interface)
  IF i_xml_base64 IS NOT INITIAL.
    lv_xml_xstr = cl_web_http_utility=>decode_x_base64( encoded = i_xml_base64 ).
    CLEAR ls_param.
    " Use explicit, safe name. If you insist on dynamic, set it to i_xml_paramname.
    ls_param-name = COND string( WHEN i_xml_paramname IS INITIAL THEN 'XMLDATA' ELSE i_xml_paramname ).
    ls_param-kind = abap_func_exporting.
    GET REFERENCE OF lv_xml_xstr INTO lr_xml.
    ls_param-value = lr_xml.
    APPEND ls_param TO lt_params.
  ENDIF.

  " --- FORMOUTPUT
  CLEAR ls_param.
  ls_param-name = '/1BCDWB/FORMOUTPUT'.
  ls_param-kind = abap_func_importing.
  GET REFERENCE OF ls_output INTO lr_output.
  ls_param-value = lr_output.
  APPEND ls_param TO lt_params.


ls_docparams-langu   = sy-langu.
ls_docparams-country = 'IN'.

CALL FUNCTION 'FP_FUNCTION_XML_INTERFACE'
  EXPORTING
    formname                 = i_form_name1
*   USE_DEST                 = C_TRUE
*   /1BCDWB/DOCPARAMS        =
    /1bcdwb/docxml           = lv_xml_xstr
 IMPORTING
   /1BCDWB/FORMOUTPUT       = ls_output
 EXCEPTIONS
   USAGE_ERROR              = 1
   SYSTEM_ERROR             = 2
   INTERNAL_ERROR           = 3
   OTHERS                   = 4
          .
IF sy-subrc <> 0.
* Implement suitable error handling here
ENDIF.

*  CALL FUNCTION lv_fmname
*    PARAMETER-TABLE lt_params
*    EXCEPTION-TABLE lt_excs.

  CALL FUNCTION 'FP_JOB_CLOSE'
    EXCEPTIONS
      OTHERS = 1.

  r_pdf = ls_output-pdf.
ENDMETHOD.


  METHOD SELECT_DEFAULT_FORM.
    DATA lv_sys TYPE c LENGTH 3.
    CLEAR r_form.
    lv_sys = sy-sysid.

    IF i_flag_custom = abap_true.
      IF lv_sys = c_sid_dev.
        r_form = c_form_custom_dev.
      ELSEIF lv_sys = c_sid_qas.
        r_form = c_form_custom_qas.
      ELSEIF lv_sys = c_sid_prd.
        r_form = c_form_custom_prd.
      ENDIF.
      RETURN.
    ENDIF.

    IF i_flag_comm = abap_true.
      IF lv_sys = c_sid_dev.
        r_form = c_form_comm_dev.
      ELSEIF lv_sys = c_sid_qas.
        r_form = c_form_comm_qas.
      ELSEIF lv_sys = c_sid_prd.
        r_form = c_form_comm_prd.
      ENDIF.
      RETURN.
    ENDIF.

    IF i_flag_pack = abap_true.
      IF lv_sys = c_sid_dev.
        r_form = c_form_pack_dev.
      ELSEIF lv_sys = c_sid_qas.
        r_form = c_form_pack_qas.
      ELSEIF lv_sys = c_sid_prd.
        r_form = c_form_pack_prd.
      ENDIF.
      RETURN.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
