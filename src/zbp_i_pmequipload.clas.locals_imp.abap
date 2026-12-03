CLASS lhc_equipmentupload DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR EquipmentUpload RESULT result.
    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR EquipmentUpload RESULT result.
    METHODS setInitialStatus FOR DETERMINE ON MODIFY
      IMPORTING keys FOR EquipmentUpload~setInitialStatus.
    METHODS validateUpload FOR VALIDATE ON SAVE
      IMPORTING keys FOR EquipmentUpload~validateUpload.
    METHODS Process FOR MODIFY
      IMPORTING keys FOR ACTION EquipmentUpload~Process RESULT result.
ENDCLASS.

CLASS lsc_zi_pmequipload DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
ENDCLASS.

CLASS lhc_equipmentupload IMPLEMENTATION.
  METHOD get_global_authorizations.
    result-%create = if_abap_behv=>auth-allowed.
    result-%update = if_abap_behv=>auth-allowed.
    result-%delete = if_abap_behv=>auth-allowed.
    result-%action-Process = if_abap_behv=>auth-allowed.
  ENDMETHOD.

  METHOD get_instance_features.
    READ ENTITIES OF ZI_PMEquipLoad IN LOCAL MODE
      ENTITY EquipmentUpload FIELDS ( ProcessingStatus ) WITH CORRESPONDING #( keys )
      RESULT DATA(uploads).
    result = VALUE #( FOR upload IN uploads
      ( %tky = upload-%tky
        %action-Process = COND #( WHEN upload-ProcessingStatus = 'SUCCESS'
                                  THEN if_abap_behv=>fc-o-disabled
                                  ELSE if_abap_behv=>fc-o-enabled ) ) ).
  ENDMETHOD.

  METHOD setInitialStatus.
    MODIFY ENTITIES OF ZI_PMEquipLoad IN LOCAL MODE
      ENTITY EquipmentUpload UPDATE FIELDS ( ProcessingStatus ProcessingMessage )
      WITH VALUE #( FOR key IN keys
        ( %tky = key-%tky ProcessingStatus = 'PENDING'
          ProcessingMessage = 'Pendiente de validación' ) ).
  ENDMETHOD.

  METHOD validateUpload.
    READ ENTITIES OF ZI_PMEquipLoad IN LOCAL MODE
      ENTITY EquipmentUpload
      FIELDS ( EquipmentName EquipmentCategory MaintenancePlant ConstructionYear ConstructionMonth )
      WITH CORRESPONDING #( keys ) RESULT DATA(uploads).

    LOOP AT uploads INTO DATA(upload).
      APPEND VALUE #( %tky = upload-%tky %state_area = 'VALIDATE_UPLOAD' )
        TO reported-equipmentupload.
      DATA(invalid) = abap_false.

      IF upload-EquipmentName IS INITIAL OR upload-EquipmentCategory IS INITIAL
         OR upload-MaintenancePlant IS INITIAL.
        invalid = abap_true.
        APPEND VALUE #( %tky = upload-%tky %state_area = 'VALIDATE_UPLOAD'
          %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
            text = 'Nombre, categoría y centro de emplazamiento son obligatorios' ) )
          TO reported-equipmentupload.
      ENDIF.

      IF upload-ConstructionMonth IS NOT INITIAL
         AND ( upload-ConstructionMonth < '01' OR upload-ConstructionMonth > '12' ).
        invalid = abap_true.
        APPEND VALUE #( %tky = upload-%tky %state_area = 'VALIDATE_UPLOAD'
          %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
            text = 'El mes de construcción debe estar entre 01 y 12' )
          %element-ConstructionMonth = if_abap_behv=>mk-on )
          TO reported-equipmentupload.
      ENDIF.

      IF upload-ConstructionMonth IS NOT INITIAL AND upload-ConstructionYear IS INITIAL.
        invalid = abap_true.
        APPEND VALUE #( %tky = upload-%tky %state_area = 'VALIDATE_UPLOAD'
          %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
            text = 'Indica el año cuando informes el mes de construcción' )
          %element-ConstructionYear = if_abap_behv=>mk-on )
          TO reported-equipmentupload.
      ENDIF.

      IF invalid = abap_true.
        APPEND VALUE #( %tky = upload-%tky ) TO failed-equipmentupload.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD Process.
    READ ENTITIES OF ZI_PMEquipLoad IN LOCAL MODE
      ENTITY EquipmentUpload ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(uploads).

    LOOP AT uploads INTO DATA(upload).
      IF upload-ProcessingStatus = 'SUCCESS'.
        APPEND VALUE #( %tky = upload-%tky
          %msg = new_message_with_text( severity = if_abap_behv_message=>severity-information
            text = 'El equipo ya fue creado' ) ) TO reported-equipmentupload.
        CONTINUE.
      ENDIF.

      IF upload-EquipmentName IS INITIAL OR upload-EquipmentCategory IS INITIAL
         OR upload-MaintenancePlant IS INITIAL.
        APPEND VALUE #( %tky = upload-%tky ) TO failed-equipmentupload.
        APPEND VALUE #( %tky = upload-%tky
          %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
            text = 'Completa los campos obligatorios antes de procesar' ) )
          TO reported-equipmentupload.
        CONTINUE.
      ENDIF.

      MODIFY ENTITIES OF ZI_PMEquipLoad IN LOCAL MODE
        ENTITY EquipmentUpload UPDATE FIELDS ( ProcessingStatus ProcessingMessage )
        WITH VALUE #( ( %tky = upload-%tky ProcessingStatus = 'PROCESSING'
                        ProcessingMessage = 'Pendiente de creación en SAP' ) ).
    ENDLOOP.

    READ ENTITIES OF ZI_PMEquipLoad IN LOCAL MODE
      ENTITY EquipmentUpload ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(processed).
    result = VALUE #( FOR row IN processed ( %tky = row-%tky %param = row ) ).
  ENDMETHOD.
ENDCLASS.

CLASS lsc_zi_pmequipload IMPLEMENTATION.
  METHOD save_modified.
    LOOP AT update-equipmentupload INTO DATA(upload)
      WHERE ProcessingStatus = 'PROCESSING'.
      DATA(general) = VALUE bapi_itob(
        descript = upload-EquipmentName
        maintplant = upload-MaintenancePlant
        planplant = upload-PlanningPlant
        plsectn = upload-PlantSection
        costcenter = upload-CostCenter
        manfacture = upload-Manufacturer
        manmodel = upload-ManufacturerModel
        manserno = upload-ManufacturerSerialNumber
        constyear = upload-ConstructionYear
        constmonth = upload-ConstructionMonth
        start_from = COND #( WHEN upload-StartupDate IS INITIAL THEN sy-datum
                             ELSE upload-StartupDate ) ).
      DATA(specific) = VALUE bapi_itob_eq_only(
        equicatgry = upload-EquipmentCategory ).
      DATA(installation) = VALUE bapi_itob_eq_install(
        funcloc = upload-FunctionalLocation ).
      DATA(valid_date) = CONV bapi_itob_parms-inst_date(
        COND d( WHEN upload-StartupDate IS INITIAL
                THEN sy-datum
                ELSE upload-StartupDate ) ).
      DATA equipment TYPE bapi_itob_parms-equipment.
      DATA return TYPE bapiret2.

      CALL FUNCTION 'BAPI_EQUI_CREATE'
        EXPORTING
          data_general  = general
          data_specific = specific
          valid_date    = valid_date
          data_install  = installation
        IMPORTING
          equipment     = equipment
          return        = return.

      IF return-type CA 'AEX'.
        UPDATE zpm_eq_upload
          SET processing_status = 'ERROR',
              processing_message = @return-message
          WHERE upload_uuid = @upload-UploadUUID.
        APPEND VALUE #( %key = upload-%key
          %msg = new_message_with_text(
            severity = if_abap_behv_message=>severity-error
            text = return-message ) ) TO reported-equipmentupload.
      ELSE.
        UPDATE zpm_eq_upload
          SET processing_status = 'SUCCESS',
              sap_equipment = @equipment,
              processing_message = 'Equipo creado correctamente'
          WHERE upload_uuid = @upload-UploadUUID.
        APPEND VALUE #( %key = upload-%key
          %msg = new_message_with_text(
            severity = if_abap_behv_message=>severity-success
            text = |Equipo { equipment } creado| ) ) TO reported-equipmentupload.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
