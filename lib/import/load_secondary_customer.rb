require File.expand_path('../base_import', __FILE__)
require File.expand_path('../company_import_helper', __FILE__)

def modify_data(data, creator, company)
  [:pin, :user_email].each { |field| data[field].presence.try(:gsub!, /\s/, '') }
  data[:pin] = data[:pin].presence || '000000'
  data[:state] = State.get_state_name(data[:state])

  data[:facility_phone], ignore = normalize_phone_custom(data[:facility_phone])
  data[:user_phone], ignore = normalize_phone_custom(data[:user_phone])

  data[:user_phone] = data[:user_phone].presence || data[:facility_phone]
  data[:user_name] = data[:user_name].presence || data[:facility_name].presence || data[:company_name]
  data[:facility_name] = data[:facility_name].presence || "#{data[:city]} Office"
  data[:user_email] = normalize_email(data[:user_email])
  data[:user_email] = email_id_for(data[:company_name], data[:city]) if data[:user_phone].blank? && data[:user_email].blank?
  data[:ship_to] = true
  data[:ship_from] = true
  data[:creator] = creator
  data[:facility_code] = data[:company_code] if data[:facility_code].blank? && data[:company_code].present?
  data[:primary_customer_id] = get_primary_customer_id(company, data[:primary_customer_name])
  raise IndividualRecordError.new("Unable to determine primary customer") unless data[:primary_customer_id].present?
end

unless ARGV.size == 2 || ARGV.size == 3
  puts "Usage: load_secondary_customer.rb <Current Company Id> <file.psv> [<Y/N>(live_run)]"
  exit
end

vendor_id = ARGV.shift
filename = ARGV.shift
live_run = ARGV.shift
live_run = live_run.present? && "Y" == live_run.to_s.upcase

vendor = Company.find(vendor_id) # throw error if not found
creator = vendor.users.first.try(:id)
DELIM = '|'
fields = [:company_name, :primary_customer_name, :facility_name, :company_code, :facility_code, :address1, :address2, :address3, :city, :state, :pin, :facility_phone, :user_name, :user_email, :user_phone]

process_file(filename, fields, DELIM, live_run) do |data|
  raise IndividualRecordError.new("Company name not given") unless data[:company_name].present?

  begin
    modify_data(data, creator, vendor)
    create_or_update_customer(data, vendor.try(:id))
  rescue Exception => ex
    error_message = ex.present? && ex.message || "Exception in creating facility"
    raise IndividualRecordError.new(error_message)  #to roll back this record
  end
end
