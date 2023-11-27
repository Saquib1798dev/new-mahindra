class FacilityPairDistanceImport < BaseImport
  FIELDS = { 'service_provider_id'      => {modifier: proc{|i,x,v| i.creator_company_id}, primary: true},
             'origin_company_id'        => {title: 'OriginCompanyCode', modifier: proc{|i,x,v| i.get_customer_id(x, v['origin_company_name'])}},
             'origin_company_name'      => {title: 'OriginCompanyName'},
             'origin_coordinate_id'     => {title: 'OriginFacilityCode', primary: true, mandatory:true, modifier: proc{|i,x,v| i.assign_facility_id(x, v['origin_company_id'], v['origin_facility_name'])}},
             'origin_facility_name'     => {title: 'OriginFacilityName'},
             'destination_company_id'   => {title: 'DestinationCompanyCode', modifier: proc{|i,x,v| i.get_customer_id(x, v['destination_company_name'])}},
             'destination_company_name' => {title: 'DestinationCompanyName'},
             'destination_coordinate_id'=> {title: 'DestinationFacilityCode', primary: true, mandatory: true, modifier: proc{|i,x,v| i.assign_facility_id(x, v['destination_company_id'], v['destination_facility_name'])}},
             'destination_facility_name'=> {title: 'DestinationFacilityName'},
             'map_distance'             => {title: 'FacilityPairDistance'}
        }

  CONFIG = { model:         FacilityPair, 
             type:          :master,    
	     dbaction:      :create_or_update
           }


  def get_customer_id(id_or_code, name)
    service_provider.present? && service_provider.get_customer_id_for(sanitize_xlsx_str(id_or_code), name, true)
  end

  def assign_facility_id(id_or_code, company_id, facility_name)
    company_id = sanitize_xlsx_str(company_id)
    facility_id = sanitize_xlsx_str(id_or_code)
    facility_name = sanitize_xlsx_str(facility_name)
    facility_id = Facility.get_facility_id_for(company_id, id_or_code, facility_name) if company_id.present?
    coordinate_id = Facility.find_by_id(facility_id).try(:coordinate).try(:id) if facility_id.present?
    coordinate_id = Coordinate.where(coordinatable_type: 'Facility', coordinatable_id: facility_id).last.try(:id) unless coordinate_id.present? # check the facility coordinate first- MLL test had some duplicate coordinates
    coordinate_id
  end

end
