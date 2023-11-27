class ServiceCategory < ActiveRecord::Base
  TRANSPORTATION = 'Transportation'
  WAREHOUSING    = 'Warehousing'
  PRODUCTS       = 'Products'
  PEOPLE         = 'People'
  MAINTENANCE    = 'Maintenance'
  GENERIC_SUPPLEMENTARY = 'Generic Supplementary'
  TRANS_SUPPLEMENTARY = 'Transportation Supplementary'
  VEHICLE_SUPPLEMENTARY = 'Vehicle Supplementary'

  TYPE_TRANSPORTATION = 'Transportation'
  TYPE_SUPPLEMENTARY = 'Supplementary'

  ALL            = ServiceCategory.pluck(:name)
  TRANSPORTATION_SERVICES = ServiceCategory.where(category_type: TYPE_TRANSPORTATION).pluck(:name)
  SUPPLEMENTARY_SERVICES = ServiceCategory.where(category_type: TYPE_SUPPLEMENTARY).pluck(:name)

  has_many       :services,                      :dependent => :destroy
  has_many       :subscribed_service_categories, :dependent => :destroy


  UOMS           = {
                    TRANSPORTATION => [nil] + Request::ROAD_WEIGHT_MEASURES,
                    WAREHOUSING    => ['SQ FT', 'SQ MTS'],
                    PRODUCTS       => [ConsignmentContent::UNITS, ConsignmentContent::CARTONS, ConsignmentContent::WOODEN_BOX] + Request::ROAD_WEIGHT_MEASURES + ['Meters', 'Feet'],
                    PEOPLE         => ['Nos'],
                    MAINTENANCE    => []
                   }
end

# == Schema Information
#
# Table name: service_categories
#
#  id            :integer          not null, primary key
#  name          :string(50)
#  category_type :string(20)
#
# Indexes
#
#  index_service_categories_on_name  (name)
#
