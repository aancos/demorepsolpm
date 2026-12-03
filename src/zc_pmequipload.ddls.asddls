@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'PM Equipment Mass Upload'
@Metadata.allowExtensions: true
define root view entity ZC_PMEquipLoad
  provider contract transactional_query
  as projection on ZI_PMEquipLoad
{
  key UploadUUID,
      ExternalID,
      EquipmentName,
      EquipmentCategory,
      MaintenancePlant,
      PlanningPlant,
      PlantSection,
      FunctionalLocation,
      CostCenter,
      Manufacturer,
      ManufacturerModel,
      ManufacturerSerialNumber,
      ConstructionYear,
      ConstructionMonth,
      StartupDate,
      ProcessingStatus,
      SAPEquipment,
      ProcessingMessage,
      LocalCreatedBy,
      LocalCreatedAt,
      LocalLastChangedBy,
      LocalLastChangedAt,
      LastChangedAt
}
