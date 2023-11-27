module DepsIncidentsHelper

  def associated_lr_location_list
  	lr_current_facility = @deps_incident.lr.last_known_transit_point
  	current_location_facility_list = []
    
    fc_code = @deps_incident.facility.code.present? ? " (" + @deps_incident.facility.code  + ")" : ""
  	current_location_facility_list << [(@deps_incident.facility.try(:print_name) + fc_code ), @deps_incident.facility.try(:id)] 
  	
    if lr_current_facility.present?
      code = lr_current_facility.code.present? ? " (" + lr_current_facility.code + ")" : ""
      current_location_facility_list << [(lr_current_facility.try(:print_name) +  code  ), lr_current_facility.try(:id)]
    end
    return current_location_facility_list
  end 

  def associated_trip_location_list
    trip_location_facility_list = []
    return trip_location_facility_list unless @deps_incident.manifest.present?

    if @deps_incident.manifest.planned_stops.present?
      trip_location_facility_list = @deps_incident&.manifest&.planned_stops.map(&:facility).map { |f| [(f.code.present? ? (f.print_name + " ("+f.try(&:code) +")") : (f.print_name)), f.id] }
    end
    return trip_location_facility_list
  end

  def location_selected
  	lr_current_facility = @deps_incident.lr.current_location_facility.presence || @deps_incident.lr.last_known_transit_point
  	if @deps_incident.incident_type == DepsIncident::TYPE_SHORTAGE && @deps_incident.lr.display_package_items.size == @deps_incident.deps_incident_details.count
       lr_current_facility.try(:id)
    else
       @deps_incident.facility.try(:id)
    end        
  end 

  def get_deps_count(deps)
    deps.try(&:units).presence || deps.deps_incident_details.size.to_i
  end 
	
end