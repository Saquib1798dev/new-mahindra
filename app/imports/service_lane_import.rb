require 'shipx/service_lane_import_helper'

class ServiceLaneImport < BaseImport

  attr_accessor :service_name, :origin_company_code, :origin_facility_code, :origin_pin_codes, :destination_company_code,
                :destination_facility_code, :destination_pin_codes, :transit_days, :transit_uom, :origin_hub, :transit_hubs,
                :destination_hub, :from_date, :to_date, :origin_region_name, :destination_region_name, :lane_id

  FIELDS = {'name'                      => { title: 'Name'},
            'service_name'              => { title: 'ServiceName'},
            'origin_company_code'       => { title: 'OriginCompanyCode', modifier: proc{|i,x,v| i.sanitize_xlsx_str(x)}},
            'origin_facility_code'      => { title: 'OriginFacilityCode', modifier: proc{|i,x,v| i.sanitize_xlsx_str(x)}},
            'origin_city'               => { title: 'OriginCity'},
            'origin_state'              => { title: 'OriginState'},
            'destination_company_code'  => { title: 'DestinationCompanyCode', modifier: proc{|i,x,v| i.sanitize_xlsx_str(x)}},
            'destination_facility_code' => { title: 'DestinationFacilityCode', modifier: proc{|i,x,v| i.sanitize_xlsx_str(x)}},
            'destination_city'          => { title: 'DestinationCity'},
            'destination_state'         => { title: 'DestinationState'},
            'transit'                   => { title: 'TransitDays'},
            'transit_uom'               => { title: 'UOM'},
            'origin_hub'                => { title: 'OriginHub'},
            'transit_hubs'              => { title: 'IntransitHubs'},
            'destination_hub'           => { title: 'DestinationHub'},
            'from_date'                 => { title: 'StartDate'},
            'to_date'                   => { title: 'EndDate'},
            'origin_region_name'        => { title: 'OriginRegionName'},
            'destination_region_name'   => { title: 'DestinationRegionName'},
            'shipper'                   => { title: 'Shipper'},
            'lane_id'                   => { title: 'Lane Id'},
            'truck_category'            => { title: 'Truck Category'},
            'origin_region_radius'      => { title: 'OriginRegionRadius'},
            'destination_region_radius' => { title: 'DestinationRegionRadius'}
  }

  CONFIG = { model:                Lane,
             dbaction:             :transaction,
             custom_update_action: :service_lane_creation
  }

  def service_lane_creation(primary_hash, data_object, live_run)
    attrs   = data_object[:header].except(:missing_value_fields).with_indifferent_access
    creator = User.find_by_id(attrs[:creator_id])

    ServiceLaneImportHelper.service_lane_create_or_modify(attrs, creator, @service_provider, file_upload_user_id)
  end


end
