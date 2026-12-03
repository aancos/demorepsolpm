@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'PM Equipment Upload Interface'
define root view entity ZI_PMEquipLoad
  as select from zpm_eq_upload
{
  key upload_uuid as UploadUUID,
      external_id as ExternalID,
      equipment_name as EquipmentName,
      equipment_category as EquipmentCategory,
      maintenance_plant as MaintenancePlant,
      planning_plant as PlanningPlant,
      plant_section as PlantSection,
      functional_location as FunctionalLocation,
      cost_center as CostCenter,
      manufacturer as Manufacturer,
      manufacturer_model as ManufacturerModel,
      manufacturer_serial as ManufacturerSerialNumber,
      construction_year as ConstructionYear,
      construction_month as ConstructionMonth,
      startup_date as StartupDate,
      processing_status as ProcessingStatus,
      sap_equipment as SAPEquipment,
      processing_message as ProcessingMessage,
      @Semantics.user.createdBy: true
      local_created_by as LocalCreatedBy,
      @Semantics.systemDateTime.createdAt: true
      local_created_at as LocalCreatedAt,
      @Semantics.user.localInstanceLastChangedBy: true
      local_last_changed_by as LocalLastChangedBy,
      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      local_last_changed_at as LocalLastChangedAt,
      @Semantics.systemDateTime.lastChangedAt: true
      last_changed_at as LastChangedAt
}
