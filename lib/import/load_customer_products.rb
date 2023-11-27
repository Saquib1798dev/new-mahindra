require File.expand_path('../base_import', __FILE__)

def modify_data(data, creator, vendor)
  data[:shipper_id] = vendor.get_primary_customer_id_for(data[:customer_name], data[:customer_name], false)
  data[:length] = TranstechHelper.float_value(data[:length])
  data[:width] = TranstechHelper.float_value(data[:width])
  data[:height] =TranstechHelper.float_value(data[:height])
  data[:unit_weight] =TranstechHelper.float_value(data[:unit_weight])
  data[:unit_type] = get_matching_data(data[:unit_type], ConsignmentContent.road_unit_types(creator.try(:company)))
  data[:uom] = get_matching_data(data[:uom], ConsignmentContent::ROAD_DIMENSIONAL_UOM_TYPES)
  data[:unit_weight_measure] = get_matching_data(data[:unit_weight_measure], Request::ROAD_WEIGHT_MEASURES)
  data[:creator_id] = creator
  data[:updater_id] = creator
end

def validate_data(data)
  errors=[]
  errors << "Unable to determine customer id" if data[:shipper_id].blank?

  raise IndividualRecordError.new(errors.join(", ")) if errors.present?
end

def get_products_attr(data)
  Hash.new.tap do |hash|
    hash[:shipper_id] = data[:shipper_id]
    hash[:name] = data[:name]
    hash[:description] = data[:description]
    hash[:length] = data[:length]
    hash[:width] = data[:width]
    hash[:height] = data[:height]
    hash[:uom] = data[:uom]
    hash[:unit_weight] = data[:unit_weight]
    hash[:unit_weight_measure] = data[:unit_weight_measure]
    hash[:unit_type] = data[:unit_type]
  end
end

unless ARGV.size == 2 || ARGV.size == 3
  puts "Usage: load_own_facility.rb <Current Company Id> <file.psv> [<Y/N>(live_run)]"
  exit
end

vendor_id = ARGV.shift
filename = ARGV.shift
live_run = ARGV.shift
live_run = live_run.present? && "Y" == live_run.to_s.upcase

vendor = Company.find(vendor_id) # throw error if not found
creator = vendor.users.first.try(:id)
DELIM = '|'
fields = [:customer_name, :name, :description, :length, :width, :height, :uom, :unit_weight, :unit_weight_measure, :unit_type]

process_file(filename, fields, DELIM, live_run) do |data|
  #raise IndividualRecordError.new("Company name not given") unless data[:company_name].present?
  begin
    modify_data(data, creator, vendor)
    validate_data(data)
    Product.create!(get_products_attr(data))
  rescue Exception => ex
    error_message = ex.present? && ex.message || "Exception in creating facility"
    raise IndividualRecordError.new(error_message)  #to roll back this record
  end
end
