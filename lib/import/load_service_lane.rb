require File.expand_path('../base_import', __FILE__)
require File.expand_path('../lane_import_helper', __FILE__)

def modify_data(data, creator, sp, current_user_id=nil)
  populate_origin_coordinate(sp, data)
  populate_destination_coordinate(sp, data)
  if data[:origin_pin_codes].present?
    data[:any_location_in_origin_city] = false
    data[:any_location_in_origin_state] = false
  end
  if data[:destination_pin_codes].present?
    data[:any_location_in_destination_city] = false
    data[:any_location_in_destination_state] = false
  end

  if data[:shipper].present? && sp.present?
    data[:shipper_data] = data[:shipper].upcase
    data[:shipper] = sp.get_primary_customer_id_for(data[:shipper_data],data[:shipper_data],'')
  end
  data[:origin_pins] = data[:origin_pin_codes].to_s.strip.split(",").map(&:strip).map(&:presence).compact
  data[:destination_pins] = data[:destination_pin_codes].to_s.strip.split(",").map(&:strip).map(&:presence).compact

  data[:provided_service_option_id] = get_provided_service_option_id(sp, data[:service_name])
  if data[:transit_uom].present?
    if data[:transit_uom].match(/day/i)
      data[:transit_days] = data[:transit]
      data[:transit_hours] = nil
    elsif data[:transit_uom].match(/hour/i)
      data[:transit_days] = 0
      data[:transit_hours] = data[:transit]
    end
  else
    data[:transit_days] = data[:transit]
    data[:transit_hours] = nil
  end
  data[:origin_hub_id] = get_sp_facility_for_code(sp, data[:origin_hub]).try(:id)
  transit_hubs = data[:transit_hubs].to_s.strip.split(",").map(&:strip).map(&:presence).compact
  transit_hub_ids = transit_hubs.map { |h| get_sp_facility_for_code(sp, h).try(:id) }.compact
  data[:transit_hub_ids] = transit_hub_ids if transit_hubs.size == transit_hub_ids.size
  data[:destination_hub_id] = get_sp_facility_for_code(sp, data[:destination_hub]).try(:id)
  data[:enroute_location_type] = 'specific_enroute_locations' if data[:origin_hub_id].present? || data[:destination_hub_id].present? || data[:transit_hub_ids].present?
  data[:is_service_lane] = true
  data[:creator_id] = current_user_id
  data[:updater_id] = current_user_id
end

def validate_data(data,lane=nil)
  errors=[]
  errors << "Invalid Service" if data[:provided_service_option_id].blank?
  if data[:origin_coordinatable_str].blank?
    errors << "Invalid Origin Facility/City/State/Region"
  elsif data[:origin_coordinate_id].blank?
    errors << "Cannot determine origin coordinate"
  end

  if data[:destination_coordinatable_str].blank?
    errors << "Invalid Destination Facility/City/State/Region"
  elsif data[:destination_coordinate_id].blank?
    errors << "Cannot determine destination coordinate"
  end

  errors << "Invalid Lane Id" if data[:lane_id].present? && lane.blank?

  errors << "Invalid customer/shipper" if data[:shipper_data].present? && data[:shipper].blank?

  errors << "Invalid origin Hub data" if data[:origin_hub].present? && data[:origin_hub_id].blank?
  errors << "Invalid transit Hub data" if data[:transit_hubs].present? && data[:transit_hub_ids].blank?
  errors << "Invalid destination Hub data" if data[:destination_hub].present? && data[:destination_hub_id].blank?

  raise IndividualRecordError.new(errors.join(", ")) if errors.present?
end

unless ARGV.size == 3 || ARGV.size == 4
  puts "Usage: load_service_lane.rb <User ID> <Service Provider ID> <file.psv> [<Y/N>(live_run)]"
  exit
end
current_user_id = ARGV.shift
vendor_id = ARGV.shift
filename = ARGV.shift
live_run = ARGV.shift
live_run = live_run.present? && "Y" == live_run.to_s.upcase

sp = ServiceProvider.find(vendor_id) # throw error if not found
creator = sp.users.first.try(:id)
DELIM = '|'
fields = [:name, :service_name, :origin_company_code, :origin_facility_code, :origin_city, :origin_state, :origin_pin_codes, :destination_company_code, :destination_facility_code, :destination_city, :destination_state, :destination_pin_codes, :transit, :transit_uom, :origin_hub, :transit_hubs, :destination_hub, :from_date, :to_date,:origin_region_name,:destination_region_name, :shipper,:lane_id]

@counter = 0
process_file(filename, fields, DELIM, live_run) do |data|
@counter += 1
@t0 = Time.current
  begin
    modify_data(data, creator, sp, current_user_id)
    lane = Lane.find_by_id_and_service_provider_id(data[:lane_id],sp.id) if data[:lane_id].present?
    validate_data(data,lane)
    add_or_modify_lane(sp, data,lane)
    puts "#{@counter}|Success|#{difftime(Time.current , @t0)}"
  rescue Exception => ex
    #puts ex.backtrace
    error_message = ex.present? && ex.message || "Exception in creating lane"
    puts "#{@counter}|Error|#{difftime(Time.current , @t0)}"
    raise IndividualRecordError.new(error_message)  #to roll back this record
  end
end
