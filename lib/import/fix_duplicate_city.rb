require File.expand_path('../base_import', __FILE__)

def get_from_city(city, state, data)
  oCity = nil
  if city.present?
    cities = City.where(name: city)
    data[:multiple_from_cities] = cities.size
    oCity = cities.detect { |c| c.state == state }
    oCity = cities.first if oCity.blank? && cities.size == 1
  end
  oCity
end

def modify_data(data)
  data[:from_city_name] = data[:from_city_name]
  data[:from_state_name] = State.get_state_name(data[:from_state_name])
  data[:from_city] = get_from_city(data[:from_city_name], data[:from_state_name], data)
#  data[:to_city_name] = data[:to_city_name].try(:titleize)
  data[:to_state_name] = State.get_state_name(data[:to_state_name])
  data[:to_city] = City.find_by_name_and_state(data[:to_city_name], data[:to_state_name])
  data[:delete] = data[:delete].present? && ["Y", "TRUE"].include?(data[:delete].to_s.upcase) ? true : false
end

def validate_data(data)
  errors=[]
  errors << "From city name should not be blanks" if data[:from_city_name].blank?
  #errors << "From state name should not be blanks" if data[:from_state_name].blank?
  errors << "To city name should not be blanks" if data[:delete].blank? && data[:to_city_name].blank? 
  errors << "To state name should not be blanks" if data[:delete].blank? && data[:to_state_name].blank?
  errors << "could not find from city | #{data[:multiple_from_cities]}" if data[:from_city].blank?
  errors << "both cities are same" if data[:to_city].present? && data[:from_city].try(:id) == data[:to_city].id
  raise IndividualRecordError.new(errors.join(", ")) if errors.present?
end

def associated_records_for_city?(city, state, coordinate_id)
  Facility.where(city: city, state: state).present? || 
      PinCode.where(city: city, state: state).present? ||
      LaneAddnlAttr.where(city: city, state: state).present? ||
      VehicleAvailability.where(available_at_city: city, available_at_state: state).present? ||
      (coordinate_id.present? && Lane.where('origin_coordinate_id = ? or destination_coordinate_id = ?', coordinate_id, coordinate_id).present?) || 
      (cordinate_id.present? && VehicleAvailability.where(coordinate_id: coordinate_id).present?)
end

def delete_city(from_city, from_coordinate)
  from_city_coordinate_id = from_coordinate.try(:id)
  if associated_records_for_city?(from_city.name, from_city.state, from_city_coordinate_id)
    raise IndividualRecordError.new("cannot delete city #{from_city.name}, #{from_city.state}: associated records exist") 
  end
  from_city.destroy
end

def fix_duplicate_city(data)
  from_city = data[:from_city]
  from_coordinate = from_city.coordinate

  return delete_city(from_city, from_coordinate) if data[:delete].present?

  to_city = data[:to_city]
  to_city = City.create!(name: data[:to_city_name], state: data[:to_state_name], country_code: from_city.country_code) unless to_city.present?

  Facility.where(city: from_city.name, state: from_city.state).map { |x| x.update_attributes!(city: to_city.name, state: to_city.state) }
  PinCode.where(city: from_city.name, state: from_city.state).map { |x| x.update_attributes!(city: to_city.name, state: to_city.state) }
  LaneAddnlAttr.where(city: from_city.name, state: from_city.state).map { |x| x.update_attributes!(city: to_city.name, state: to_city.state) }
  VehicleAvailability.where(available_at_city: from_city.name, available_at_state: from_city.state).map { |x| x.update_attributes!(available_at_city: to_city.name, available_at_state: to_city.state) }
  Lr.where(consignor_city: from_city.name, consignor_state: from_city.state).map { |x| x.update_attributes!(consignor_city: to_city.name, consignor_state: to_city.state) }
  Lr.where(consignee_city: from_city.name, consignee_state: from_city.state).map { |x| x.update_attributes!(consignee_city: to_city.name, consignee_state: to_city.state) }

  if from_coordinate.present?
    to_city.set_coordinate if to_city.coordinate.blank? || to_city.coordinate.lat.blank?
    to_coordinate = to_city.coordinate
    raise IndividualRecordError.new("cannot find coordinate for #{to_city.name}, #{to_city.state}") if to_coordinate.blank? || to_coordinate.lat.blank?
    raise IndividualRecordError.new("from and to coordinates are same") if to_coordinate.id == from_coordinate.id

    Lane.where(origin_coordinate_id: from_coordinate.id).map { |l| l.update_attributes!(origin_coordinate_id: to_coordinate.id) }
    Lane.where(destination_coordinate_id: from_coordinate.id).map { |l| l.update_attributes!(destination_coordinate_id: to_coordinate.id) }
    VehicleAvailability.where(coordinate_id: from_coordinate.id).map { |l| l.update_attributes!(coordinate_id: to_coordinate.id) }
  end
  from_city.destroy
end


unless ARGV.size == 1 || ARGV.size == 2
  puts "Usage: fix_duplicate_city.rb <file.psv> [<Y/N>(live_run)]"
  exit
end

filename = ARGV.shift
live_run = ARGV.shift
live_run = live_run.present? && "Y" == live_run.to_s.upcase

DELIM = '|'
fields = [:from_city_name, :from_state_name, :to_city_name, :to_state_name, :delete]

@counter = 0
process_file(filename, fields, DELIM, live_run) do |data|
@counter += 1
@t0 = Time.current
  begin
    modify_data(data)
    validate_data(data)
    fix_duplicate_city(data)
    puts "#{@counter}|Success|#{difftime(Time.current , @t0)}"
  rescue Exception => ex
    error_message = ex.present? && ex.message || "Exception in fixing duplicate cities"
    puts "#{@counter}|Error|#{difftime(Time.current , @t0)}"
    raise IndividualRecordError.new(error_message)  #to roll back this record
  end
end
