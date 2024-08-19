extend TranstechHelper
def normalize_phone_custom(number)
  return nil unless number.present?
  numbers = number.to_s.split(',')[0..1].map { |number | number.gsub(/\D/, "").sub(/^0+/, "") }
  numbers.map { |number| TranstechHelper.normalize_phone(number) }.select(&:present?)
end

def normalize_email(email)
  return nil if email.try(:strip).blank?
  email.strip.match(/[A-Z0-9._%-]+@([A-Z0-9-]+\.)+[A-Z]{2,4}/i).try(:[], 0)
end

def create_company_relationships(customer_id, primary_customer_id, vendor_id, creator=nil)
  # Check if vendor_id and customer_id are the same and raise an error if they are
  if customer_id == vendor_id
    raise ArgumentError, 'vendor_id and customer_id cannot be the same'
  end
  is_primary_customer = primary_customer_id.blank?

  company_relationship = CompanyRelationship.find_by_customer_id_and_vendor_id(customer_id, vendor_id)
  if company_relationship.blank?
    CompanyRelationship.create!(customer_id: customer_id, vendor_id: vendor_id, is_primary_customer: is_primary_customer, creator_id: creator, updater_id: creator)
  end

  unless is_primary_customer
    # Check if vendor_id and customer_id are the same and raise an error if they are
    if customer_id == primary_customer_id
      raise ArgumentError, 'vendor_id and customer_id cannot be the same'
    end
    company_relationship = CompanyRelationship.find_by_customer_id_and_vendor_id(customer_id, primary_customer_id)
    if company_relationship.blank?
      CompanyRelationship.create!(customer_id: customer_id, vendor_id: primary_customer_id, is_primary_customer: true, creator_id: creator, updater_id: creator)
    end
  end
end

def randomize_email_if_exists(email)
  return email unless email.presence && User.find_by_email(email)
  return randomize_email(email)
end

def randomize_email(email)
  return email unless email.present?
  name, domain = email.split('@')
  name += '_' + rand(1000000).to_s
  [name, domain].join('@')
end

def email_id_for(company_name, city)
  email = company_name.split(' ').first 
  email +=  '_' + city.split(' ').last if city.present?
  (email.gsub(/\W/,'') + '@mailinator.com').downcase
end

def get_primary_customer_id(company, name)
  matched_customers = company.find_customers_like(name)
  matched_customer = matched_customers.select { |c| c.name.to_s.match(/^#{name}$/i) }.first || matched_customers.first
  matched_customer.id if matched_customer.present?
end


def get_facility_attr(company, user, data)
  Hash.new.tap do |hash|
    hash[:name] = data[:facility_name]
    hash[:creator_id] = data[:creator]
    hash[:updater_id] = data[:creator]
    hash[:is_ship_from_address] = data[:ship_from]
    hash[:is_ship_to_address] = data[:ship_to]
    hash[:address_line1] = data[:address1]
    hash[:address_line2] = data[:address2]
    hash[:address_line3] = data[:address3]
    hash[:city] = City.get_city_by_alias(data[:city],data[:state])
    hash[:state] = data[:state]
    hash[:pin] = data[:pin]
    hash[:tin] = data[:tin]
    hash[:phone_number] = data[:facility_phone]
    hash[:code] = data[:facility_code]
    hash[:is_primary] = company.try(:facilities).blank?
    hash[:primary_user_id] = user.try(:id)
  end
end

def get_user_attr(data)
  Hash.new.tap do |hash|
    hash[:name] = data[:user_name]
    hash[:mobile_number] = data[:user_phone]
    hash[:creator_id] = data[:creator]
    hash[:updater_id] = data[:creator]
    hash[:email] = randomize_email_if_exists(data[:user_email])
  end
end

def get_company_attr(data)
  Hash.new.tap do |hash|
    hash[:name] = data[:company_name]
    hash[:website] = data[:website]
    hash[:cst_number] = data[:cst_number]
    hash[:frequency_of_shipping] = "Occasionally"
    hash[:code] = data[:company_code]
  end
end

def create_shipper(data)
  create_company(data, Shipper)
end

def create_service_provider(data)
  create_company(data, ServiceProvider)
end

def create_company(data, model)
  model.create!(get_company_attr(data))
end

def get_user_for_company(company, data)
  user = User.find_by_email(data[:user_email]) if data[:user_email].present?
  if user && user.company_id != company.id
    user = nil
    data[:user_email] = randomize_email(data[:user_email])
  end
  user = company.users.find_by_mobile_number(data[:mobile_number]) if !user && data[:mobile_number].present?
  user = company.users.create!(get_user_attr(data)) unless user
  user
end

def add_facility_to_company(company, user, data)
  facility = company.facilities.find_by_code(data[:facility_code]) if data[:facility_code].present?
  throw IndividualRecordError.new("Facility already exists for #{company.name}") if facility.present?

  facility = company.facilities.create!(get_facility_attr(company, user, data))
  if user.present?
    user.update_attributes!(facility_id: facility.id) unless user.facility_id.present?
    facility.facility_users.create!(user_id: user.id) unless facility.facility_users.where(user_id: user.id).present?
  end
  facility
end

def add_facility_and_user(customer, data)
  user = get_user_for_company(customer, data)
  add_facility_to_company(customer, user, data)
end

def create_or_update_customer(data, vendor_id)
  customer = Shipper.find_by_name(normalize_name(data[:company_name]))

  customer = create_shipper(data) if customer.blank?
  add_facility_and_user(customer, data)
  create_company_relationships(customer.id, data[:primary_customer_id], vendor_id, data[:creator])
end

def create_or_update_vendor(data, customer_id)
  vendor = ServiceProvider.find_by_name(normalize_name(data[:company_name]))

  vendor = create_service_provider(data) if vendor.blank?

  add_facility_and_user(vendor, data)
  create_company_relationships(customer_id, nil, vendor.id, data[:creator])
end
