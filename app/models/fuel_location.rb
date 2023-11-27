class FuelLocation < ActiveRecord::Base
  # attr_accessible :title, :body
  has_many :fuel_location_details

  validates_presence_of   :name
  validates_presence_of   :fuel_location_details, :message => "Please Select one or more Locations"
  validates_uniqueness_of :name, :scope => [ :company_id]

  FUEL_LOCATION_SINGLE = 'Single'
  FUEL_LOCATION_MULTIPLE = 'Multiple'

  FUEL_LOCATION_TYPES = [FUEL_LOCATION_SINGLE, FUEL_LOCATION_MULTIPLE]

  def get_location_names
  	fuel_location_details.map { |fld| fld.location_name}.uniq.map(&:inspect).join(', ').delete('"')
  end

  def self.get_list_for(company_id=nil)
     list = FuelLocation.where(:company_id=> CategoryCode.category_code_companies(company_id)).map { |c| [ c.name + " (M)" , c.id, {'title'=>c.get_location_names ,'data-type' => FUEL_LOCATION_MULTIPLE}] }
  end

  def self.list_with_name_id(company_id=nil)
    CategoryCode.where(category: CategoryCode::FUEL_LOCATION, company_id: CategoryCode.category_code_companies(company_id))
  end

  def self.list_for_fuel_locations(company_id=nil)
    list = CategoryCode.list_for(CategoryCode::FUEL_LOCATION, false, company_id)
    list = list + self.get_list_for(company_id)
    list.unshift(['Select Location',nil]) 
    list
  end


end

# == Schema Information
#
# Table name: fuel_locations
#
#  id          :integer          not null, primary key
#  name        :string(255)
#  description :text
#  company_id  :integer
#  creator_id  :integer
#  updater_id  :integer
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#
